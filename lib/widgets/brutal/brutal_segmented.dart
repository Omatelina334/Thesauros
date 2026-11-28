import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme.dart';

/// 2–3 option segmented pill with a sliding high-contrast active thumb.
class BrutalSegmented<T> extends StatelessWidget {
  final List<(T value, String label)> options;
  final T value;
  final ValueChanged<T> onChanged;
  final double height;

  const BrutalSegmented({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.height = 48,
  }) : assert(options.length >= 2 && options.length <= 3);

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final selectedIndex =
        options.indexWhere((o) => o.$1 == value).clamp(0, options.length - 1);
    final count = options.length;
    final alignX = count == 1 ? 0.0 : -1.0 + (2.0 * selectedIndex / (count - 1));
    final thumbFill = c.isDark ? AppColors.cream : AppColors.ink;
    final thumbFg = c.isDark ? AppColors.ink : AppColors.cream;
    final duration = context.motion(const Duration(milliseconds: 200));

    return Container(
      height: height,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.paper,
        borderRadius: BorderRadius.circular(AppShape.radiusPill),
        border: Border.all(color: c.border, width: AppShape.border),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: duration,
            curve: AppMotion.easeOut,
            alignment: Alignment(alignX, 0),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(
                  color: thumbFill,
                  borderRadius: BorderRadius.circular(AppShape.radiusPill),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < count; i++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == selectedIndex,
                    label: options[i].$2,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i == selectedIndex) return;
                        HapticFeedback.selectionClick();
                        onChanged(options[i].$1);
                      },
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: duration,
                          style: AppType.caption(
                            color: i == selectedIndex ? thumbFg : c.textSoft,
                          ).copyWith(fontWeight: FontWeight.w700),
                          child: Text(
                            options[i].$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
