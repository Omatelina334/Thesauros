import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../config/app_features.dart';
import '../dev/design_catalog_screen.dart';
import '../l10n/app_strings.dart';
import '../providers/finance_provider.dart';
import '../services/widget_sync_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/first_run_guide.dart';
import '../widgets/pressable_scale.dart';
import 'allocation_screen.dart';

/// Displays the clean About & Privacy dialog (reused by Sarang Thesy & Settings).
void showThesaurosAboutDialog(BuildContext context) {
  final pal = context.palette;
  final s = context.sRead;
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 12),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/logo/thesauros_emblem.png',
              width: 68,
              height: 68,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Thesauros',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: pal.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          _DevCatalogHoldTrigger(
            onTriggered: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DesignCatalogScreen(),
                ),
              );
            },
            child: Text(
              s.aboutVersionSub,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: pal.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: pal.oliveTint,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: pal.oliveBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.shield_outlined, size: 18, color: pal.oliveDark),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    s.aboutPrivacyBody,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: pal.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            showLicensePage(
              context: context,
              applicationName: 'Thesauros',
              applicationVersion: '2.0.0',
              applicationIcon: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/logo/thesauros_emblem.png',
                    width: 48,
                    height: 48,
                  ),
                ),
              ),
            );
          },
          child: Text(s.openSourceLicenses),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(s.close),
        ),
      ],
    ),
  );
}

/// Exports all transactions to a local UTF-8 CSV via Android SAF (reused by Settings & Share nest).
Future<void> exportThesaurosCsv(
  BuildContext context,
  FinanceProvider provider,
) async {
  final s = provider.strings;
  final now = provider.now;
  final stamp =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final fileName = 'thesauros-$stamp.csv';
  final csv = provider.buildTransactionsCsv();
  final saved = await WidgetSyncService.exportCsvFile(
    fileName: fileName,
    csvContent: csv,
  );
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? s.exportCsvSuccess(fileName, provider.transactions.length)
              : s.exportCsvCanceled,
        ),
      ),
    );
}

class SettingsScreen extends StatelessWidget {
  final void Function(GuideTopic topic, {bool replay})? onStartGuide;

  const SettingsScreen({super.key, this.onStartGuide});

