import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ConfigTab extends StatefulWidget {
  const ConfigTab({super.key});

  @override
  State<ConfigTab> createState() => _ConfigTabState();
}

class _ConfigTabState extends State<ConfigTab> {
  final TextEditingController _machineController = TextEditingController();
  String _lastUpdated = "Nie";
  String _serial = "Wird automatisch abgerufen...";
  List<String> _drivers = [];
  List<String> _jobs = [];

  @override
  void initState() {
    super.initState();
    _loadConfig();
  }

  Future<void> _loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _machineController.text = prefs.getString('machine') ?? '';
      _lastUpdated = prefs.getString('lastUpdated') ?? 'Nie';
      _serial = prefs.getString('serial') ?? 'Wird automatisch abgerufen...';
      _drivers = prefs.getStringList('drivers') ?? [];
      _jobs = prefs.getStringList('jobs') ?? [];
    });
  }

  Future<void> _saveConfig() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('machine', _machineController.text);
    await prefs.setString('lastUpdated', DateTime.now().toString());
    await prefs.setString('serial', _serial);
    await prefs.setStringList('drivers', _drivers);
    await prefs.setStringList('jobs', _jobs);
    setState(() {
      _lastUpdated = DateTime.now().toString();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Konfiguration gespeichert!')),
    );
  }

  void _addToList(List<String> list, void Function(List<String>) update, String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eintrag hinzufügen'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Name:')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('OK')),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      final newList = List<String>.from(list)..add(result.trim());
      update(newList);
    }
  }

  void _renameInList(List<String> list, void Function(List<String>) update, int index, String title) async {
    final controller = TextEditingController(text: list[index]);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Eintrag umbenennen'),
        content: TextField(controller: controller, decoration: const InputDecoration(labelText: 'Name:')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
          TextButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('OK')),
        ],
      ),
    );
    if (result != null && result.trim().isNotEmpty) {
      final newList = List<String>.from(list);
      newList[index] = result.trim();
      update(newList);
    }
  }

  void _deleteFromList(List<String> list, void Function(List<String>) update, int index) {
    final newList = List<String>.from(list)..removeAt(index);
    update(newList);
  }

  void _moveUp(List<String> list, void Function(List<String>) update, int index) {
    if (index > 0) {
      final newList = List<String>.from(list);
      final item = newList.removeAt(index);
      newList.insert(index - 1, item);
      update(newList);
    }
  }

  void _moveDown(List<String> list, void Function(List<String>) update, int index) {
    if (index < list.length - 1) {
      final newList = List<String>.from(list);
      final item = newList.removeAt(index);
      newList.insert(index + 1, item);
      update(newList);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Allgemeine Informationen', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _machineController,
                      decoration: const InputDecoration(labelText: 'Maschine'),
                    ),
                    const SizedBox(height: 8),
                    Text('Zuletzt aktualisiert: $_lastUpdated'),
                    const SizedBox(height: 8),
                    Text('Seriennummer: $_serial'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildListManager('Fahrer', _drivers, (list) => setState(() => _drivers = list)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildListManager('Aufträge', _jobs, (list) => setState(() => _jobs = list)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ElevatedButton(
                  onPressed: _loadConfig,
                  child: const Text('Vom Gerät neu laden'),
                ),
                const SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _saveConfig,
                  child: const Text('Auf Gerät speichern'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildListManager(String title, List<String> items, void Function(List<String>) update) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SizedBox(
              height: 180,
              child: ListView.builder(
                itemCount: items.length,
                itemBuilder: (context, index) {
                  return ListTile(
                    title: Text(items[index]),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          tooltip: 'Umbenennen',
                          onPressed: () => _renameInList(items, update, index, title),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          tooltip: 'Löschen',
                          onPressed: () => _deleteFromList(items, update, index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_upward),
                          tooltip: 'Nach oben',
                          onPressed: () => _moveUp(items, update, index),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_downward),
                          tooltip: 'Nach unten',
                          onPressed: () => _moveDown(items, update, index),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => _addToList(items, update, title),
              child: const Text('Hinzufügen'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _machineController.dispose();
    super.dispose();
  }
}