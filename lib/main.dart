
import 'package:flutter/material.dart';
import 'config_tab.dart';
import 'data_tab.dart';
import 'files_tab.dart';
import 'rtab.dart';
import 'serial_terminal_tab.dart';
import 'time_tab.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends State<MainApp> {
  int _selectedIndex = 0;
  final List<Widget> _tabs = const [
    ConfigTab(),
    DataTab(),
    FilesTab(),
    RTab(),
    SerialTerminalTab(),
    TimeTab(),
  ];

  final List<String> _tabLabels = const [
    'Config',
    'Data',
    'Files',
    'RTab',
    'Serial Terminal',
    'Time',
  ];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('M5ToughTool'),
        ),
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (int index) {
                setState(() {
                  _selectedIndex = index;
                });
              },
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final label in _tabLabels)
                  NavigationRailDestination(
                    icon: const Icon(Icons.circle),
                    selectedIcon: const Icon(Icons.check_circle),
                    label: Text(label),
                  ),
              ],
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(
              child: _tabs[_selectedIndex],
            ),
          ],
        ),
      ),
    );
  }
}
