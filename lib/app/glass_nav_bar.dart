import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../shared/widgets/motion.dart';

class GlassNavItem {
  const GlassNavItem(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Bottom navigation for a glass bar: tap a tab, or slide a finger along the
/// bar and a glass "lens" follows it; the tab under the finger opens when it
/// lifts. Each tab is still a separate, labelled button for screen readers.
class SlidingGlassNavBar extends StatefulWidget {
  const SlidingGlassNavBar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    this.height = 72,
  });
  final List<GlassNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double height;

  @override
  State<SlidingGlassNavBar> createState() => _SlidingGlassNavBarState();
}

class _SlidingGlassNavBarState extends State<SlidingGlassNavBar> {
  double? _dragX;
  int? _hover;

  /// The tab under [x]. In right-to-left languages the first tab is on the
  /// right, so the slots count from the right edge.
  int _slotAt(double x, double width) {
    final slot = (x / (width / widget.items.length)).floor().clamp(
      0,
      widget.items.length - 1,
    );
    return Directionality.of(context) == TextDirection.rtl
        ? widget.items.length - 1 - slot
        : slot;
  }

  void _drag(double x, double width) {
    final slot = _slotAt(x, width);
    if (slot != _hover) HapticFeedback.selectionClick();
    setState(() {
      _dragX = x.clamp(0, width);
      _hover = slot;
    });
  }

  void _release() {
    final slot = _hover;
    setState(() {
      _dragX = null;
      _hover = null;
    });
    if (slot != null) widget.onSelected(slot);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final slot = width / widget.items.length;
      final active = _hover ?? widget.selectedIndex;
      final dragging = _dragX != null;
      const inset = 6.0;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final selectedLeft = rtl
          ? (widget.items.length - 1 - widget.selectedIndex) * slot
          : widget.selectedIndex * slot;
      final left = dragging
          ? (_dragX! - slot / 2).clamp(0.0, width - slot) + inset
          : selectedLeft + inset;
      final selectedColor = context.isDark
          ? context.accent
          : const Color(0xFF4A36C9);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) => widget.onSelected(_slotAt(d.localPosition.dx, width)),
        onHorizontalDragStart: (d) => _drag(d.localPosition.dx, width),
        onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx, width),
        onHorizontalDragEnd: (_) => _release(),
        onHorizontalDragCancel: _release,
        child: SizedBox(
          height: widget.height,
          child: Stack(
            children: [
              // The glass lens marking the selected (or touched) tab.
              AnimatedPositioned(
                duration: dragging
                    ? Duration.zero
                    : Motion.duration(context, Motion.standard),
                curve: Curves.easeOutCubic,
                left: left,
                top: inset,
                bottom: inset,
                width: slot - inset * 2,
                child: AnimatedScale(
                  scale: dragging ? 1.08 : 1,
                  duration: Motion.duration(context, Motion.quick),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      color: context.isDark
                          ? Colors.white.withValues(alpha: .10)
                          : Colors.white.withValues(alpha: .55),
                      border: Border.all(
                        color: context.isDark
                            ? Colors.white.withValues(alpha: .18)
                            : Colors.white.withValues(alpha: .9),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: context.isDark ? .25 : .06,
                          ),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (index, item) in widget.items.indexed)
                    Expanded(
                      child: _Tab(
                        item: item,
                        selected: index == active,
                        color: index == active
                            ? selectedColor
                            : context.colors.onSurface,
                        onTap: () => widget.onSelected(index),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.item,
    required this.selected,
    required this.color,
    required this.onTap,
  });
  final GlassNavItem item;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: item.label,
    onTap: onTap,
    excludeSemantics: true,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedScale(
          scale: selected ? 1.12 : 1,
          duration: Motion.duration(context, Motion.quick),
          child: Icon(
            selected ? item.activeIcon : item.icon,
            size: 22,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              item.label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