  Future<void> _showAdjustBalanceDialog(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final s = provider.strings;
    final ctrl = TextEditingController(
      text: provider.totalBalance > 0
          ? AppFormatters.plainNumber(provider.totalBalance)
          : '',
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) {
          final pal = ctx.palette;
          final rawDigits = ctrl.text.replaceAll(RegExp(r'[^0-9]'), '');
          final target = double.tryParse(rawDigits) ?? 0;
          final diff = target - provider.totalBalance.roundToDouble();
          return AlertDialog(
            title: Text(s.adjustBalanceTitle),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.adjustBalanceCurrent(
                      AppFormatters.rupiah(provider.totalBalance),
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: pal.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    keyboardType: TextInputType.number,
                    autofocus: true,
                    inputFormatters: [ThousandsSeparatorFormatter()],
                    onChanged: (_) => setLocalState(() {}),
                    decoration: InputDecoration(
                      labelText: s.adjustBalanceInputLabel,
                      prefixText: 'Rp ',
                      hintText: '0',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: pal.oatmeal,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      diff == 0
                          ? s.adjustBalanceExact
                          : s.adjustBalanceDiffNote(
                              AppFormatters.rupiah(diff, showSign: true),
                            ),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: diff == 0
                            ? pal.textSecondary
                            : diff > 0
                                ? pal.income
                                : pal.expense,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(s.cancel),
              ),
              ElevatedButton(
                onPressed: diff == 0
                    ? null
                    : () async {
                        final recorded = await provider.adjustBalanceTo(target);
                        if (!ctx.mounted) return;
                        Navigator.of(ctx).pop();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..clearSnackBars()
                            ..showSnackBar(
                              SnackBar(
                                content: Text(
                                  s.adjustmentRecordedSnack(
                                    AppFormatters.rupiah(
                                      recorded,
                                      showSign: true,
                                    ),
                                  ),
                                ),
                              ),
                            );
                        }
                      },
                child: Text(s.saveAdjustment),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();
  }

  Future<void> _showAdminFeePresetsDialog(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final s = provider.strings;
    final ctrl = TextEditingController(
      text: provider.adminFeePresets.join(', '),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.adminFeePresetsTitle),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.text,
          decoration: InputDecoration(
            hintText: '0, 1000, 2500, 6500',
            helperText: s.adminFeePresetsSub,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              final list = ctrl.text
                  .split(',')
                  .map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')))
                  .whereType<int>()
                  .toList();
              await provider.setAdminFeePresets(list);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _showNicknameDialog(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final s = provider.strings;
    final ctrl = TextEditingController(text: provider.nickname);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.nicknameTitle),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          maxLength: 24,
          decoration: InputDecoration(
            hintText: s.nicknameHint,
            helperText: s.nicknameHelper,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          ElevatedButton(
            onPressed: () async {
              await provider.setNickname(ctrl.text);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: Text(s.save),
          ),
        ],
      ),
    );
    ctrl.dispose();
  }

  Future<void> _exportCsv(
    BuildContext context,
    FinanceProvider provider,
  ) =>
      exportThesaurosCsv(context, provider);

  Future<void> _confirmResetAllData(
    BuildContext context,
    FinanceProvider provider,
  ) async {
    final s = provider.strings;
    final ctrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocalState) {
          final pal = ctx.palette;
          final typed = ctrl.text.trim().toUpperCase();
          final match = typed == 'HAPUS' || typed == 'DELETE';
          return AlertDialog(
            title: Text(
              s.resetDialogTitle,
              style: TextStyle(color: pal.expense, fontWeight: FontWeight.w800),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.resetDialogBody,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.45,
                    color: pal.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl,
                  textCapitalization: TextCapitalization.characters,
                  onChanged: (_) => setLocalState(() {}),
                  decoration: InputDecoration(
                    labelText: s.resetConfirmLabel,
                    hintText: s.resetConfirmWord,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text(s.cancel),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: pal.expense,
                  foregroundColor: AppTheme.cream,
                ),
                onPressed: match ? () => Navigator.of(ctx).pop(true) : null,
                child: Text(s.deletePermanently),
              ),
            ],
          );
        },
      ),
    );
    ctrl.dispose();

