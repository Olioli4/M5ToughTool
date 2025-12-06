import 'dart:convert';
import 'dart:async';
// Dart models for business logic
import 'package:flutter_libserialport/flutter_libserialport.dart';
import 'dart:typed_data';

class FileSystemEntry {
  final String parentPath;
  final String name;
  final FileSystemEntryType type;
  final int size;

  FileSystemEntry({
    required this.parentPath,
    required this.name,
    required this.type,
    required this.size,
  });
}

enum FileSystemEntryType {
  file,
  directory,
}

class EspConfig {
  final String boardSerial;
  final String machine;
  final String lastUpdated;
  final List<String> drivers;
  final List<String> jobs;

  EspConfig({
    required this.boardSerial,
    required this.machine,
    required this.lastUpdated,
    required this.drivers,
    required this.jobs,
  });
}

class EspTimeInfo {
  final String espTime;
  final String rtcTime;
  final String localTime;
  final bool m5Available;

  EspTimeInfo({
    required this.espTime,
    required this.rtcTime,
    required this.localTime,
    required this.m5Available,
  });
}

// ESP connection state management, heartbeat, pong timeout
enum EspConnectionState {
  disconnected,
  connecting,
  connected,
}

class EspConnectionManager {
  EspConnectionState state = EspConnectionState.disconnected;
  DateTime? lastPongTime;
  Duration connectionTimeout = const Duration(milliseconds: 5000);
  Duration heartbeatInterval = const Duration(milliseconds: 3000);
  Duration pongTimeout = const Duration(milliseconds: 10000);

  // Serial port management
  SerialPort? port;
  SerialPortReader? reader;
  String? selectedPort;
  bool connected = false;
  final List<String> output = [];

  void setState(EspConnectionState newState) {
    state = newState;
    // Add logic for timers, heartbeats, and events as needed
  }

  String _rxBuffer = '';
  bool _handshakeDone = false;
  Function(String)? _onData;
  Function(String)? _onError;
  Function(Map<String, dynamic>)? onMessage;

  bool connect(String portName, Function(String) onData, Function(String) onError) {
    _onData = onData;
    _onError = onError;
    port = SerialPort(portName);
    final config = SerialPortConfig();
    config.baudRate = 115200;
    config.bits = 8;
    config.parity = SerialPortParity.none;
    config.stopBits = 1;
    config.dtr = SerialPortDtr.on;
    config.rts = SerialPortRts.off;
    port!.config = config;
    if (port!.openReadWrite()) {
      reader = SerialPortReader(port!);
      _rxBuffer = '';
      _handshakeDone = false;
      
      // Start listening to serial data
      reader!.stream.listen((data) {
        print('[SERIAL IN] raw bytes: ${data.length} bytes');
        // Print hex for debugging
        final hexStr = data.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
        print('[SERIAL IN] hex: $hexStr');
        try {
          final text = utf8.decode(data, allowMalformed: true);
          print('[SERIAL IN] utf8: $text');
          output.add(text);
          onData(text);
          // Buffer and process complete JSON lines
          _rxBuffer += text;
          _processBuffer();
        } catch (e) {
          print('[SERIAL IN] decode error: $e');
        }
        lastPongTime = DateTime.now();
      });
      connected = true;
      setState(EspConnectionState.connecting);
      
      // Wait for ESP32 boot sequence to complete (it resets when DTR is toggled)
      // ESP32 boot messages are at 74880 baud, so they appear as garbage at 115200
      // Wait 500ms for boot to complete, then send handshake
      Future.delayed(const Duration(milliseconds: 500), () {
        _rxBuffer = ''; // Clear any boot noise
        output.clear();
        print('[SERIAL] Sending handshake after boot delay...');
        sendHandshake();
      });
      return true;
    } else {
      onError('Failed to open port $portName');
      return false;
    }
  }

  void _processBuffer() {
    // Process complete lines (JSON messages end with \n)
    while (_rxBuffer.contains('\n')) {
      final idx = _rxBuffer.indexOf('\n');
      final line = _rxBuffer.substring(0, idx).trim();
      _rxBuffer = _rxBuffer.substring(idx + 1);
      if (line.isEmpty) continue;
      print('[RX] Complete line: $line');
      // Try to parse as JSON
      try {
        final json = jsonDecode(line) as Map<String, dynamic>;
        _handleMessage(json);
      } catch (e) {
        print('[RX] JSON parse error: $e');
      }
    }
  }

