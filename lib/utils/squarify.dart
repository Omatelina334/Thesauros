import 'dart:math' as math;
import 'dart:ui' show Rect;

/// Bruls, Huizing, van Wijk squarified treemap layout.
///
/// Accepts a list of positive values and a bounding [Rect], returning a list of
/// [Rect]s in the **exact same order** as [values].
///
/// Pass [gap] (e.g. `6.0` for UI blocks) to inset every rect by `gap / 2` on
/// each side (`3.0` dp per side -> `6.0` dp between adjacent blocks). When
/// [gap] is `0.0` (default), the sum of all output rect areas equals the area
/// of [bounds] with zero overlap.
List<Rect> squarify(
  List<double> values,
  Rect bounds, {
  double gap = 0.0,
}) {
  if (values.isEmpty || bounds.width <= 0 || bounds.height <= 0) {
    return const [];
  }

  final indexed = <_IndexedVal>[];
  double total = 0;
  for (var i = 0; i < values.length; i++) {
    final v = values[i];
    if (v > 0) {
      indexed.add(_IndexedVal(i, v));
      total += v;
    }
  }
  if (indexed.isEmpty || total <= 0) {
    return List<Rect>.filled(values.length, Rect.zero);
  }

  // Sort descending by value so squarification yields near-square aspect ratios
  indexed.sort((a, b) => b.value.compareTo(a.value));

  final totalArea = bounds.width * bounds.height;
  final scaled = indexed
      .map((e) => _IndexedVal(e.index, (e.value / total) * totalArea))
      .toList();

  final placed = List<Rect>.filled(values.length, Rect.zero);
  var remaining = bounds;
  var cursor = 0;

  while (cursor < scaled.length &&
      remaining.width > 1e-6 &&
      remaining.height > 1e-6) {
    final shortSide = math.min(remaining.width, remaining.height);
    final row = <_IndexedVal>[scaled[cursor]];
    var rowSum = scaled[cursor].value;
    cursor++;

    var bestWorst = _worstAspect(row, rowSum, shortSide);
    while (cursor < scaled.length) {
      final candidate = scaled[cursor];
      final nextSum = rowSum + candidate.value;
      row.add(candidate);
      final nextWorst = _worstAspect(row, nextSum, shortSide);
      if (nextWorst <= bestWorst) {
        rowSum = nextSum;
        bestWorst = nextWorst;
        cursor++;
      } else {
        row.removeLast();
        break;
      }
    }

    // Lay out [row] along the shorter edge of [remaining]
    final horizontalStrip = remaining.width >= remaining.height;
    if (horizontalStrip) {
      // Vertical column on the left edge of [remaining]
      final stripW = (rowSum / remaining.height).clamp(0.0, remaining.width);
      var y = remaining.top;
      for (var i = 0; i < row.length; i++) {
        final item = row[i];
        final h = i == row.length - 1
            ? (remaining.bottom - y).clamp(0.0, remaining.height)
            : (stripW > 0 ? item.value / stripW : 0.0);
        placed[item.index] = Rect.fromLTWH(remaining.left, y, stripW, h);
        y += h;
      }
      remaining = Rect.fromLTRB(
        remaining.left + stripW,
        remaining.top,
        remaining.right,
        remaining.bottom,
      );
    } else {
      // Horizontal row along the top edge of [remaining]
      final stripH = (rowSum / remaining.width).clamp(0.0, remaining.height);
      var x = remaining.left;
      for (var i = 0; i < row.length; i++) {
        final item = row[i];
        final w = i == row.length - 1
            ? (remaining.right - x).clamp(0.0, remaining.width)
            : (stripH > 0 ? item.value / stripH : 0.0);
        placed[item.index] = Rect.fromLTWH(x, remaining.top, w, stripH);
        x += w;
      }
      remaining = Rect.fromLTRB(
        remaining.left,
        remaining.top + stripH,
        remaining.right,
        remaining.bottom,
      );
    }
  }

  if (gap <= 0) return placed;

  final half = gap / 2.0;
  return placed.map((r) {
    if (r == Rect.zero) return Rect.zero;
    final nw = math.max(0.0, r.width - gap);
    final nh = math.max(0.0, r.height - gap);
    return Rect.fromLTWH(
      r.left + math.min(half, r.width / 2),
      r.top + math.min(half, r.height / 2),
      nw,
      nh,
    );
  }).toList(growable: false);
}