    if (confirmed == true) {
      HapticFeedback.heavyImpact();
      await provider.resetAllData();
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final pal = context.palette;

    return Scaffold(
      backgroundColor: pal.canvas,
      appBar: AppBar(
        backgroundColor: pal.canvas,
        title: Text(s.settingsTitle),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 36),
        children: [
          // 1. KEUANGAN / FINANCE
          _SectionHeader(s.secFinance),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.calendar_month_rounded,
                title: s.paydayAndBudget,
                subtitle: provider.capitalConfig.useActualIncome
                    ? s.paydayAndBudgetAutoSub(provider.periodStartDay)
                    : s.paydayAndBudgetManualSub(
                        provider.periodStartDay,
                        AppFormatters.compactOrMasked(
                          provider.capitalConfig.manualCapital,
                          hidden: provider.hideAmounts,
                          isEn: isEn,
                        ),
                      ),
                onTap: () => showModalAndPeriodDialog(context, provider),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsTile(
                icon: Icons.tune_rounded,
                title: s.adjustBalanceTitle,
                subtitle: s.adjustBalanceSub(
                  AppFormatters.rupiahOrMasked(
                    provider.totalBalance,
                    hidden: provider.hideAmounts,
                  ),
                ),
                onTap: () => _showAdjustBalanceDialog(context, provider),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsTile(
                icon: Icons.swap_horiz_rounded,
                title: s.adminFeePresetsTitle,
                subtitle: provider.adminFeePresets
                    .map((n) => n == 0 ? s.freeFee : AppFormatters.plainNumber(n.toDouble()))
                    .join(' · '),
                onTap: () => _showAdminFeePresetsDialog(context, provider),
              ),
            ],
          ),

          // 2. PENCATATAN & PENGINGAT / LOGGING & REMINDERS
          const SizedBox(height: 20),
          _SectionHeader(s.secLogging),
          _SettingsGroup(
            children: [
              if (kAutoCaptureSupported) ...[
                _SettingsTile(
                  icon: Icons.notifications_active_outlined,
                  title: s.autoCapTileTitle,
                  subtitle: provider.autoCaptureEnabled
                      ? s.autoCapTileOnSub
                      : s.autoCapTileOffSub,
                  onTap: () => showAutoCaptureSettingsSheet(context, provider),
                ),
                const Divider(height: 1, indent: 52),
              ],
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                secondary: Icon(
                  Icons.event_repeat_rounded,
                  size: 21,
                  color: pal.textPrimary,
                ),
                title: Text(
                  s.recapTileTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
                subtitle: Text(
                  s.recapTileSub(provider.periodStartDay),
                  style: TextStyle(fontSize: 12, color: pal.textMuted),
                ),
                value: provider.recapNotifEnabled,
                onChanged: provider.setRecapNotifEnabled,
              ),
            ],
          ),

          // 3. TAMPILAN & THESY / APPEARANCE & THESY
          const SizedBox(height: 20),
          _SectionHeader(s.secAppearance),
          _SettingsGroup(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.appThemeLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _ChoicePill(
                          label: s.themeLight,
                          selected: provider.themeMode == ThemeMode.light,
                          onTap: () => provider.setThemeMode(ThemeMode.light),
                        ),
                        const SizedBox(width: 8),
                        _ChoicePill(
                          label: s.themeDark,
                          selected: provider.themeMode == ThemeMode.dark,
                          onTap: () => provider.setThemeMode(ThemeMode.dark),
                        ),
                        const SizedBox(width: 8),
                        _ChoicePill(
                          label: s.themeSystem,
                          selected: provider.themeMode == ThemeMode.system,
                          onTap: () => provider.setThemeMode(ThemeMode.system),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 14, endIndent: 14),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.appLanguageLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _ChoicePill(
                          label: s.langIndonesian,
                          selected: provider.languageMode == 'id',
                          onTap: () => provider.setLanguageMode('id'),
                        ),
                        const SizedBox(width: 8),
                        _ChoicePill(
                          label: s.langEnglish,
                          selected: provider.languageMode == 'en',
                          onTap: () => provider.setLanguageMode('en'),
                        ),
                        const SizedBox(width: 8),
                        _ChoicePill(
                          label: s.langSystem,
                          selected: provider.languageMode == 'system',
                          onTap: () => provider.setLanguageMode('system'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 14, endIndent: 14),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                secondary: Icon(
                  provider.hideAmounts
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  size: 21,
                  color: pal.textPrimary,
                ),
                title: Text(
                  s.hideAmountsTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
                subtitle: Text(
                  s.hideAmountsSub,
                  style: TextStyle(fontSize: 12, color: pal.textMuted),
                ),
                value: provider.hideAmounts,
                onChanged: provider.setHideAmounts,
              ),
              const Divider(height: 1, indent: 52),
              _SettingsTile(
                icon: Icons.badge_outlined,
                title: s.nicknameTitle,
                subtitle: provider.nickname.isEmpty
                    ? s.nicknameUnset
                    : provider.nickname,
                onTap: () => _showNicknameDialog(context, provider),
              ),
              const Divider(height: 1, indent: 14, endIndent: 14),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.thesyMotionLabel,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _ChoicePill(
                          label: s.motionNormal,
                          selected: provider.thesyMotionMode == 'normal',
                          onTap: () => provider.setThesyMotionMode('normal'),
                        ),
                        const SizedBox(width: 8),
                        _ChoicePill(
                          label: s.motionReduced,
                          selected: provider.thesyMotionMode == 'reduced',
                          onTap: () => provider.setThesyMotionMode('reduced'),
                        ),
                        const SizedBox(width: 8),
                        _ChoicePill(
                          label: s.motionHidden,
                          selected: provider.thesyMotionMode == 'hidden',
                          onTap: () => provider.setThesyMotionMode('hidden'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, indent: 52),
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 2,
                ),
                secondary: Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 20,
                  color: pal.textPrimary,
                ),
                title: Text(
                  s.thesyBubbleTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
                subtitle: Text(
                  s.thesyBubbleSub,
                  style: TextStyle(fontSize: 12, color: pal.textMuted),
                ),
                value: provider.thesyBubbleEnabled,
                onChanged: provider.setThesyBubbleEnabled,
              ),
            ],
          ),

          // 4. KEAMANAN & DATA / SECURITY & DATA
          const SizedBox(height: 20),
          _SectionHeader(s.secSecurity),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.download_rounded,
                title: s.exportCsvTitle,
                subtitle: s.exportCsvSub(provider.transactions.length),
                onTap: () => _exportCsv(context, provider),
              ),
              const Divider(height: 1, indent: 52),
              _SettingsTile(
                icon: Icons.delete_forever_rounded,
                title: s.resetAllTitle,
                subtitle: s.resetAllSub,
                destructive: true,
                onTap: () => _confirmResetAllData(context, provider),
              ),
            ],
          ),

          // 5. BANTUAN & PANDUAN (PER TOPIK) / HELP & GUIDES
          if (onStartGuide != null) ...[
            const SizedBox(height: 20),
            _SectionHeader(s.secHelp),
            _SettingsGroup(
              children: [
                _SettingsTile(
                  icon: Icons.home_outlined,
                  title: s.guideBerandaTitle,
                  subtitle: s.guideBerandaSub,
                  onTap: () => onStartGuide!(GuideTopic.beranda, replay: true),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsTile(
                  icon: Icons.pie_chart_outline_rounded,
                  title: s.guideAlokasiTitle,
                  subtitle: s.guideAlokasiSub,
                  onTap: () => onStartGuide!(GuideTopic.alokasi, replay: true),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsTile(
                  icon: Icons.calendar_month_outlined,
                  title: s.guideRiwayatTitle,
                  subtitle: s.guideRiwayatSub,
                  onTap: () => onStartGuide!(GuideTopic.riwayat, replay: true),
                ),
                const Divider(height: 1, indent: 52),
                _SettingsTile(
                  icon: kAutoCaptureSupported
                      ? Icons.notifications_active_outlined
                      : Icons.widgets_outlined,
                  title: kAutoCaptureSupported
                      ? s.guideAutoCatatTitle
                      : s.guideWidgetOnlyTitle,
                  subtitle: kAutoCaptureSupported
                      ? s.guideAutoCatatSub
                      : s.guideWidgetOnlySub,
                  onTap: () =>
                      onStartGuide!(GuideTopic.autoCatat, replay: true),
                ),
              ],
            ),
          ],

          // 6. TENTANG / ABOUT
          const SizedBox(height: 20),
          _SectionHeader(s.secAbout),
          _SettingsGroup(
            children: [
              _SettingsTile(
                icon: Icons.shield_outlined,
                title: s.aboutRowTitle,
                subtitle: s.aboutRowSub,
                onTap: () => showThesaurosAboutDialog(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;
  const _SectionHeader(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.7,
          color: context.palette.textMuted,
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  final List<Widget> children;
  const _SettingsGroup({required this.children});

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: pal.cardSurface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final fg = destructive ? pal.expense : pal.textPrimary;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Icon(icon, size: 21, color: fg),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(fontSize: 12, color: pal.textMuted),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: destructive ? pal.expense : pal.textMuted,
      ),
    );
  }
}

class _ChoicePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChoicePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Expanded(
      child: PressableScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(AppMotion.uiTransition),
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? pal.dockActiveBg : pal.oatmeal,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? pal.dockActiveBg : pal.border,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? pal.dockActiveFg : pal.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the dev-only Warm Brutal design catalog after a 5-second hold on the
/// version text (debug builds only).
class _DevCatalogHoldTrigger extends StatefulWidget {
  final Widget child;
  final VoidCallback onTriggered;

  const _DevCatalogHoldTrigger({
    required this.child,
    required this.onTriggered,
  });

  @override
  State<_DevCatalogHoldTrigger> createState() => _DevCatalogHoldTriggerState();
}

class _DevCatalogHoldTriggerState extends State<_DevCatalogHoldTrigger> {
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (_) {
        _timer?.cancel();
        _timer = Timer(const Duration(seconds: 5), () {
          if (!mounted) return;
          HapticFeedback.mediumImpact();
          widget.onTriggered();
        });
      },
      onLongPressEnd: (_) => _timer?.cancel(),
      onLongPressCancel: () => _timer?.cancel(),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        child: widget.child,
      ),
    );
  }
}
