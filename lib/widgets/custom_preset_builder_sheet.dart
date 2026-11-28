import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/allocation_bucket.dart';
import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import 'pressable_scale.dart';

class _DraftBucket {
  final TextEditingController nameCtrl;
  final TextEditingController pctCtrl;
  int colorValue;
  int iconCodePoint;
  bool isSaving;

  _DraftBucket({
    required String name,
    required double percentage,
    required this.colorValue,
    required this.iconCodePoint,
    required this.isSaving,
  })  : nameCtrl = TextEditingController(text: name),
        pctCtrl = TextEditingController(
          text: percentage == percentage.roundToDouble()
              ? percentage.round().toString()
              : percentage.toString(),
        );

  double get percentage =>
      double.tryParse(pctCtrl.text.trim().replaceAll(',', '.')) ?? 0;

  void dispose() {
    nameCtrl.dispose();
    pctCtrl.dispose();
  }
}

/// Interactive bottom sheet allowing users to design their own custom set of
/// allocation buckets ("Pola Kustom") right alongside Standar & 50/30/20.
class CustomPresetBuilderSheet extends StatefulWidget {
  const CustomPresetBuilderSheet({super.key});

  @override
  State<CustomPresetBuilderSheet> createState() =>
      _CustomPresetBuilderSheetState();
}

