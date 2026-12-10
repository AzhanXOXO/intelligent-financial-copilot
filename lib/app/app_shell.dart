import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/transactions/transactions_screen.dart';
import '../features/budget/budget_screen.dart';
import '../features/profile/profile_screen.dart';
import '../l10n/l10n.dart';
import '../shared/widgets/finance_widgets.dart';
import '../shared/widgets/glass.dart';
import '../shared/widgets/motion.dart';
import '../state/finance_store.dart';
import 'glass_nav_bar.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store, required this.themeMode});
  final FinanceStore store;
  final ValueNotifier<ThemeMode> themeMode;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final _pages = PageController();
  int _index = 0;
  void _select(int index) {
    if (index == _index) return;
    FocusScope.of(context).unfocus();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.store,
    builder: (context, _) => Scaffold(
      // Let page content scroll underneath the glass navigation bar.
      extendBody: true,
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 22,
        title: Row(
          children: [
            const BrandMark(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'copilot',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.type.titleLarge?.copyWith(
                  fontSize: 23,
                  letterSpacing: context.spacing(-.8),
                ),
              ),
            ),
            // "LIVE" alone did not say what it meant: explain it on long
            // press and to screen readers.
            Tooltip(
              message: context.tr('Your data is synced with your server'),
              triggerMode: TooltipTriggerMode.tap,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: context.accent.withValues(alpha: .075),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  context.tr('LIVE'),
                  style: TextStyle(
                    color: context.accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: context.spacing(1.2),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: context.tr('Refresh finances'),
              onPressed: widget.store.loading || widget.store.saving
                  ? null
                  : widget.store.refresh,
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
            IconButton(
              tooltip: context.isDark
                  ? context.tr('Switch to light mode')
                  : context.tr('Switch to dark mode'),
              onPressed: () => widget.themeMode.value = context.isDark
                  ? ThemeMode.light
                  : ThemeMode.dark,
              icon: Icon(
                context.isDark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
                size: 20,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: Column(
          children: [
            if (widget.store.loading || widget.store.saving)
              const LinearProgressIndicator(minHeight: 2),
            if (widget.store.error != null)
              MaterialBanner(
                content: Text(widget.store.error!),
                actions: [
                  TextButton(
                    onPressed: widget.store.refresh,
                    child: Text(context.tr('Retry')),
                  ),
                ],
              ),
            Expanded(
              child: PageView.builder(
                key: const ValueKey('main-sections'),
                controller: _pages,
                itemCount: 4,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (context, index) => _RetainedPage(
                  child: TickerMode(
                    enabled: index == _index,
                    child: switch (index) {
                      0 => DashboardScreen(
                        store: widget.store,
                        onViewTransactions: () => _select(1),
                      ),
                      1 => TransactionsScreen(store: widget.store),
                      2 => BudgetScreen(store: widget.store),
                      _ => ProfileScreen(
                        store: widget.store,
                        themeMode: widget.themeMode,
                      ),
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: _index < 2
          ? PressDepth(
              child: Glass(
                borderRadius: BorderRadius.circular(22),
                // Clear frosted glass with a coloured label, like the bar.
                // Deep violet (light) / pale lavender (dark) text keeps about
                // 6:1 contrast even over the purple balance card.
                opacity: .55,
                blur: 24,
                borderColor: context.accent.withValues(alpha: .45),
                child: FloatingActionButton.extended(
                  tooltip: context.tr('Add transaction'),
                  onPressed:
                      widget.store.loading ||
                          widget.store.expenseCategories.isEmpty
                      ? null
                      : () => Navigator.pushNamed(context, '/add-transaction'),
                  backgroundColor: Colors.transparent,
                  foregroundColor: context.isDark
                      ? const Color(0xFFD9D0FF)
                      : const Color(0xFF3D2BB8),
                  elevation: 0,
                  focusElevation: 0,
                  hoverElevation: 0,
                  highlightElevation: 0,
                  disabledElevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 23),
                  label: Text(
                    context.tr('Add'),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            )
          : null,
      // Fade the strip below the floating bar to the page colour, so content
      // only shows through the glass itself and not cut off under it.
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, .6, .9],
            colors: [
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0),
              Theme.of(context).scaffoldBackgroundColor.withValues(alpha: 0),
              Theme.of(context).scaffoldBackgroundColor,
            ],
          ),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 4, 16, 12),
          child: Glass(
            borderRadius: BorderRadius.circular(28),
            // Clearer glass: more of the page shows through, with a stronger
            // blur so labels (dark on light, light on dark) stay readable.
            opacity: .5,
            blur: 28,
            child: SlidingGlassNavBar(
              selectedIndex: _index,
              onSelected: _select,
              items: [
                GlassNavItem(
                  context.tr('Dashboard'),
                  Icons.space_dashboard_outlined,
                  Icons.space_dashboard_rounded,
                ),
                GlassNavItem(
                  context.tr('Transactions'),
                  Icons.swap_horiz_rounded,
                  Icons.swap_horiz_rounded,
                ),
                GlassNavItem(
                  context.tr('Budget'),
                  Icons.donut_large_outlined,
                  Icons.donut_large_rounded,
                ),
                GlassNavItem(
                  context.tr('Profile'),
                  Icons.person_outline_rounded,
                  Icons.person_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _RetainedPage extends StatefulWidget {
  const _RetainedPage({required this.child});
  final Widget child;
  @override
  State<_RetainedPage> createState() => _RetainedPageState();
}

class _RetainedPageState extends State<_RetainedPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}