double _worstAspect(List<_IndexedVal> row, double sumArea, double shortSide) {
  if (row.isEmpty || sumArea <= 0 || shortSide <= 0) return double.infinity;
  var minA = row.first.value;
  var maxA = row.first.value;
  for (var i = 1; i < row.length; i++) {
    final v = row[i].value;
    if (v < minA) minA = v;
    if (v > maxA) maxA = v;
  }
  if (minA <= 0) return double.infinity;
  final s2 = shortSide * shortSide;
  final sum2 = sumArea * sumArea;
  return math.max((s2 * maxA) / sum2, sum2 / (s2 * minA));
}

class _IndexedVal {
  final int index;
  final double value;
  const _IndexedVal(this.index, this.value);
}

/// Groups items whose share of the total is `< minShare` (default 4%) into a
/// single "Lainnya" entry so treemap blocks never become untappably tiny.
class GroupedTreemapItem<T> {
  final T? payload;
  final List<T> mergedPayloads;
  final String label;
  final double value;
  final bool isOthers;

  const GroupedTreemapItem({
    this.payload,
    this.mergedPayloads = const [],
    required this.label,
    required this.value,
    this.isOthers = false,
  });
}

List<GroupedTreemapItem<T>> groupSmallTreemapItems<T>({
  required List<T> items,
  required double Function(T) valueOf,
  required String Function(T) labelOf,
  required String othersLabel,
  double minShare = 0.04,
  int? maxBlocks,
}) {
  final positive = items.where((e) => valueOf(e) > 0).toList()
    ..sort((a, b) => valueOf(b).compareTo(valueOf(a)));
  if (positive.isEmpty) return const [];

  final total = positive.fold<double>(0.0, (s, e) => s + valueOf(e));
  if (total <= 0) return const [];

  final kept = <T>[];
  final merged = <T>[];

  for (var i = 0; i < positive.length; i++) {
    final item = positive[i];
    final share = valueOf(item) / total;
    final exceedsMax = maxBlocks != null && kept.length >= maxBlocks - 1 && i < positive.length - 1;
    if (share < minShare || exceedsMax) {
      merged.add(item);
    } else {
      kept.add(item);
    }
  }

  // If every single item was < minShare (e.g. 30 tiny equal buckets), keep top ones
  if (kept.isEmpty && merged.isNotEmpty) {
    final limit = maxBlocks ?? 6;
    kept.addAll(merged.take(limit - 1));
    final rest = merged.skip(limit - 1).toList();
    merged
      ..clear()
      ..addAll(rest);
  }

  final out = <GroupedTreemapItem<T>>[
    for (final k in kept)
      GroupedTreemapItem<T>(
        payload: k,
        label: labelOf(k),
        value: valueOf(k),
      ),
  ];

  if (merged.length == 1 && (maxBlocks == null || out.length < maxBlocks)) {
    final only = merged.first;
    // Keep as Others when < 4% and there are already larger blocks
    out.add(
      GroupedTreemapItem<T>(
        payload: only,
        mergedPayloads: merged,
        label: othersLabel,
        value: valueOf(only),
        isOthers: true,
      ),
    );
  } else if (merged.isNotEmpty) {
    final mergedSum = merged.fold<double>(0.0, (s, e) => s + valueOf(e));
    out.add(
      GroupedTreemapItem<T>(
        mergedPayloads: merged,
        label: othersLabel,
        value: mergedSum,
        isOthers: true,
      ),
    );
  }

  return out;
}
