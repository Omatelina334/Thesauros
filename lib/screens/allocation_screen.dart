import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/app_features.dart';
import '../l10n/app_strings.dart';
import '../providers/finance_provider.dart';
import '../services/widget_sync_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/bucket_form_dialog.dart';
import '../widgets/custom_preset_builder_sheet.dart';
import '../widgets/month_pill.dart';
import '../widgets/pressable_scale.dart';

/// Opens the Modal & Payday Period dialog (reused by Allocation & Settings).
Future<void> showModalAndPeriodDialog(
  BuildContext context,
  FinanceProvider provider,
) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _CapitalAndPeriodDialog(provider: provider),
  );
}

/// Opens the local Auto-Catat settings bottom sheet (reused by Allocation,
/// Sarang Thesy & Settings).
void showAutoCaptureSettingsSheet(
  BuildContext context,
  FinanceProvider provider,
) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _AutoCaptureSettingsSheet(provider: provider),
  );
}

class AllocationScreen extends StatelessWidget {
  final GlobalKey? capitalCardKey;
  final GlobalKey? presetBarKey;
  final GlobalKey? addBucketBtnKey;

  const AllocationScreen({
    super.key,
    this.capitalCardKey,
    this.presetBarKey,
    this.addBucketBtnKey,
  });

  Future<void> _showCapitalDialog(
    BuildContext context,
    FinanceProvider provider,
  ) =>
      showModalAndPeriodDialog(context, provider);

  void _showAutoCaptureSheet(BuildContext context, FinanceProvider provider) =>
      showAutoCaptureSettingsSheet(context, provider);

