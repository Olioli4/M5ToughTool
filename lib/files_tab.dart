import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';



class FilesTab extends StatefulWidget {
  const FilesTab({super.key});

  @override
  State<FilesTab> createState() => _FilesTabState();
}

class _FilesTabState extends State<FilesTab> {
  List<FileSystemEntry> files = [];

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final prefs = await SharedPreferences.getInstance();
    final fileList = prefs.getStringList('files_list') ?? [];
    setState(() {
      files = fileList.map((f) => FileSystemEntry(parentPath: '', name: f, type: FileSystemEntryType.file, size: 0)).toList();
    });
  }

  Future<void> _saveFiles() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('files_list', files.map((f) => f.name).toList());
  }

  Future<void> _pickFile() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles();
      if (result != null) {
        setState(() {
          files.add(FileSystemEntry(
            parentPath: '',
            name: result.files.single.name,
            type: FileSystemEntryType.file,
            size: result.files.single.size,
          ));
        });
        await _saveFiles();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('File added: ${result.files.single.name}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No file selected.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error picking file: $e')),
      );
    }
  }

  Future<void> _deleteFile(int index) async {
    setState(() {
      String removed = files.removeAt(index).name;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File removed: $removed')),
      );
    });
    await _saveFiles();
  }

  Future<void> _openFile(FileSystemEntry file) async {
    // For demonstration, just show a snackbar. Real implementation would open the file.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Open file: ${file.name}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Speicher', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _pickFile,
            child: const Text('Datei auswählen'),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView.builder(
              itemCount: files.length,
              itemBuilder: (context, index) {
                final file = files[index];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.insert_drive_file),
                    title: Text(file.name),
                    subtitle: Text('Größe: ${file.size} Bytes'),
                    onTap: () => _openFile(file),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.open_in_new),
                          tooltip: 'Datei öffnen',
                          onPressed: () => _openFile(file),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete),
                          tooltip: 'Datei löschen',
                          onPressed: () => _deleteFile(index),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          // Advanced file operation hooks placeholder
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Erweiterte Dateioperationen (Platzhalter)', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Hier können weitere Dateioperationen ergänzt werden.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}