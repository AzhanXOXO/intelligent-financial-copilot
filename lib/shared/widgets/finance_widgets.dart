import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_theme.dart';
import '../../models/finance_transaction.dart';
import '../../l10n/l10n.dart';
import 'motion.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 56});
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('Copilot orbit compass logo'),
    image: true,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .32),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFA17AFF), Color(0xFF7360EF), Color(0xFF526CEB)],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(alpha: .2),
            blurRadius: size * .35,
            offset: Offset(0, size * .1),
          ),
        ],
      ),
      child: CustomPaint(painter: _CopilotMarkPainter()),
    ),
  );
}

/// A compass needle inside an open orbit: direction and a clearer money view.
/// Vector geometry keeps the original identity sharp at every display size.
class _CopilotMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * .29;
    final orbit = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * .065;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -.23,
      math.pi * 1.59,
      false,
      orbit,
    );
    canvas.drawCircle(
      center + Offset(radius * .47, -radius * .88),
      size.width * .047,
      Paint()..color = const Color(0xFFFFD591),
    );
    final needle = Path()
      ..moveTo(size.width * .665, size.height * .335)
      ..lineTo(size.width * .575, size.height * .56)
      ..lineTo(size.width * .345, size.height * .665)
      ..lineTo(size.width * .45, size.height * .425)
      ..close();
    canvas.drawPath(needle, Paint()..color = Colors.white);
    canvas.drawCircle(
      center,
      size.width * .043,
      Paint()..color = const Color(0xFF7F69F2),
    );
  }

  @override
  bool shouldRepaint(covariant _CopilotMarkPainter oldDelegate) => false;
}

class SurfaceCard extends StatelessWidget {
  const SurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final card = Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Design.radius),
        boxShadow: Design.shadow(context.isDark),
      ),
      child: Material(
        color: context.colors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Design.radius),
          side: BorderSide(
            color: context.colors.outlineVariant.withValues(
              alpha: context.isDark ? .65 : .45,
            ),
          ),
        ),
        child: Ink(
          child: onTap == null
              ? Padding(padding: padding, child: child)
              : InkWell(
                  onTap: onTap,
                  child: Padding(padding: padding, child: child),
                ),
        ),
      ),
    );
    return onTap == null ? card : PressDepth(child: card);
  }
}

/// A translucent highlight over a restrained gradient; no full-screen blur pass.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => PressDepth(
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: AppColors.violet.withValues(
              alpha: context.isDark ? .16 : .12,
            ),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF9B69F2),
                      Color(0xFF7759ED),
                      Color(0xFF5368E3),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .16),
                  ),
                ),
              ),
            ),
            Positioned(
              right: -64,
              top: -92,
              child: _Orbit(size: 270, opacity: .08),
            ),
            Positioned(
              right: -24,
              top: -53,
              child: _Orbit(size: 190, opacity: .07),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: child,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Orbit extends StatelessWidget {
  const _Orbit({required this.size, required this.opacity});
  final double size;
  final double opacity;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: opacity),
          width: 24,
        ),
      ),
    ),
  );
}

class PremiumButton extends StatelessWidget {
  const PremiumButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon = Icons.arrow_forward_rounded,
  });
  final VoidCallback onPressed;
  final String label;
  final IconData icon;
  @override
  Widget build(BuildContext context) => PressDepth(
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: context.accent.withValues(alpha: .14),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(child: Text(label)),
            const SizedBox(width: 12),
            Icon(icon, size: 19),
          ],
        ),
      ),
    ),
  );
}

class PageContent extends StatelessWidget {
  const PageContent({super.key, required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    // The bottom inset includes the glass navigation bar when the page is
    // drawn behind it, so the last item can always scroll clear of the bar.
    padding: EdgeInsets.fromLTRB(
      Design.pagePadding,
      12,
      Design.pagePadding,
      110 + MediaQuery.paddingOf(context).bottom,
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}

class Eyebrow extends StatelessWidget {
  const Eyebrow(this.text, {super.key, this.color});
  final String text;
  final Color? color;
  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: TextStyle(
      fontSize: 12,
      letterSpacing: context.spacing(1.5),
      fontWeight: FontWeight.w700,
      color: color ?? context.muted,
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 14),
    child: Row(
      children: [
        Expanded(child: Text(title, style: context.type.titleLarge)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Text(action!, style: const TextStyle(fontSize: 12)),
          ),
      ],
    ),
  );
}

Color categoryColor(String category) => switch (category) {
  'Housing' || 'Bills' => const Color(0xFF8B66F0),
  'Food & dining' || 'Food' => AppColors.gold,
  'Shopping' => const Color(0xFFE36ABA),
  'Transport' => AppColors.blue,
  'Entertainment' => AppColors.coral,
  'Health' => const Color(0xFF30BDA3),
  'Salary' => const Color(0xFF30BDA3),
  'Freelance' => const Color(0xFF559FEF),
  'Investment' || 'Business' || 'Education' => const Color(0xFF9C78E9),
  'Travel' => AppColors.blue,
  'Gift' => AppColors.coral,
  _ => const Color(0xFF9295AE),
};
IconData categoryIcon(String category) => switch (category) {
  'Housing' || 'Bills' => Icons.home_outlined,
  'Food & dining' || 'Food' => Icons.restaurant_rounded,
  'Education' => Icons.school_outlined,
  'Travel' => Icons.flight_outlined,
  'Gift' => Icons.redeem_outlined,
  'Shopping' => Icons.shopping_bag_outlined,
  'Transport' => Icons.directions_car_outlined,
  'Entertainment' => Icons.headphones_rounded,
  'Health' => Icons.favorite_border,
  'Salary' ||
  'Freelance' ||
  'Investment' ||
  'Business' ||
  'Other Income' ||
  'Other income' => Icons.south_west_rounded,
  _ => Icons.category_outlined,
};

class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 44});
  final String category;
  final double size;
  @override
  Widget build(BuildContext context) {
    final color = categoryColor(category);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withValues(alpha: context.isDark ? .12 : .16),
        border: Border.all(color: color.withValues(alpha: .06)),
      ),
      child: Icon(
        categoryIcon(category),
        color: context.isDark ? color : Color.lerp(color, Colors.black, .13),
        size: 21,
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  const TransactionTile({super.key, required this.transaction});
  final FinanceTransaction transaction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      children: [
        CategoryBadge(category: transaction.category),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: context.type.titleMedium?.copyWith(fontSize: 13),
              ),
              const SizedBox(height: 3),
              Text(
                context.tr(transaction.category),
                style: context.type.bodySmall,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          flex: 2,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                context.ltr(
                  '${transaction.isIncome ? '+' : '−'}${money(transaction.amountCents, currency: context.currency)}',
                ),
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: transaction.isIncome
                      ? (context.isDark
                            ? AppColors.mint
                            : const Color(0xFF1A7F69))
                      : context.colors.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.shortDate(transaction.date),
                textAlign: TextAlign.end,
                style: context.type.bodySmall?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class FinanceSkeleton extends StatelessWidget {
  const FinanceSkeleton({super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: context.tr('Loading your overview'),
    child: Shimmer.fromColors(
      baseColor: context.colors.surface,
      highlightColor: context.colors.outlineVariant,
      enabled: !MediaQuery.disableAnimationsOf(context),
      child: PageContent(
        children: [
          for (final height in [56.0, 220.0, 108.0, 180.0])
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Shows a short message, translated when it is one the app knows (this
/// includes the API's own error messages).
void showAppMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(context.tr(message))));
}
