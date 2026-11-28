import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/squarify.dart';
import 'brutal/brutal.dart';

/// Render model for a single block inside [SpendingTreemap].
class TreemapBlockData {
  final String id;
  final String label;
  final double value;
  final Color baseColor;
  final double usage; // >= 1.0 displays JEBOL sticker
  final bool isSaving; // displays TABUNG sticker
  final double? deltaPercent;
  final VoidCallback? onTap;

  const TreemapBlockData({
    required this.id,
    required this.label,
    required this.value,
    required this.baseColor,
    this.usage = 0,
    this.isSaving = false,
    this.deltaPercent,
    this.onTap,
  });
}

/// Reusable Warm Brutal squarified treemap widget used by:
/// - Beranda Mini Peta (`compact: true`, max 4 blocks, height 120dp)
/// - Peta Pengeluaran Section 1 (`compact: false`, height 280dp)
/// - Detail Pos merchant breakdown (`compact: false`, height 210dp)
///
/// Wrapped in [RepaintBoundary] and caches computed rects by size + data signature
/// so scrolling stays smooth at 60 fps on mid-range Android devices.
class SpendingTreemap extends StatefulWidget {
  final List<TreemapBlockData> items;
  final double height;
  final bool compact;
  final bool hideAmounts;
  final bool showDelta;
  final bool isEnglish;
  final String othersLabel;
  final String overStickerLabel;
  final String saveStickerLabel;
  final VoidCallback? onTapOthers;

  const SpendingTreemap({
    super.key,
    required this.items,
    this.height = 280,
    this.compact = false,
    this.hideAmounts = false,
    this.showDelta = false,
    this.isEnglish = false,
    this.othersLabel = 'Lainnya',
    this.overStickerLabel = 'JEBOL',
    this.saveStickerLabel = 'TABUNG',
    this.onTapOthers,
  });

  @override
  State<SpendingTreemap> createState() => _SpendingTreemapState();
}

