import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/finance_provider.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../widgets/pressable_scale.dart';

class _InkWaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 22);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height + 10,
      size.width * 0.5,
      size.height - 16,
    );
    path.quadraticBezierTo(
      size.width * 0.75,
      size.height - 40,
      size.width,
      size.height - 14,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _capitalCtrl = TextEditingController();
  String _selectedPreset = 'default';
  bool _applyToNextPeriod = false;
  bool _saving = false;

  @override
  void dispose() {
    _capitalCtrl.dispose();
    super.dispose();
  }

  Future<void> _finish({bool skip = false}) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final provider = context.read<FinanceProvider>();
      final raw = _capitalCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
      final openingAmount = skip ? 0.0 : (double.tryParse(raw) ?? 0.0);

      await provider.completeOnboarding(
        initialManualCapital: openingAmount,
        presetKey: skip ? null : _selectedPreset,
        applyToNextPeriod: !skip && _applyToNextPeriod,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FinanceProvider>();
    final s = provider.strings;
    final isEn = provider.isEnglish;
    final pal = context.palette;
    final remainingDays = provider.remainingDaysInPeriod;
    final nearEndOfPeriod = remainingDays > 0 && remainingDays < 7;
    final nextMonthDate = DateTime(
      provider.selectedMonth.year,
      provider.selectedMonth.month + 1,
      1,
    );

    return Scaffold(
      backgroundColor: pal.canvas,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Charcoal Ink Wave + Mascot Guarding Chest
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                ClipPath(
                  clipper: _InkWaveClipper(),
                  child: Container(
                    height: 244,
                    width: double.infinity,
                    color: AppTheme.ink,
                    child: SafeArea(
                      bottom: false,
                      child: Align(
                        alignment: Alignment.topRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12, top: 4),
                          child: TextButton(
                            onPressed:
                                _saving ? null : () => _finish(skip: true),
                            child: Text(
                              s.skip,
                              style: const TextStyle(
                                color: AppTheme.onInkOlive,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 6,
                  child: Container(
                    width: 148,
                    height: 148,
                    decoration: BoxDecoration(
                      color: pal.oliveTint,
                      shape: BoxShape.circle,
                      border: Border.all(color: pal.olive, width: 2.5),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.ink.withValues(alpha: 0.14),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(14),
                    child: Image.asset(
                      'assets/mascot/mascot_guard.png',
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.onboardingHeadline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: pal.textPrimary,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.onboardingSub,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: pal.textSecondary,
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: pal.cardSurface,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: pal.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          s.onboardingHoldQuestion,
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          s.onboardingHoldHint,
                          style: TextStyle(
                            color: pal.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _capitalCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [ThousandsSeparatorFormatter()],
                          style: TextStyle(
                            color: pal.textPrimary,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: const InputDecoration(
                            prefixText: 'Rp ',
                            hintText: '5.000.000',
                          ),
                        ),
                        if (nearEndOfPeriod) ...[
                          const SizedBox(height: 12),
                          Text(
                            s.onboardingEndOfPeriod(remainingDays),
                            style: TextStyle(
                              color: pal.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: _PresetOption(
                                  title: s.onboardingRestOf(
                                    AppFormatters.shortMonthLabel(
                                      provider.selectedMonth,
                                      isEn: isEn,
                                    ),
                                  ),
                                  selected: !_applyToNextPeriod,
                                  onTap: () => setState(
                                    () => _applyToNextPeriod = false,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _PresetOption(
                                  title: s.onboardingNextPeriod(
                                    AppFormatters.shortMonthLabel(
                                      nextMonthDate,
                                      isEn: isEn,
                                    ),
                                  ),
                                  selected: _applyToNextPeriod,
                                  onTap: () => setState(
                                    () => _applyToNextPeriod = true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          s.onboardingPresetTitle,
                          style: TextStyle(
                            color: pal.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _PresetOption(
                          title: s.onboardingPresetStd,
                          selected: _selectedPreset == 'default',
                          onTap: () =>
                              setState(() => _selectedPreset = 'default'),
                        ),
                        const SizedBox(height: 8),
                        _PresetOption(
                          title: s.onboardingPreset503020,
                          selected: _selectedPreset == '50_30_20',
                          onTap: () =>
                              setState(() => _selectedPreset = '50_30_20'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  PressableScale(
                    semanticsLabel: s.onboardingStartSemantics,
                    onTap: _saving ? null : () => _finish(skip: false),
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: pal.olive,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.oliveDark.withValues(alpha: 0.2),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: _saving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: AppTheme.ink,
                                ),
                              )
                            : Text(
                                s.onboardingStartBtn,
                                style: const TextStyle(
                                  color: AppTheme.ink,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    s.onboardingOfflineNote,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: pal.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PresetOption extends StatelessWidget {
  final String title;
  final bool selected;
  final VoidCallback onTap;

  const _PresetOption({
    required this.title,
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
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? pal.oliveTint : pal.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? pal.olive : pal.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 17,
              color: selected ? pal.oliveDark : pal.textMuted,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? pal.oliveDark : pal.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
