import 'package:flutter/material.dart';

import 'package:shared_ui/widgets/common.dart';

import 'dashboard_screen.dart';
import 'limits_screen.dart';
import 'parent_settings_screen.dart';

/// Parent app frame: app bar + bottom navigation (Home, Limits, Settings).
class ParentShell extends StatefulWidget {
  const ParentShell({super.key});

  @override
  State<ParentShell> createState() => _ParentShellState();
}

class _ParentShellState extends State<ParentShell> {
  int _index = 0;

  static const _titles = ['Parent dashboard', 'Limits & bedtime', 'Settings'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_index]),
        automaticallyImplyLeading: false,
        actions: const [SwitchAppButton()],
      ),
      body: IndexedStack(
        index: _index,
        children: [
          DashboardScreen(onOpenLimits: () => setState(() => _index = 1)),
          const LimitsScreen(),
          const ParentSettingsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            selectedIcon: Icon(Icons.timer),
            label: 'Limits',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