  void _showCustomPresetBuilder(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const CustomPresetBuilderSheet(),
    );
  }

  Future<void> _confirmAndApplyPreset(
    BuildContext context,
    FinanceProvider provider,
    String presetKey,
    String label,
  ) async {
    if (provider.activePresetKey == presetKey) return;
    final s = provider.strings;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.applyPresetTitle(label)),
        content: Text(
          s.applyPresetBody,
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.yesApply),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await provider.applyPreset(presetKey);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final pal = context.palette;
    final hidden = provider.hideAmounts;
    final progressList = provider.bucketProgressList;
    final totalPct = provider.totalAllocatedPercentage;
    final remainingPct = provider.remainingPercentage;

    Color statusColor;
    String statusText;
    if ((totalPct - 100).abs() < 0.01) {
      statusColor = pal.oliveDark;
      statusText = s.allocStatusExact;
    } else if (totalPct < 100) {
      statusColor = pal.warning;
      statusText = s.allocStatusLeft(AppFormatters.percent(remainingPct));
    } else {
      statusColor = pal.expense;
      statusText = s.allocStatusOver(AppFormatters.percent(totalPct - 100));
    }

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: pal.canvas,
          title: Text(s.allocationTitle),
          actions: [
            if (kAutoCaptureSupported)
              PressableScale(
                semanticsLabel: s.autoCapSemantics,
                onTap: () => _showAutoCaptureSheet(context, provider),
                child: Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: provider.autoCaptureEnabled
                        ? pal.oliveTint
                        : pal.oatmeal,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: provider.autoCaptureEnabled
                          ? pal.olive
                          : pal.border,
                    ),
                  ),
                  child: Icon(
                    Icons.notifications_active_outlined,
                    size: 18,
                    color: provider.autoCaptureEnabled
                        ? pal.oliveDark
                        : pal.textPrimary,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: PressableScale(
                key: addBucketBtnKey,
                semanticsLabel: s.addBucketSemantics,
                onTap: () {
                  showDialog(
                    context: context,
                    builder: (_) => const BucketFormDialog(),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: pal.oliveTint,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: pal.oliveBorder),
                  ),
                  child: Text(
                    s.newBucketBtn,
                    style: TextStyle(
                      color: pal.oliveDark,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 120),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Soft Olive Tint Capital & Cycle Card
              Container(
                key: capitalCardKey,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: pal.oliveTint,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: pal.oliveBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        MonthPill(
                          provider: provider,
                          backgroundColor: pal.canvas,
                        ),
                        PressableScale(
                          semanticsLabel: s.setCapitalSemantics,
                          onTap: () => _showCapitalDialog(context, provider),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 13,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: pal.dockActiveBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              s.setCapitalBtn,
                              style: TextStyle(
                                color: pal.dockActiveFg,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.periodCapitalLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: pal.oliveCardText,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      AppFormatters.rupiahOrMasked(
                        provider.effectiveCapital,
                        hidden: hidden,
                      ),
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.capitalSourceDesc(
                        provider.capitalConfig.useActualIncome,
                        provider.periodStartDay,
                      ),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: pal.oliveCardText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // High-contrast Stacked Bar
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: SizedBox(
                        height: 12,
                        child: Row(
                          children: [
                            for (final b in provider.buckets)
                              if (b.percentage > 0)
                                Expanded(
                                  flex: (b.percentage * 10)
                                      .round()
                                      .clamp(1, 1000),
                                  child: Container(color: Color(b.colorValue)),
                                ),
                            if (remainingPct > 0.01)
                              Expanded(
                                flex: (remainingPct * 10)
                                    .round()
                                    .clamp(1, 1000),
                                child: Container(
                                  color: pal.borderStrong,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    // Compact Color Legend
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      children: [
                        for (final b in provider.buckets)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Color(b.colorValue),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '${b.name} ${AppFormatters.percent(b.percentage)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: pal.textPrimary,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: statusColor,
                          ),
                        ),
                        Text(
                          'Total: ${AppFormatters.percent(totalPct)}',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: pal.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Preset Bar: Standar, 50/30/20, and Custom Preset Builder ("Kustom")
              SingleChildScrollView(
                key: presetBarKey,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _PresetChip(
                      label: s.presetStandard,
                      selected: provider.activePresetKey == 'default',
                      onTap: () => _confirmAndApplyPreset(
                        context,
                        provider,
                        'default',
                        s.presetStandard,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PresetChip(
                      label: '50 / 30 / 20',
                      selected: provider.activePresetKey == '50_30_20',
                      onTap: () => _confirmAndApplyPreset(
                        context,
                        provider,
                        '50_30_20',
                        '50 / 30 / 20',
                      ),
                    ),
                    const SizedBox(width: 8),
                    _PresetChip(
                      label: provider.activePresetKey == 'kustom'
                          ? s.presetCustomActive
                          : s.presetCustomAdd,
                      selected: provider.activePresetKey == 'kustom',
                      onTap: () => _showCustomPresetBuilder(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ...progressList.map(
                (bp) => _BucketCard(progress: bp, hidden: hidden),
              ),
              if (remainingPct > 0.01)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: pal.oatmeal,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: pal.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.unallocatedLabel,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: pal.textSecondary,
                            ),
                          ),
                          if (provider.effectiveCapital > 0)
                            Text(
                              AppFormatters.rupiahOrMasked(
                                provider.unallocatedCapital,
                                hidden: hidden,
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: pal.textMuted,
                              ),
                            ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: pal.canvas,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          AppFormatters.percent(remainingPct),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            color: pal.warning,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }
}

class _AutoCaptureSettingsSheet extends StatefulWidget {
  final FinanceProvider provider;
  const _AutoCaptureSettingsSheet({required this.provider});

  @override
  State<_AutoCaptureSettingsSheet> createState() =>
      _AutoCaptureSettingsSheetState();
}

class _AutoCaptureSettingsSheetState extends State<_AutoCaptureSettingsSheet>
    with WidgetsBindingObserver {
  final _testCtrl = TextEditingController(
    text: 'Pembayaran berhasil Rp 20.000 di Kopi Kenangan. Cashback Rp 2.000',
  );
  bool _accessGranted = false;
  bool _checking = true;
  bool _triedOpeningSettings = false;
  bool _testing = false;
  ParsedNotifPreview? _testResult;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermission();
  }

  @override
  void dispose() {
    _testCtrl.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermission();
    }
  }

  Future<void> _checkPermission() async {
    final granted = await WidgetSyncService.isNotificationAccessGranted();
    if (mounted) {
      setState(() {
        _accessGranted = granted;
        _checking = false;
      });
    }
  }

  Future<void> _openAccessSettings() async {
    setState(() => _triedOpeningSettings = true);
    await WidgetSyncService.openNotificationAccessSettings();
  }

  Future<void> _runDryRunTest() async {
    if (_testing) return;
    setState(() => _testing = true);
    final res = await WidgetSyncService.testParseNotification(_testCtrl.text);
    if (mounted) {
      setState(() {
        _testResult = res;
        _testing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final pal = context.palette;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(22, 14, 22, bottomInset + 24),
        child: SingleChildScrollView(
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
              const SizedBox(height: 16),
              Text(
                s.autoCapTitle,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: pal.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.autoCapBody,
                style: TextStyle(
                  fontSize: 12.5,
                  color: pal.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              // Android Notification Access Status Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _accessGranted ? pal.oliveTint : pal.cardSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _accessGranted ? pal.oliveBorder : pal.border,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _accessGranted
                          ? Icons.verified_user_rounded
                          : Icons.notifications_paused_rounded,
                      color: _accessGranted ? pal.oliveDark : pal.warning,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _checking
                                ? s.checkingPerm
                                : _accessGranted
                                    ? s.notifAccessActive
                                    : s.notifAccessInactive,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: pal.textPrimary,
                            ),
                          ),
                          Text(
                            _accessGranted
                                ? s.notifAccessActiveSub
                                : s.notifAccessInactiveSub,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    PressableScale(
                      onTap: _openAccessSettings,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: pal.dockActiveBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _accessGranted ? s.settingsBtn : s.allowBtn,
                          style: TextStyle(
                            color: pal.dockActiveFg,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Android 13-15 Restricted Settings 3-step guide for sideloaded APKs
              if (!_accessGranted && _triedOpeningSettings) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: pal.oatmeal,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: pal.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.restrictedTitle,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.restrictedSteps,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: pal.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      PressableScale(
                        onTap: WidgetSyncService.openAppDetailsSettings,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: pal.dockActiveBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            s.openAppInfoBtn,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: pal.dockActiveFg,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  s.enableAutoCapTitle,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  s.enableAutoCapSub,
                  style: const TextStyle(fontSize: 11.5),
                ),
                value: provider.autoCaptureEnabled,
                onChanged: (v) async {
                  await provider.setAutoCaptureEnabled(v);
                  if (v && !_accessGranted) {
                    await _openAccessSettings();
                  }
                },
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(height: 1),
              ),
              Text(
                s.testParserTitle,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: pal.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _testCtrl,
                maxLines: 2,
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: s.testParserHint,
                ),
              ),
              const SizedBox(height: 8),
              PressableScale(
                semanticsLabel: s.testParserSemantics,
                onTap: _testing ? null : _runDryRunTest,
                child: Container(
                  height: 42,
                  decoration: BoxDecoration(
                    color: pal.oliveTint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: pal.oliveBorder),
                  ),
                  child: Center(
                    child: Text(
                      _testing ? s.testingBtn : s.testNotifBtn,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: pal.oliveDark,
                      ),
                    ),
                  ),
                ),
              ),
              if (_testResult != null) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _testResult!.matched ? pal.oliveTint : pal.oatmeal,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          _testResult!.matched ? pal.oliveBorder : pal.border,
                    ),
                  ),
                  child: Text(
                    _testResult!.matched
                        ? s.testMatched(
                            _testResult!.title,
                            AppFormatters.rupiah(_testResult!.amount),
                          )
                        : s.testIgnored(_testResult!.reason),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _testResult!.matched
                          ? pal.oliveDark
                          : pal.textSecondary,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CapitalAndPeriodDialog extends StatefulWidget {
  final FinanceProvider provider;
  const _CapitalAndPeriodDialog({required this.provider});

  @override
  State<_CapitalAndPeriodDialog> createState() =>
      _CapitalAndPeriodDialogState();
}

class _CapitalAndPeriodDialogState extends State<_CapitalAndPeriodDialog> {
  late final TextEditingController _ctrl;
  late bool _useActual;
  late int _startDay;
  late bool _recapNotifEnabled;

  @override
  void initState() {
    super.initState();
    final cap = widget.provider.capitalConfig.manualCapital;
    _ctrl = TextEditingController(
      text: cap > 0 ? AppFormatters.plainNumber(cap) : '',
    );
    _useActual = widget.provider.capitalConfig.useActualIncome;
    _startDay = widget.provider.periodStartDay;
    _recapNotifEnabled = widget.provider.recapNotifEnabled;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final raw = _ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final manualVal = double.tryParse(raw) ?? 0;

    if (_startDay != widget.provider.periodStartDay) {
      await widget.provider.setPeriodStartDay(_startDay);
    }
    if (_recapNotifEnabled != widget.provider.recapNotifEnabled) {
      await widget.provider.setRecapNotifEnabled(_recapNotifEnabled);
    }
    await widget.provider.updateCapitalConfig(
      manualCapital: manualVal,
      useActualIncome: _useActual,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final s = widget.provider.strings;
    final isEn = widget.provider.isEnglish;
    return AlertDialog(
      title: Text(s.capitalDialogTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.autoFromIncomeTitle,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                s.periodIncomeSub(
                  AppFormatters.rupiah(widget.provider.monthlyIncome),
                ),
                style: const TextStyle(fontSize: 12),
              ),
              value: _useActual,
              onChanged: (v) => setState(() => _useActual = v),
            ),
            if (!_useActual) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _ctrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorFormatter()],
                decoration: InputDecoration(
                  labelText: s.manualCapitalLabel,
                  prefixText: 'Rp ',
                  hintText: '5.000.000',
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final preset in [1000000, 3000000, 5000000, 10000000])
                    ActionChip(
                      label: Text(
                        AppFormatters.compactRupiah(
                          preset.toDouble(),
                          isEn: isEn,
                        ),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        _ctrl.text =
                            AppFormatters.plainNumber(preset.toDouble());
                      },
                    ),
                ],
              ),
            ],
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: Divider(height: 1),
            ),
            Text(
              s.paydayTitle,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: pal.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _startDay == 1
                  ? s.paydayCalendarDesc
                  : s.paydayCustomDesc(_startDay),
              style: TextStyle(
                fontSize: 12,
                color: pal.textSecondary,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (final quickDay in [1, 25, 28]) ...[
                  ChoiceChip(
                    label: Text(s.dayChip(quickDay)),
                    selected: _startDay == quickDay,
                    onSelected: (_) => setState(() => _startDay = quickDay),
                  ),
                  const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.orPickDay,
                  style: TextStyle(
                    fontSize: 12,
                    color: pal.textSecondary,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline_rounded),
                      iconSize: 22,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: _startDay > 1
                          ? () => setState(() => _startDay--)
                          : null,
                    ),
                    SizedBox(
                      width: 30,
                      child: Text(
                        '$_startDay',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          color: pal.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      iconSize: 22,
                      padding: EdgeInsets.zero,
                      constraints:
                          const BoxConstraints(minWidth: 32, minHeight: 32),
                      onPressed: _startDay < 28
                          ? () => setState(() => _startDay++)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.recapNotifDialogTitle,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                s.recapNotifDialogSub(_startDay),
                style: const TextStyle(fontSize: 11.5),
              ),
              value: _recapNotifEnabled,
              onChanged: (v) => setState(() => _recapNotifEnabled = v),
            ),
            if (_recapNotifEnabled)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: pal.oliveDark,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () async {
                    final sent =
                        await WidgetSyncService.sendTestRecapNotification();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            sent ? s.testRecapSent : s.testRecapPermNeeded,
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(
                    Icons.notifications_active_outlined,
                    size: 16,
                  ),
                  label: Text(
                    s.testRecapNow,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.cancel),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(s.save),
        ),
      ],
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.motion(AppMotion.uiTransition),
        curve: AppMotion.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? pal.dockActiveBg : pal.oatmeal,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? pal.dockActiveFg : pal.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _BucketCard extends StatelessWidget {
  final BucketProgress progress;
  final bool hidden;
  const _BucketCard({required this.progress, this.hidden = false});

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final s = context.s;
    final bucket = progress.bucket;
    final color = Color(bucket.colorValue);
    final barColor = progress.isDepleted
        ? pal.expense
        : progress.isRunningLow
            ? pal.warning
            : color;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PressableScale(
        semanticsLabel: s.editBucketSemantics(bucket.name),
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => BucketFormDialog(existing: bucket),
          );
        },
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  bucket.name,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: pal.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (bucket.isSaving) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pal.oliveTint,
                                    borderRadius: BorderRadius.circular(99),
                                  ),
                                  child: Text(
                                    s.savingsBadge,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: pal.oliveDark,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            bucket.isSaving
                                ? s.targetAmount(
                                    AppFormatters.rupiahOrMasked(
                                      progress.allocated,
                                      hidden: hidden,
                                    ),
                                  )
                                : s.budgetAmount(
                                    AppFormatters.rupiahOrMasked(
                                      progress.allocated,
                                      hidden: hidden,
                                    ),
                                  ),
                            style: TextStyle(
                              fontSize: 12,
                              color: pal.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: pal.oatmeal,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        AppFormatters.percent(bucket.percentage),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: progress.usageRatio.clamp(0.0, 1.0),
                    minHeight: 7,
                    backgroundColor: pal.oatmeal,
                    color: barColor,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      bucket.isSaving
                          ? s.setAsideAmount(
                              AppFormatters.rupiahOrMasked(
                                progress.spent,
                                hidden: hidden,
                              ),
                            )
                          : s.usedAmount(
                              AppFormatters.rupiahOrMasked(
                                progress.spent,
                                hidden: hidden,
                              ),
                            ),
                      style: TextStyle(
                        fontSize: 12,
                        color: pal.textMuted,
                      ),
                    ),
                    Text(
                      bucket.isSaving
                          ? s.ofAmount(
                              AppFormatters.rupiahOrMasked(
                                progress.allocated,
                                hidden: hidden,
                              ),
                            )
                          : progress.isOverBudget
                              ? s.overByAmount(
                                  AppFormatters.rupiahOrMasked(
                                    progress.spent - progress.allocated,
                                    hidden: hidden,
                                  ),
                                )
                              : progress.isDepleted
                                  ? s.depleted100
                                  : s.leftAmount(
                                      AppFormatters.rupiahOrMasked(
                                        progress.remaining,
                                        hidden: hidden,
                                      ),
                                    ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: bucket.isSaving
                            ? pal.oliveDark
                            : progress.isDepleted
                                ? pal.expense
                                : progress.isRunningLow
                                    ? pal.warning
                                    : pal.oliveDark,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
