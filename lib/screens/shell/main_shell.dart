import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../dashboard/dashboard_screen.dart';
import '../inventory/inventory_screen.dart';
import '../mixing/mixing_log_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = <_Destination>[
  _Destination('الرئيسية', Icons.dashboard_outlined, Icons.dashboard_rounded),
  _Destination('الخلط', Icons.science_outlined, Icons.science_rounded),
  _Destination('المخزون', Icons.inventory_2_outlined, Icons.inventory_2_rounded),
  _Destination('التقارير', Icons.query_stats_outlined, Icons.query_stats_rounded),
  _Destination('الإعدادات', Icons.tune_outlined, Icons.tune_rounded),
];

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.store});
  final AppStore store;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  AppStore get store => widget.store;

  Widget _pageFor(int i) {
    switch (i) {
      case 0:
        return DashboardScreen(store: store);
      case 1:
        return MixingLogScreen(store: store);
      case 2:
        return InventoryScreen(store: store);
      case 3:
        return ReportsScreen(store: store);
      default:
        return SettingsScreen(store: store);
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final wide = width >= 900;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.currentUser == null) return const SizedBox.shrink();
        return Scaffold(
          body: Row(children: [
            if (wide)
              NavigationRail(
                extended: width >= 1250,
                selectedIndex: _index,
                onDestinationSelected: (i) => setState(() => _index = i),
                leading: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 18, 10, 10),
                  child: Column(children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(
                        gradient: _gold,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.science_rounded,
                          color: Colors.white, size: 26),
                    ),
                    if (width >= 1250) ...[
                      const SizedBox(height: 10),
                      Text(store.factoryName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w800)),
                    ],
                  ]),
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        CircleAvatar(
                          child: Text(store.currentUser!.name.isEmpty
                              ? '؟'
                              : store.currentUser!.name[0]),
                        ),
                        const SizedBox(height: 6),
                        Text(store.currentUser!.name,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                        Text(store.currentUser!.role,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black54)),
                        IconButton(
                          icon: const Icon(Icons.logout_rounded),
                          tooltip: 'تسجيل الخروج',
                          onPressed: () => store.logout(),
                        ),
                      ]),
                    ),
                  ),
                ),
                destinations: [
                  for (final d in _destinations)
                    NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon),
                      label: Text(d.label),
                    ),
                ],
              ),
            Expanded(child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                          begin: const Offset(0, 0.03), end: Offset.zero)
                      .animate(anim),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey<int>(_index),
                child: _pageFor(_index),
              ),
            )),
          ]),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: [
                    for (final d in _destinations)
                      NavigationDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selectedIcon),
                        label: d.label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}

const _gold = LinearGradient(
  begin: Alignment.topRight,
  end: Alignment.bottomLeft,
  colors: [Color(0xFFE8C877), Color(0xFFC99A3C)],
);
