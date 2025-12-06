import 'package:flutter/material.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'models.dart';
import 'dart:typed_data';


class SerialTerminalTab extends StatefulWidget {
  const SerialTerminalTab({super.key});

  @override
  State<SerialTerminalTab> createState() => _SerialTerminalTabState();
}

class _SerialTerminalTabState extends State<SerialTerminalTab> {
  List<String> _ports = [];
  String? _selectedPort;
  final TextEditingController _sendController = TextEditingController();
  EspConnectionManager _espManager = EspConnectionManager();

  @override
  void initState() {
    super.initState();
    _listPorts();
  }

  void _listPorts() {
    setState(() {
      _ports = SerialPort.availablePorts;
    });
  }

  void _connect() {
    if (_selectedPort == null) return;
    bool ok = _espManager.connect(
      _selectedPort!,
      (line) => setState(() {}),
      (err) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err))),
    );
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Connected to $_selectedPort')),
      );
    }
  }

  void _disconnect({bool fromDispose = false}) {
    _espManager.disconnect((msg) {
      if (!fromDispose && mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    });
  }

  void _send() {
    final data = _sendController.text;
    _espManager.send(data);
    setState(() {
      _sendController.clear();
    });
  }

  @override
  void dispose() {
    _disconnect(fromDispose: true);
    _sendController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Serial Terminal', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  value: _selectedPort,
                  hint: const Text('Select Port'),
                  items: _ports.map((port) => DropdownMenuItem(
                    value: port,
                    child: Text(port),
                  )).toList(),
                  onChanged: (val) {
                    setState(() {
                      _selectedPort = val;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _espManager.connected ? _disconnect : _connect,
                child: Text(_espManager.connected ? 'Disconnect' : 'Connect'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: Container(
              color: Colors.black,
              child: ListView(
                children: _espManager.output.map((line) => Text(line, style: const TextStyle(color: Colors.greenAccent))).toList(),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sendController,
                  decoration: const InputDecoration(
                    labelText: 'Send to serial',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _send,
                child: const Text('Send'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}