  void _handleMessage(Map<String, dynamic> msg) {
    final type = msg['type'] as String?;
    print('[RX] Message type: $type');
    
    if (type == 'HANDSHAKE') {
      if (state == EspConnectionState.connecting) {
        print('[RX] Handshake accepted, transitioning to CONNECTED');
        setState(EspConnectionState.connected);
        _handshakeDone = true;
        final device = msg['device'] ?? 'Unknown';
        _onData?.call('Connected to $device');
      } else {
        print('[RX] Handshake received while connected, updating keepalive');
      }
      lastPongTime = DateTime.now();
    } else if (type == 'PONG') {
      lastPongTime = DateTime.now();
      print('[RX] PONG received');
    } else if (type == 'ERROR') {
      final error = msg['message'] ?? 'Unknown error';
      _onError?.call(error);
    }
    // Notify listener for other message types
    onMessage?.call(msg);
  }

  void sendHandshake() {
    sendJson({'type': 'HANDSHAKE', 'device': 'FlutterApp', 'version': 1});
  }

  void sendPing() {
    sendJson({'type': 'PING'});
  }

  void sendJson(Map<String, dynamic> obj) {
    if (port != null && connected) {
      final cmd = '${jsonEncode(obj)}\n';
      print('[SERIAL OUT] $cmd');
      port!.write(Uint8List.fromList(utf8.encode(cmd)));
      output.add('> $cmd');
    }
  }

  void send(String data) {
    // For terminal, just send raw text with newline
    if (port != null && connected) {
      final cmd = data.endsWith('\n') ? data : '$data\n';
      print('[SERIAL OUT] $cmd');
      port!.write(Uint8List.fromList(utf8.encode(cmd)));
      output.add('> $cmd');
    }
  }

  void disconnect(Function(String) onDisconnected) {
    reader?.close();
    port?.close();
    connected = false;
    _rxBuffer = '';
    setState(EspConnectionState.disconnected);
    onDisconnected('Disconnected');
  }

  // File/config operations using JSON protocol (matching Qt)
  void listFiles() {
    sendJson({'type': 'LIST_FILES'});
  }

  void uploadFile(String remoteFilename, Uint8List data) {
    sendJson({
      'type': 'UPLOAD_FILE',
      'filename': remoteFilename,
      'hexdata': _bytesToHex(data),
    });
  }

  void downloadFile(String remoteFilename) {
    sendJson({
      'type': 'DOWNLOAD_FILE',
      'filename': remoteFilename,
    });
  }

  void deleteFile(String remoteFilename) {
    sendJson({
      'type': 'DELETE_FILE',
      'filename': remoteFilename,
    });
  }

  void readConfig() {
    sendJson({'type': 'READ_CONFIG'});
  }

  void writeConfig(Map<String, dynamic> config) {
    sendJson({
      'type': 'WRITE_CONFIG',
      ...config,
    });
  }

  void fetchDeviceTime() {
    sendJson({'type': 'GET_TIME'});
  }

  void syncTime(DateTime dateTime) {
    sendJson({
      'type': 'SYNC_TIME',
      'year': dateTime.year,
      'month': dateTime.month,
      'day': dateTime.day,
      'hour': dateTime.hour,
      'minute': dateTime.minute,
      'second': dateTime.second,
    });
  }

  void clearCsvKeepHeader(String filename) {
    sendJson({
      'type': 'CLEAR_CSV',
      'filename': filename,
    });
  }

  void fetchData() {
    sendJson({'type': 'GET_DATA'});
  }

  String _bytesToHex(Uint8List data) {
    final StringBuffer sb = StringBuffer();
    for (final b in data) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }
  // Add heartbeat, pong, and event logic here
}

// Export config management
class ExportConfig {
  String exportMode;
  String exportFolder;
  String filename;
  ExportConfig({
    required this.exportMode,
    required this.exportFolder,
    required this.filename,
  });
  factory ExportConfig.fromJson(Map<String, dynamic> json) {
    return ExportConfig(
      exportMode: json['exportMode'] ?? 'single',
      exportFolder: json['exportFolder'] ?? '',
      filename: json['filename'] ?? 'export.xlsx',
    );
  }
  Map<String, dynamic> toJson() => {
    'exportMode': exportMode,
    'exportFolder': exportFolder,
    'filename': filename,
  };
}

// CSV parsing and advanced Excel export structure
class CsvParser {
  static List<List<String>> parse(String csvContent) {
    // Simple CSV parser (expand as needed)
    return csvContent.split('\n').map((line) => line.split(',')).toList();
  }
}
