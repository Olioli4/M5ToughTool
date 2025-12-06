import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


class TimeTab extends StatefulWidget {
  const TimeTab({super.key});

  @override
  State<TimeTab> createState() => _TimeTabState();
}

class _TimeTabState extends State<TimeTab> {
  String _currentTime = '';

  @override
  void initState() {
    super.initState();
    _updateTime();
  }

  void _updateTime() {
    setState(() {
      _currentTime = DateTime.now().toString();
    });
  }

  void _copyTime() {
    Clipboard.setData(ClipboardData(text: _currentTime));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Time copied to clipboard!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Time Tab', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Text('Current Time: $_currentTime', style: const TextStyle(fontSize: 16)),
          const SizedBox(height: 16),
          Row(
            children: [
              ElevatedButton(
                onPressed: _updateTime,
                child: const Text('Refresh'),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _copyTime,
                child: const Text('Copy'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}