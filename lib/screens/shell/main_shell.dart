import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../audit/audit_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../inventory/inventory_screen.dart';
import '../master/master_hub_screen.dart';
import '../mixing/mixing_log_screen.dart';
import '../reports/reports_screen.dart';
import '../settings/settings_screen.dart';
import '../users/users_screen.dart';

class _Destination {
  const _Destination(this.label, this.icon, this.selectedIcon);
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

const _destinations = <_Destination>[
  _Destination('لوحة التحكم', Icons.dashboard_outlined, Icons.dashboard),
  _Destination('سجل الخلط', Icons.science_outlined, Icons.science),
  _Destination('البيانات الأساسية', Icons.dataset_outlined, Icons.dataset),
  _Destination('المخزون', Icons.inventory_2_outlined, Icons.inventory_2),
  _Destination('التقارير', Icons.query_stats_outlined, Icons.query_stats),
  _Destination('المستخدمون', Icons.people_outline, Icons.people),
  _Destination('سجل التدقيق', Icons.fact_check_outlined, Icons.fact_check),
  _Destination('الإعدادات', Icons.settings_outlined, Icons.settings),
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
        return MasterHubScreen(store: store);
      case 3:
        return InventoryScreen(store: store);
      case 4:
        return ReportsScreen(store: store);
      case 5:
        return UsersScreen(store: store);
      case 6:
        return AuditScreen(store: store);
      default:
        return SettingsScreen(store: store);
    }
  }

  void _go(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final wide = width >= 900;
    final bottomDestinations = const [0, 1, 3, 4];

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.currentUser == null) {
          // يُعاد البناء من الجذر بعد الدخول/الخروج.
          return const SizedBox.shrink();
        }
        return Scaffold(
          drawer: wide
              ? null
              : Drawer(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      DrawerHeader(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(store.factoryName,
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 6),
                            Text(
                              '${store.currentUser!.name} • ${store.currentUser!.role}',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      for (var i = 0; i < _destinations.length; i++)
                        ListTile(
                          leading: Icon(_index == i
                              ? _destinations[i].selectedIcon
                              : _destinations[i].icon),
                          title: Text(_destinations[i].label),
                          selected: _index == i,
                          onTap: () {
                            _go(i);
                            Navigator.pop(context);
                          },
                        ),
                      const Divider(),
                      ListTile(
                        leading: const Icon(Icons.logout),
                        title: const Text('تسجيل الخروج'),
                        onTap: () => store.logout(),
                      ),
                    ],
                  ),
                ),
          body: Row(children: [
            if (wide)
              NavigationRail(
                extended: width >= 1200,
                selectedIndex: _index,
                onDestinationSelected: _go,
                leading: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
                  child: Column(children: [
                    const Icon(Icons.science_outlined, size: 32),
                    if (width >= 1200) ...[
                      const SizedBox(height: 8),
                      Text(store.factoryName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.bold)),
                    ],
                  ]),
                ),
                trailing: Expanded(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(store.currentUser!.name,
                            style: const TextStyle(fontSize: 12)),
                        Text(store.currentUser!.role,
                            style: const TextStyle(
                                fontSize: 11, color: Colors.black54)),
                        IconButton(
                          icon: const Icon(Icons.logout),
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
              duration: const Duration(milliseconds: 180),
              child: KeyedSubtree(
                key: ValueKey<int>(_index),
                child: _pageFor(_index),
              ),
            )),
          ]),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: bottomDestinations.contains(_index)
                      ? bottomDestinations.indexOf(_index)
                      : 0,
                  onDestinationSelected: (i) => _go(bottomDestinations[i]),
                  destinations: [
                    for (final i in bottomDestinations)
                      NavigationDestination(
                        icon: Icon(_destinations[i].icon),
                        selectedIcon: Icon(_destinations[i].selectedIcon),
                        label: _destinations[i].label,
                      ),
                  ],
                ),
        );
      },
    );
  }
}