class _CustomPresetBuilderSheetState extends State<CustomPresetBuilderSheet> {
  final List<_DraftBucket> _drafts = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final buckets = context.read<FinanceProvider>().buckets;
    if (buckets.isNotEmpty) {
      for (final b in buckets) {
        _drafts.add(
          _DraftBucket(
            name: b.name,
            percentage: b.percentage,
            colorValue: b.colorValue,
            iconCodePoint: b.iconCodePoint,
            isSaving: b.isSaving,
          ),
        );
      }
    } else {
      _addEmptyRow();
    }
  }

  @override
  void dispose() {
    for (final d in _drafts) {
      d.dispose();
    }
    super.dispose();
  }

  double get _totalPct => _drafts.fold(0.0, (s, d) => s + d.percentage);

  bool get _canSave {
    if (_drafts.isEmpty || _saving) return false;
    if (_totalPct <= 0 || _totalPct > 100.01) return false;
    for (final d in _drafts) {
      if (d.nameCtrl.text.trim().isEmpty || d.percentage <= 0) return false;
    }
    return true;
  }

  void _addEmptyRow() {
    final nextColor = AppFormatters
        .paletteColors[_drafts.length % AppFormatters.paletteColors.length]
        .toARGB32();
    final nextIcon = AppFormatters
        .bucketIcons[_drafts.length % AppFormatters.bucketIcons.length]
        .codePoint;
    final remaining = (100 - _totalPct).clamp(0.0, 100.0);
    setState(() {
      _drafts.add(
        _DraftBucket(
          name: '',
          percentage: remaining > 0 ? remaining : 10,
          colorValue: nextColor,
          iconCodePoint: nextIcon,
          isSaving: false,
        ),
      );
    });
  }

  void _startBlank() {
    final s = context.sRead;
    for (final d in _drafts) {
      d.dispose();
    }
    _drafts.clear();
    setState(() {
      _drafts.add(
        _DraftBucket(
          name: s.defaultBlankNeeds,
          percentage: 50,
          colorValue: AppFormatters.paletteColors[0].toARGB32(),
          iconCodePoint: Icons.shopping_bag_rounded.codePoint,
          isSaving: false,
        ),
      );
      _drafts.add(
        _DraftBucket(
          name: s.defaultBlankSavings,
          percentage: 50,
          colorValue: AppFormatters.paletteColors[3].toARGB32(),
          iconCodePoint: Icons.savings_rounded.codePoint,
          isSaving: true,
        ),
      );
    });
  }

  void _distributeEvenly() {
    if (_drafts.isEmpty) return;
    final count = _drafts.length;
    final base = (100 ~/ count);
    var remainder = 100 - (base * count);
    setState(() {
      for (final d in _drafts) {
        final share = base + (remainder > 0 ? 1 : 0);
        if (remainder > 0) remainder--;
        d.pctCtrl.text = share.toString();
      }
    });
  }

  Future<void> _save() async {
    if (!_canSave) return;
    setState(() => _saving = true);
    final provider = context.read<FinanceProvider>();
    final built = <AllocationBucket>[
      for (var i = 0; i < _drafts.length; i++)
        AllocationBucket(
          name: _drafts[i].nameCtrl.text.trim(),
          percentage: _drafts[i].percentage,
          colorValue: _drafts[i].colorValue,
          iconCodePoint: _drafts[i].iconCodePoint,
          sortOrder: i,
          isSaving: _drafts[i].isSaving,
        ),
    ];
    await provider.applyCustomBuckets(built);
    if (!mounted) return;
    HapticFeedback.lightImpact();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(provider.strings.customPresetAppliedSnack(built.length)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final s = context.s;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final total = _totalPct;
    final isExact = (total - 100).abs() < 0.01;
    final isOver = total > 100.01;

    final statusColor = isExact
        ? pal.oliveDark
        : isOver
            ? pal.expense
            : pal.warning;
    final statusText = isExact
        ? s.exact100Short
        : isOver
            ? s.overPctShort(AppFormatters.percent(total - 100))
            : s.leftPctShort(AppFormatters.percent(100 - total));

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 18),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.86,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: pal.borderStrong,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.customPresetTitle,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: pal.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.customPresetSub,
                          style: TextStyle(
                            fontSize: 12,
                            color: pal.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isExact
                          ? pal.oliveTint
                          : isOver
                              ? pal.expenseTint
                              : pal.oatmeal,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: isExact
                            ? pal.oliveBorder
                            : isOver
                                ? pal.expenseBorder
                                : pal.border,
                      ),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Quick helper actions
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  PressableScale(
                    semanticsLabel: s.addCustomRowSemantics,
                    onTap: _addEmptyRow,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pal.oliveTint,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: pal.oliveBorder),
                      ),
                      child: Text(
                        s.addBucketShort,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: pal.oliveDark,
                        ),
                      ),
                    ),
                  ),
                  PressableScale(
                    onTap: _distributeEvenly,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pal.oatmeal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        s.splitEvenly100,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: pal.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  PressableScale(
                    onTap: _startBlank,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: pal.oatmeal,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        s.startFrom2Buckets,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: pal.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _drafts.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) {
                    if (i == _drafts.length) {
                      return PressableScale(
                        semanticsLabel: s.addCustomRowSemantics,
                        onTap: _addEmptyRow,
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: pal.oliveTint,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: pal.oliveBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: pal.oliveDark,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                s.addOwnBucket,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: pal.oliveDark,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    final d = _drafts[i];
                    return Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: pal.cardSurface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: pal.border),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 5,
                                child: TextField(
                                  controller: d.nameCtrl,
                                  textCapitalization: TextCapitalization.words,
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(fontSize: 13.5),
                                  decoration: InputDecoration(
                                    labelText: s.bucketNameLabel,
                                    hintText: s.bucketNameHint,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: d.pctCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                                  onChanged: (_) => setState(() {}),
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  decoration: const InputDecoration(
                                    labelText: '%',
                                    suffixText: '%',
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                              if (_drafts.length > 1) ...[
                                const SizedBox(width: 4),
                                IconButton(
                                  tooltip: s.removeRowTooltip,
                                  onPressed: () {
                                    setState(() {
                                      final removed = _drafts.removeAt(i);
                                      removed.dispose();
                                    });
                                  },
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: pal.textMuted,
                                  ),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 30,
                                    minHeight: 30,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              for (final color in AppFormatters.paletteColors)
                                GestureDetector(
                                  onTap: () => setState(
                                    () => d.colorValue = color.toARGB32(),
                                  ),
                                  child: Container(
                                    width: 20,
                                    height: 20,
                                    margin: const EdgeInsets.only(right: 6),
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                      border: d.colorValue == color.toARGB32()
                                          ? Border.all(
                                              color: pal.textPrimary,
                                              width: 2.2,
                                            )
                                          : null,
                                    ),
                                  ),
                                ),
                              const Spacer(),
                              GestureDetector(
                                onTap: () => setState(
                                  () => d.isSaving = !d.isSaving,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: d.isSaving
                                        ? pal.oliveTint
                                        : pal.oatmeal,
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(
                                      color: d.isSaving
                                          ? pal.olive
                                          : pal.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        d.isSaving
                                            ? Icons.savings_rounded
                                            : Icons.savings_outlined,
                                        size: 13,
                                        color: d.isSaving
                                            ? pal.oliveDark
                                            : pal.textMuted,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        s.savingsBadge,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: d.isSaving
                                              ? pal.oliveDark
                                              : pal.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _canSave ? _save : null,
                child: Text(
                  _saving
                      ? s.savingBtn
                      : s.applyCustomPresetBtn(AppFormatters.percent(total)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
