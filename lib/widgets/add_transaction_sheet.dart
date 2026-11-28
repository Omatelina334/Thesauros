import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/transaction_item.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'brutal/brutal.dart';

/// Warm Brutal Quick Entry Sheet (Prompt 04):
/// - 3 modes via `BrutalSegmented`: **Keluar | Masuk | Pindah**
/// - Custom in-sheet brutal Numpad (`1..9`, `000`, `0`, `⌫` w/ long-press clear, 12-digit max)
///   that swaps to system keyboard whenever Note / Dari / Ke / manual fee has focus.
/// - Quick-repeat chips (top 3 most frequent last 30 days) + bucket chips + note auto-suggestions.
/// - Atomic **Pindah Dana** mode creating linked `transfer` + optional `Biaya Admin` fee rows.
class AddTransactionSheet extends StatefulWidget {
  final TransactionItem? existing;
  final TransactionType initialType;
  final DateTime? initialDate;

  const AddTransactionSheet({
    super.key,
    this.existing,
    this.initialType = TransactionType.expense,
    this.initialDate,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet>
    with SingleTickerProviderStateMixin {
  static const int _maxDigits = 12;

  late TransactionType _type;
  late String _digits; // raw amount digits for Numpad
  late TextEditingController _titleCtrl;
  late TextEditingController _fromCtrl;
  late TextEditingController _toCtrl;
  late TextEditingController _customFeeCtrl;

  final FocusNode _titleFocus = FocusNode();
  final FocusNode _fromFocus = FocusNode();
  final FocusNode _toFocus = FocusNode();
  final FocusNode _customFeeFocus = FocusNode();

  late AnimationController _shakeCtrl;

  int? _bucketId;
  late DateTime _date;
  int _selectedFee = 0;
  bool _customFeeMode = false;
  bool _textInputFocused = false;
  bool _saving = false;
  bool _savedSuccess = false;
  String? _editingGroupId;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FinanceProvider>();
    final ex = widget.existing;

    _titleCtrl = TextEditingController(text: ex?.title ?? '');
    _fromCtrl = TextEditingController();
    _toCtrl = TextEditingController();
    _customFeeCtrl = TextEditingController();

    if (ex != null && ex.groupId != null && ex.groupId!.isNotEmpty) {
      // Editing an existing Pindah Dana transfer or its linked Biaya Admin row
      _editingGroupId = ex.groupId;
      _type = TransactionType.transfer;
      final group = provider.transactionsInGroup(ex.groupId!);
      final transferRow = group
              .where((t) => t.type == TransactionType.transfer)
              .firstOrNull ??
          ex;
      final feeRow =
          group.where((t) => t.type == TransactionType.expense).firstOrNull;
      _digits = transferRow.amount.round() > 0
          ? transferRow.amount.round().toString()
          : '';
      final parts = transferRow.title.split('→');
      if (parts.length >= 2) {
        _fromCtrl.text = parts[0].trim();
        _toCtrl.text = parts.sublist(1).join('→').trim();
      } else {
        _fromCtrl.text = transferRow.title;
      }
      final feeInt = feeRow?.amount.round() ?? 0;
      if (provider.adminFeePresets.contains(feeInt)) {
        _selectedFee = feeInt;
        _customFeeMode = false;
      } else if (feeInt > 0) {
        _customFeeMode = true;
        _selectedFee = feeInt;
        _customFeeCtrl.text = AppFormatters.plainNumber(feeInt.toDouble());
      }
      _date = transferRow.date;
      _bucketId = provider.lastBucketId;
    } else if (ex != null) {
      _type = ex.type;
      _digits = ex.amount.round() > 0 ? ex.amount.round().toString() : '';
      if (ex.type == TransactionType.transfer) {
        final parts = ex.title.split('→');
        if (parts.length >= 2) {
          _fromCtrl.text = parts[0].trim();
          _toCtrl.text = parts.sublist(1).join('→').trim();
        }
      }
      _bucketId = ex.bucketId;
      _date = ex.date;
    } else {
      _type = widget.initialType;
      _digits = '';
      _bucketId = provider.lastBucketId;
      _date = widget.initialDate ?? provider.defaultDateForSelectedPeriod;
    }

    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    for (final node in [_titleFocus, _fromFocus, _toFocus, _customFeeFocus]) {
      node.addListener(_onFocusChanged);
    }
  }

  void _onFocusChanged() {
    final anyFocused = _titleFocus.hasFocus ||
        _fromFocus.hasFocus ||
        _toFocus.hasFocus ||
        _customFeeFocus.hasFocus;
    if (_textInputFocused != anyFocused && mounted) {
      setState(() => _textInputFocused = anyFocused);
    }
  }

  @override
  void dispose() {
    for (final node in [_titleFocus, _fromFocus, _toFocus, _customFeeFocus]) {
      node.removeListener(_onFocusChanged);
      node.dispose();
    }
    _shakeCtrl.dispose();
    _titleCtrl.dispose();
    _fromCtrl.dispose();
    _toCtrl.dispose();
    _customFeeCtrl.dispose();
    super.dispose();
  }

  void _focusNumpad() {
    FocusScope.of(context).unfocus();
    if (_textInputFocused) {
      setState(() => _textInputFocused = false);
    }
  }

  void _onNumpadKey(String key) {
    HapticFeedback.selectionClick();
    setState(() {
      if (key == '⌫') {
        if (_digits.isNotEmpty) {
          _digits = _digits.substring(0, _digits.length - 1);
        }
        return;
      }
      if (key == '000') {
        if (_digits.isEmpty) return;
        final next = '${_digits}000';
        if (next.length <= _maxDigits) {
          _digits = next;
        }
        return;
      }
      if (key == '0' && _digits.isEmpty) return;
      final next = '$_digits$key';
      if (next.length <= _maxDigits) {
        _digits = next;
      }
    });
  }

  void _clearAmount() {
    HapticFeedback.mediumImpact();
    setState(() => _digits = '');
  }

  double get _parsedAmount => double.tryParse(_digits) ?? 0;

  double get _parsedAdminFee {
    if (_customFeeMode) {
      final raw = _customFeeCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      return double.tryParse(raw) ?? 0;
    }
    return _selectedFee.toDouble();
  }

  void _triggerInvalidShake() {
    HapticFeedback.heavyImpact();
    if (!context.reduceMotion) {
      _shakeCtrl.forward(from: 0);
    }
  }

  Future<void> _pickDate() async {
    _focusNumpad();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _date = picked);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _defaultTitle(FinanceProvider provider) {
    final s = provider.strings;
    if (_type == TransactionType.income) return s.income;
    final bucket = provider.bucketById(_bucketId);
    return bucket?.name ?? s.expense;
  }

  Future<void> _submit(FinanceProvider provider) async {
    if (_saving || _savedSuccess) return;
    final amount = _parsedAmount;
    if (amount <= 0) {
      _triggerInvalidShake();
      return;
    }

    setState(() => _saving = true);
    try {
      if (_type == TransactionType.transfer) {
        if (_editingGroupId != null) {
          await provider.editTransferGroup(
            groupId: _editingGroupId!,
            amount: amount,
            fromAccount: _fromCtrl.text,
            toAccount: _toCtrl.text,
            adminFee: _parsedAdminFee,
            date: _date,
          );
        } else {
          await provider.recordTransfer(
            amount: amount,
            fromAccount: _fromCtrl.text,
            toAccount: _toCtrl.text,
            adminFee: _parsedAdminFee,
            date: _date,
          );
        }
      } else {
        final item = TransactionItem(
          id: widget.existing?.id,
          type: _type,
          amount: amount,
          walletId: widget.existing?.walletId ?? provider.primaryWalletId,
          bucketId: _type == TransactionType.expense ? _bucketId : null,
          title: _titleCtrl.text.trim().isEmpty
              ? _defaultTitle(provider)
              : _titleCtrl.text.trim(),
          date: _date,
          isOpening: widget.existing?.isOpening ?? false,
          source: widget.existing?.source ?? 'manual',
        );

        if (widget.existing != null) {
          await provider.editTransaction(widget.existing!, item);
        } else {
          await provider.addTransaction(item);
        }
      }

      if (!mounted) return;
      if (!context.reduceMotion) {
        setState(() {
          _saving = false;
          _savedSuccess = true;
        });
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.strings.saveTxFailed(e))),
        );
      }
    } finally {
      if (mounted && !_savedSuccess) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final c = AppColors.of(context);
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final buckets = provider.selectableBuckets;
    final frequent = _type == TransactionType.expense
        ? provider.frequentExpensesLast30Days(limit: 3)
        : const <TransactionItem>[];
    final titleSuggestions = _type == TransactionType.expense
        ? provider.suggestedTitlesForBucket(_bucketId, limit: 4)
        : const <String>[];
    final transferAccounts = _type == TransactionType.transfer
        ? provider.recentTransferAccounts(limit: 5)
        : const <String>[];

    final now = provider.now;
    final today = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    final yesterday = today.subtract(const Duration(days: 1));
    final isToday = _isSameDay(_date, today);
    final isYesterday = _isSameDay(_date, yesterday);

    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final showNumpad = !_textInputFocused && bottomInset < 40;

    final (String bannerAsset, String bannerCopy, Color bannerFill) =
        switch (_type) {
      TransactionType.expense => (
          'assets/mascot/thesy_fly_coin.png',
          s.bannerExpense,
          c.paper,
        ),
      TransactionType.income => (
          'assets/mascot/thesy_happy.png',
          s.bannerIncome,
          c.oliveTint,
        ),
      TransactionType.transfer => (
          'assets/mascot/thesy_nest.png',
          s.bannerTransfer,
          c.goldTint,
        ),
    };

    final submitLabel = _savedSuccess
        ? s.savedCheck
        : widget.existing != null
            ? s.saveChanges
            : switch (_type) {
                TransactionType.expense => s.saveExpense,
                TransactionType.income => s.saveIncome,
                TransactionType.transfer => s.saveTransfer,
              };

    final displayAmountText = _digits.isEmpty
        ? 'Rp 0'
        : 'Rp ${AppFormatters.formatDigits(_digits)}';

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppShape.s16,
          AppShape.s8,
          AppShape.s16,
          bottomInset + AppShape.s12,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Handle + 3-mode BrutalSegmented (Keluar | Masuk | Pindah)
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: c.border.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(AppShape.radiusPill),
                  ),
                ),
              ),
              const SizedBox(height: AppShape.s8),
              BrutalSegmented<TransactionType>(
                height: 42,
                value: _type,
                options: [
                  (TransactionType.expense, s.filterExpense),
                  (TransactionType.income, s.filterIncome),
                  (TransactionType.transfer, s.transfer),
                ],
                onChanged: (next) {
                  setState(() => _type = next);
                },
              ),
              const SizedBox(height: AppShape.s8),

              // 2. Reactive Thesy Banner (160ms crossfade)
              AnimatedSwitcher(
                duration: context.motion(AppMotion.quick),
                child: BrutalBox(
                  key: ValueKey(_type),
                  fill: bannerFill,
                  shadowOffset: AppShape.shadowSmall,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppShape.s12,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      ThesySprite(asset: bannerAsset, size: 44),
                      const SizedBox(width: AppShape.s12),
                      Expanded(
                        child: Text(
                          bannerCopy,
                          style: AppType.bodyStrong(color: c.text),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),

              // 3. Large centered Amount display (tapping brings back custom Numpad)
              AnimatedBuilder(
                animation: _shakeCtrl,
                builder: (_, child) {
                  final dx = sin(_shakeCtrl.value * pi * 4) *
                      10 *
                      (1 - _shakeCtrl.value);
                  return Transform.translate(
                    offset: Offset(dx, 0),
                    child: child,
                  );
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _focusNumpad,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        displayAmountText,
                        key: const ValueKey('sheet_amount_display'),
                        textAlign: TextAlign.center,
                        style: AppType.display(
                          size: 38,
                          color: _digits.isEmpty
                              ? c.textSoft.withValues(alpha: 0.40)
                              : c.text,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 4. Quick-repeat chips (Keluar mode only, max 3)
              AnimatedSize(
                duration: context.motion(AppMotion.quick),
                curve: AppMotion.easeOut,
                child: (_type == TransactionType.expense &&
                        frequent.isNotEmpty &&
                        widget.existing == null)
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: AppShape.s8),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (var i = 0; i < frequent.length; i++) ...[
                                BrutalChip(
                                  label:
                                      '${frequent[i].title} · ${AppFormatters.compactRupiah(frequent[i].amount, isEn: isEn)}',
                                  selected: false,
                                  onTap: () {
                                    setState(() {
                                      _digits =
                                          frequent[i].amount.round().toString();
                                      _titleCtrl.text = frequent[i].title;
                                      _bucketId = frequent[i].bucketId;
                                    });
                                  },
                                ),
                                if (i < frequent.length - 1)
                                  const SizedBox(width: AppShape.s8),
                              ],
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              // 5. Buckets horizontal chip row (Keluar mode only)
              AnimatedSize(
                duration: context.motion(AppMotion.quick),
                curve: AppMotion.easeOut,
                child: (_type == TransactionType.expense && buckets.isNotEmpty)
                    ? Padding(
                        padding: const EdgeInsets.only(bottom: AppShape.s8),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final b in buckets) ...[
                                BrutalChip(
                                  label: b.name,
                                  icon: AppFormatters.iconFromCodePoint(
                                    b.iconCodePoint,
                                  ),
                                  selected: _bucketId == b.id,
                                  onTap: () => setState(() => _bucketId = b.id),
                                ),
                                const SizedBox(width: AppShape.s8),
                              ],
                              BrutalChip(
                                label: s.noBucket,
                                selected: _bucketId == null,
                                onTap: () => setState(() => _bucketId = null),
                              ),
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              // 6. Mode-specific text fields: Note (Keluar/Masuk) OR Dari/Ke + Biaya Admin (Pindah)
              AnimatedSize(
                duration: context.motion(AppMotion.quick),
                curve: AppMotion.easeOut,
                child: _type == TransactionType.transfer
                    ? _buildTransferFields(c, s, provider, transferAccounts)
                    : _buildNoteField(c, s, titleSuggestions),
              ),

              const SizedBox(height: AppShape.s8),

              // 7. Quick Date chips: Hari ini | Kemarin | Pilih
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    BrutalChip(
                      label: s.todayChip,
                      selected: isToday,
                      onTap: () => setState(() => _date = today),
                    ),
                    const SizedBox(width: AppShape.s8),
                    BrutalChip(
                      label: s.yesterdayChip,
                      selected: isYesterday,
                      onTap: () => setState(() => _date = yesterday),
                    ),
                    const SizedBox(width: AppShape.s8),
                    BrutalChip(
                      label: (!isToday && !isYesterday)
                          ? AppFormatters.dayMonth(_date, isEn: isEn)
                          : '📅 ${s.pickDateChip}',
                      selected: !isToday && !isYesterday,
                      semanticsLabel: s.pickDateSemantics,
                      onTap: _pickDate,
                    ),
                  ],
                ),
              ),

              // 8. Custom In-Sheet Brutal Numpad (swaps to system keyboard on text focus)
              AnimatedSize(
                duration: context.motion(AppMotion.quick),
                curve: AppMotion.easeOut,
                child: showNumpad
                    ? Padding(
                        padding: const EdgeInsets.only(top: AppShape.s8),
                        child: _BrutalNumpad(
                          onKey: _onNumpadKey,
                          onLongPressBackspace: _clearAmount,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),

              const SizedBox(height: AppShape.s12),

              // 9. Submit CTA (`BrutalButton.dark`)
              BrutalButton.dark(
                label: submitLabel,
                loading: _saving,
                onTap: (_saving || _savedSuccess)
                    ? null
                    : () => _submit(provider),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoteField(
    AppColorsData c,
    dynamic s,
    List<String> suggestions,
  ) {
    final isExpense = _type == TransactionType.expense;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _titleCtrl,
          focusNode: _titleFocus,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _focusNumpad(),
          style: AppType.body(color: c.text),
          decoration: InputDecoration(
            hintText: isExpense ? s.expenseTitleHint : s.incomeTitleHint,
            labelText: s.noteFieldLabel,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
          ),
        ),
        if (suggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < suggestions.length; i++) ...[
                    BrutalChip(
                      label: suggestions[i],
                      selected: _titleCtrl.text.trim().toLowerCase() ==
                          suggestions[i].toLowerCase(),
                      onTap: () {
                        setState(() => _titleCtrl.text = suggestions[i]);
                        _focusNumpad();
                      },
                    ),
                    if (i < suggestions.length - 1)
                      const SizedBox(width: AppShape.s8),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildTransferFields(
    AppColorsData c,
    dynamic s,
    FinanceProvider provider,
    List<String> accountSuggestions,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _fromCtrl,
                focusNode: _fromFocus,
                textInputAction: TextInputAction.next,
                style: AppType.body(color: c.text),
                decoration: InputDecoration(
                  labelText: s.fromAccountLabel,
                  hintText: s.fromAccountHint,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text('→', style: AppType.section(color: c.text)),
            ),
            Expanded(
              child: TextField(
                controller: _toCtrl,
                focusNode: _toFocus,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _focusNumpad(),
                style: AppType.body(color: c.text),
                decoration: InputDecoration(
                  labelText: s.toAccountLabel,
                  hintText: s.toAccountHint,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        if (accountSuggestions.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final acc in accountSuggestions) ...[
                    BrutalChip(
                      label: acc,
                      selected: false,
                      onTap: () {
                        setState(() {
                          if (_fromCtrl.text.trim().isEmpty) {
                            _fromCtrl.text = acc;
                          } else {
                            _toCtrl.text = acc;
                          }
                        });
                      },
                    ),
                    const SizedBox(width: AppShape.s8),
                  ],
                ],
              ),
            ),
          ),
        const SizedBox(height: AppShape.s8),
        Text(
          s.adminFeeLabel,
          style: AppType.caption(color: c.textSoft),
        ),
        const SizedBox(height: 4),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final fee in provider.adminFeePresets) ...[
                BrutalChip(
                  label: fee == 0
                      ? '0'
                      : AppFormatters.plainNumber(fee.toDouble()),
                  selected: !_customFeeMode && _selectedFee == fee,
                  onTap: () {
                    setState(() {
                      _customFeeMode = false;
                      _selectedFee = fee;
                    });
                    _focusNumpad();
                  },
                ),
                const SizedBox(width: AppShape.s8),
              ],
              BrutalChip(
                label: s.otherFee,
                selected: _customFeeMode,
                onTap: () {
                  setState(() => _customFeeMode = true);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _customFeeFocus.requestFocus();
                  });
                },
              ),
            ],
          ),
        ),
        if (_customFeeMode)
          Padding(
            padding: const EdgeInsets.only(top: AppShape.s8),
            child: TextField(
              controller: _customFeeCtrl,
              focusNode: _customFeeFocus,
              keyboardType: TextInputType.number,
              inputFormatters: [ThousandsSeparatorFormatter()],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _focusNumpad(),
              style: AppType.body(color: c.text),
              decoration: InputDecoration(
                prefixText: 'Rp ',
                labelText: s.adminFeeLabel,
                hintText: '2.500',
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 12,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _BrutalNumpad extends StatelessWidget {
  final ValueChanged<String> onKey;
  final VoidCallback onLongPressBackspace;

  const _BrutalNumpad({
    required this.onKey,
    required this.onLongPressBackspace,
  });

  static const _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
    ['000', '0', '⌫'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < _rows.length; r++) ...[
          Row(
            children: [
              for (var col = 0; col < 3; col++) ...[
                Expanded(
                  child: _NumpadKey(
                    label: _rows[r][col],
                    onTap: () => onKey(_rows[r][col]),
                    onLongPress:
                        _rows[r][col] == '⌫' ? onLongPressBackspace : null,
                  ),
                ),
                if (col < 2) const SizedBox(width: AppShape.s8),
              ],
            ],
          ),
          if (r < _rows.length - 1) const SizedBox(height: AppShape.s8),
        ],
      ],
    );
  }
}

class _NumpadKey extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  const _NumpadKey({
    required this.label,
    required this.onTap,
    this.onLongPress,
  });

  @override
  State<_NumpadKey> createState() => _NumpadKeyState();
}

class _NumpadKeyState extends State<_NumpadKey> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isBackspace = widget.label == '⌫';

    return Semantics(
      button: true,
      label: isBackspace ? 'Hapus digit' : 'Angka ${widget.label}',
      child: Listener(
        onPointerDown: (_) => setState(() => _pressed = true),
        onPointerUp: (_) => setState(() => _pressed = false),
        onPointerCancel: (_) => setState(() => _pressed = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: BrutalBox(
            height: MediaQuery.sizeOf(context).height < 700 ? 48 : 54,
            fill: isBackspace ? c.terracottaTint : c.paper,
            borderColor: c.border,
            borderWidth: AppShape.border,
            radius: AppShape.radiusInput,
            shadowOffset: AppShape.shadowSmall,
            pressed: _pressed,
            padding: EdgeInsets.zero,
            child: Center(
              child: Text(
                widget.label,
                style: AppType.amount(
                  size: widget.label == '000' ? 16 : 20,
                  color: isBackspace ? c.terracotta : c.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