class _SpendingTreemapState extends State<SpendingTreemap>
    with SingleTickerProviderStateMixin {
  late final AnimationController _enterCtrl;

  // Layout cache keyed by (width, height, signature)
  double? _cachedW;
  double? _cachedH;
  String? _cachedSig;
  List<GroupedTreemapItem<TreemapBlockData>> _cachedGrouped = const [];
  List<Rect> _cachedRects = const [];

  @override
  void initState() {
    super.initState();
    _enterCtrl = AnimationController(
      vsync: this,
      duration: AppMotion.slow,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (context.reduceMotion) {
        _enterCtrl.value = 1.0;
      } else {
        _enterCtrl.forward();
      }
    });
  }

  @override
  void dispose() {
    _enterCtrl.dispose();
    super.dispose();
  }

  String _signature() {
    final buf = StringBuffer('${widget.compact}|${widget.othersLabel}|');
    for (final item in widget.items) {
      buf.write('${item.id}:${item.value.round()}:');
    }
    return buf.toString();
  }

  void _ensureLayout(double width, double height) {
    final sig = _signature();
    if (_cachedW == width && _cachedH == height && _cachedSig == sig) {
      return;
    }
    _cachedW = width;
    _cachedH = height;
    _cachedSig = sig;

    _cachedGrouped = groupSmallTreemapItems<TreemapBlockData>(
      items: widget.items,
      valueOf: (e) => e.value,
      labelOf: (e) => e.label,
      othersLabel: widget.othersLabel,
      minShare: 0.04,
      maxBlocks: widget.compact ? 4 : null,
    );

    _cachedRects = squarify(
      _cachedGrouped.map((e) => e.value).toList(growable: false),
      Rect.fromLTWH(0, 0, width, height),
      gap: 6.0,
    );
  }

  void _showTooltip(
    BuildContext context,
    String label,
    double amount,
    double sharePct,
  ) {
    HapticFeedback.mediumImpact();
    final amtText = AppFormatters.rupiahOrMasked(
      amount,
      hidden: widget.hideAmounts,
    );
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text('$label · $amtText (${sharePct.round()}%)'),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final total = widget.items.fold<double>(0, (s, e) => s + e.value);
    if (total <= 0) return SizedBox(height: widget.height);

    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            _ensureLayout(w, h);

            return Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < _cachedGrouped.length; i++)
                  _buildBlock(
                    context: context,
                    c: c,
                    index: i,
                    slice: _cachedGrouped[i],
                    rect: _cachedRects[i],
                    total: total,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBlock({
    required BuildContext context,
    required AppColorsData c,
    required int index,
    required GroupedTreemapItem<TreemapBlockData> slice,
    required Rect rect,
    required double total,
  }) {
    if (rect.width <= 4 || rect.height <= 4) {
      return const SizedBox.shrink();
    }

    final payload = slice.payload;
    final baseColor = payload?.baseColor ?? c.textSoft;
    final isOver =
        payload != null && !payload.isSaving && payload.usage >= 1.0;
    final isSaving = payload?.isSaving ?? false;
    final sharePct = (slice.value / total) * 100.0;
    final fill = Color.lerp(c.paper, baseColor, 0.20)!;
    final borderColor = isOver ? c.terracotta : c.border;

    final start = (index * 0.08).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final anim = CurvedAnimation(
      parent: _enterCtrl,
      curve: Interval(start, end, curve: AppMotion.easeOut),
    );

    final showLabel = rect.width >= 54 && rect.height >= 36;
    final showAmount = rect.width >= 66 && rect.height >= 56;
    final showPercent = !widget.compact && rect.width >= 72 && rect.height >= 78;
    final showSticker =
        !widget.compact && rect.width >= 90 && rect.height >= 64 && (isOver || isSaving);
    final showDelta = widget.showDelta &&
        payload?.deltaPercent != null &&
        rect.width >= 78 &&
        rect.height >= 88;

    final onTap = slice.isOthers
        ? (widget.onTapOthers ?? payload?.onTap)
        : payload?.onTap;

    final semanticAmt = AppFormatters.rupiahOrMasked(
      slice.value,
      hidden: widget.hideAmounts,
    );

    return Positioned(
      left: rect.left,
      top: rect.top,
      width: rect.width,
      height: rect.height,
      child: AnimatedBuilder(
        animation: anim,
        builder: (_, child) {
          final v = anim.value;
          return Opacity(
            opacity: v,
            child: Transform.scale(
              scale: 0.92 + 0.08 * v,
              child: child,
            ),
          );
        },
        child: Semantics(
          button: onTap != null,
          label: '${slice.label}, $semanticAmt, ${sharePct.round()}%',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap != null
                ? () {
                    HapticFeedback.selectionClick();
                    onTap();
                  }
                : null,
            onLongPress: () => _showTooltip(
              context,
              slice.label,
              slice.value,
              sharePct,
            ),
            child: BrutalBox(
              fill: fill,
              borderColor: borderColor,
              borderWidth: AppShape.border,
              radius: AppShape.radiusInput,
              shadowColor: isOver ? c.terracotta : c.shadow,
              shadowOffset: AppShape.shadowSmall,
              padding: EdgeInsets.all(widget.compact ? 7 : 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (showLabel)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            slice.label,
                            maxLines: rect.height >= 100 ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppType.bodyStrong(color: c.text).copyWith(
                              fontSize: widget.compact ? 11.5 : 13,
                              height: 1.15,
                            ),
                          ),
                        ),
                        if (showSticker) ...[
                          const SizedBox(width: 4),
                          BrutalSticker(
                            label: isOver
                                ? widget.overStickerLabel
                                : widget.saveStickerLabel,
                            tone: isOver
                                ? BrutalStickerTone.terracotta
                                : BrutalStickerTone.olive,
                          ),
                        ],
                      ],
                    ),
                  if (showAmount)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppFormatters.compactOrMasked(
                            slice.value,
                            hidden: widget.hideAmounts,
                            isEn: widget.isEnglish,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppType.amount(
                            size: widget.compact ? 12.5 : 15,
                            color: c.text,
                          ),
                        ),
                        if (showPercent || showDelta)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Row(
                              children: [
                                if (showPercent)
                                  Text(
                                    '${sharePct.round()}%',
                                    style: AppType.caption(color: c.textSoft)
                                        .copyWith(fontSize: 11),
                                  ),
                                if (showDelta) ...[
                                  const SizedBox(width: 6),
                                  _DeltaChip(delta: payload!.deltaPercent!),
                                ],
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DeltaChip extends StatelessWidget {
  final double delta;
  const _DeltaChip({required this.delta});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final up = delta >= 0;
    final fg = up ? c.terracotta : c.oliveDark;
    final pct = delta.abs().round();
    return Text(
      '${up ? '▲' : '▼'} $pct%',
      style: AppType.caption(color: fg).copyWith(
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}
