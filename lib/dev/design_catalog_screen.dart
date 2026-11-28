import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/brutal/brutal.dart';

/// Dev-only visual catalog showcasing all Warm Brutal tokens and primitives in
/// Light & Dark mode (accessible in debug builds via 5-second hold on version
/// text inside the About dialog).
class DesignCatalogScreen extends StatefulWidget {
  const DesignCatalogScreen({super.key});

  @override
  State<DesignCatalogScreen> createState() => _DesignCatalogScreenState();
}

class _DesignCatalogScreenState extends State<DesignCatalogScreen> {
  bool _previewDark = false;
  int _segment = 0;
  int _selectedChip = 0;
  double _progress = 0.65;

  @override
  Widget build(BuildContext context) {
    final theme = _previewDark ? AppTheme.darkTheme : AppTheme.lightTheme;

    return Theme(
      data: theme,
      child: Builder(
        builder: (ctx) {
          final c = AppColors.of(ctx);
          final swatches = [
            ('cream', c.cream),
            ('paper', c.paper),
            ('ink', c.ink),
            ('inkSoft', c.inkSoft),
            ('olive', c.olive),
            ('oliveDark', c.oliveDark),
            ('oliveTint', c.oliveTint),
            ('gold', c.gold),
            ('goldDeep', c.goldDeep),
            ('goldTint', c.goldTint),
            ('terracotta', c.terracotta),
            ('terracottaTint', c.terracottaTint),
            ('shadow', c.shadow),
          ];

          return Scaffold(
            backgroundColor: c.cream,
            appBar: AppBar(
              backgroundColor: c.cream,
              title: Text('Warm Brutal 2.0', style: AppType.title(color: c.text)),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: BrutalChip(
                    label: _previewDark ? 'Dark' : 'Light',
                    icon: _previewDark
                        ? Icons.dark_mode_rounded
                        : Icons.light_mode_rounded,
                    selected: _previewDark,
                    onTap: () => setState(() => _previewDark = !_previewDark),
                  ),
                ),
              ],
            ),
            body: ListView(
              padding: const EdgeInsets.all(AppShape.s16),
              children: [
                const SectionHeader(title: 'Color Tokens'),
                const SizedBox(height: AppShape.s8),
                Wrap(
                  spacing: AppShape.s8,
                  runSpacing: AppShape.s8,
                  children: [
                    for (final (name, color) in swatches)
                      BrutalBox(
                        width: 102,
                        radius: AppShape.radiusInput,
                        shadowOffset: AppShape.shadowSmall,
                        padding: const EdgeInsets.all(AppShape.s8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 28,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: c.border,
                                  width: AppShape.borderThin,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppType.caption(color: c.text),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppShape.s24),
                const SectionHeader(title: 'Typography (Offline TTF)'),
                const SizedBox(height: AppShape.s8),
                BrutalBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rp 12.500.000', style: AppType.display(color: c.text)),
                      const SizedBox(height: 6),
                      Text('Title · Bricolage 22', style: AppType.title(color: c.text)),
                      Text('Section · Bricolage 17', style: AppType.section(color: c.text)),
                      const SizedBox(height: 4),
                      Text('Body · Plus Jakarta Sans 14', style: AppType.body(color: c.text)),
                      Text('BodyStrong · Plus Jakarta Sans 14', style: AppType.bodyStrong(color: c.text)),
                      Text('Caption · Plus Jakarta Sans 12', style: AppType.caption(color: c.textSoft)),
                    ],
                  ),
                ),
                const SizedBox(height: AppShape.s24),
                const SectionHeader(title: 'Hero Gold Shadow + Stickers'),
                const SizedBox(height: AppShape.s8),
                BrutalBox(
                  fill: c.heroBg,
                  shadowColor: c.heroShadow,
                  shadowOffset: AppShape.shadowLarge,
                  radius: AppShape.radiusHero,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Saldo saat ini', style: AppType.caption(color: c.heroTextSoft)),
                          const SizedBox(height: 4),
                          Text('Rp 1.900.000', style: AppType.display(color: c.heroText, size: 28)),
                        ],
                      ),
                      const Column(
                        children: [
                          BrutalSticker(label: 'AMAN', tone: BrutalStickerTone.olive),
                          SizedBox(height: 8),
                          BrutalSticker(label: 'JEBOL', tone: BrutalStickerTone.terracotta),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppShape.s24),
                const SectionHeader(title: 'Buttons, Chips & Segmented'),
                const SizedBox(height: AppShape.s8),
                BrutalSegmented<int>(
                  options: const [
                    (0, 'Keluar'),
                    (1, 'Masuk'),
                    (2, 'Pindah'),
                  ],
                  value: _segment,
                  onChanged: (v) => setState(() => _segment = v),
                ),
                const SizedBox(height: AppShape.s12),
                Wrap(
                  spacing: AppShape.s8,
                  children: [
                    for (final (i, lbl) in [(0, 'Makan'), (1, 'Transport'), (2, 'Tabungan')])
                      BrutalChip(
                        label: lbl,
                        icon: Icons.circle,
                        selected: _selectedChip == i,
                        onTap: () => setState(() => _selectedChip = i),
                      ),
                  ],
                ),
                const SizedBox(height: AppShape.s12),
                BrutalButton.primary(label: 'Primary Button', onTap: () {}),
                const SizedBox(height: AppShape.s12),
                BrutalButton.dark(label: 'Dark Button', onTap: () {}),
                const SizedBox(height: AppShape.s12),
                Row(
                  children: [
                    Expanded(
                      child: BrutalButton.ghost(label: 'Ghost', onTap: () {}),
                    ),
                    const SizedBox(width: AppShape.s12),
                    Expanded(
                      child: BrutalButton.danger(label: 'Danger', onTap: () {}),
                    ),
                  ],
                ),
                const SizedBox(height: AppShape.s24),
                const SectionHeader(title: 'Progress Bars & ThesySprite'),
                const SizedBox(height: AppShape.s8),
                BrutalBox(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const BrutalProgressBar(value: 0.45),
                      const SizedBox(height: 10),
                      const BrutalProgressBar(value: 0.85),
                      const SizedBox(height: 10),
                      const BrutalProgressBar(value: 1.15),
                      const SizedBox(height: 12),
                      Slider(
                        value: _progress,
                        min: 0,
                        max: 1.2,
                        onChanged: (v) => setState(() => _progress = v),
                      ),
                      BrutalProgressBar(value: _progress),
                      const SizedBox(height: 16),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          ThesySprite(
                            asset: 'assets/mascot/mascot_guard.png',
                            size: 64,
                          ),
                          ThesySprite(
                            asset: 'assets/mascot/mascot_peek_open.png',
                            size: 64,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppShape.s24),
                SectionHeader(
                  title: 'Sample Transaction Card',
                  actionLabel: 'Semua →',
                  onAction: () {},
                ),
                const SizedBox(height: AppShape.s8),
                BrutalBox(
                  child: Row(
                    children: [
                      BrutalBox(
                        width: 40,
                        height: 40,
                        radius: AppShape.radiusBadge,
                        borderWidth: AppShape.borderThin,
                        fill: c.oliveTint,
                        shadowOffset: Offset.zero,
                        padding: EdgeInsets.zero,
                        child: Icon(Icons.local_cafe_rounded, size: 20, color: c.oliveDark),
                      ),
                      const SizedBox(width: AppShape.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Kopi Kenangan', style: AppType.bodyStrong(color: c.text)),
                            Text('Makan & Minum · 28 Nov', style: AppType.caption(color: c.textSoft)),
                          ],
                        ),
                      ),
                      Text(
                        '-Rp 20.000',
                        style: AppType.amount(size: 15, color: c.text),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
