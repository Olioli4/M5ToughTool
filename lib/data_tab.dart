import 'package:flutter/material.dart';
import 'package:excel/excel.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import 'models.dart';



class DataTab extends StatefulWidget {
  const DataTab({super.key});

  @override
  State<DataTab> createState() => _DataTabState();
}

class _DataTabState extends State<DataTab> {
  List<List<String>> _rows = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('data_rows');
    if (data != null) {
      setState(() {
        _rows = List<List<String>>.from(
          json.decode(data).map((row) => List<String>.from(row)),
        );
      });
    } else {
      setState(() {
        _rows = [
          ['Row 1, Col 1', 'Row 1, Col 2', 'Row 1, Col 3'],
          ['Row 2, Col 1', 'Row 2, Col 2', 'Row 2, Col 3'],
        ];
      });
    }
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('data_rows', json.encode(_rows));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Data saved!')),
    );
  }

  void _addRow() {
    setState(() {
      _rows.add(['', '', '']);
    });
  }

  void _editCell(int row, int col, String value) {
    setState(() {
      _rows[row][col] = value;
    });
  }

  void _exportToExcel(BuildContext context) async {
    try {
      // Use ExportConfig for filename and folder
      ExportConfig config = ExportConfig(exportMode: 'single', exportFolder: '', filename: 'exported_data.xlsx');
      var excel = Excel.createExcel();
      Sheet sheetObject = excel['Sheet1'];
      sheetObject.appendRow([TextCellValue('Column 1'), TextCellValue('Column 2'), TextCellValue('Column 3')]);
      for (var row in _rows) {
        sheetObject.appendRow(row.map((cell) => TextCellValue(cell)).toList());
      }
      var fileBytes = excel.save();
      if (fileBytes != null) {
        final file = File('${config.exportFolder.isNotEmpty ? config.exportFolder + '/' : ''}${config.filename}');
        await file.writeAsBytes(fileBytes);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Data exported to ${config.filename}')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to export data.')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error exporting data: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Importieren', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Spalte 1')),
                  DataColumn(label: Text('Spalte 2')),
                  DataColumn(label: Text('Spalte 3')),
                ],
                rows: List<DataRow>.generate(
                  _rows.length,
                  (rowIdx) => DataRow(
                    cells: List<DataCell>.generate(
                      3,
                      (colIdx) => DataCell(
                        TextFormField(
                          initialValue: _rows[rowIdx][colIdx],
                          onChanged: (val) => _editCell(rowIdx, colIdx, val),
                          decoration: InputDecoration(
                            labelText: 'Wert',
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ElevatedButton(
                onPressed: _addRow,
                child: const Text('Zeile hinzufügen'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _saveData,
                child: const Text('Daten speichern'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () => _exportToExcel(context),
                child: const Text('Als Excel exportieren'),
              ),
            ],
          ),
          // Advanced config/validation hooks placeholder
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Erweiterte Konfiguration & Validierung (Platzhalter)', style: TextStyle(fontWeight: FontWeight.bold)),
                  SizedBox(height: 4),
                  Text('Hier können weitere Einstellungen und Validierungen ergänzt werden.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}