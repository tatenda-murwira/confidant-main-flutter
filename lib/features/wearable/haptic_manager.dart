import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';

class HapticManager {
  static final HapticManager _instance = HapticManager._internal();
  factory HapticManager() => _instance;
  HapticManager._internal();

  // Common BLE Haptic Service UUIDs
  static const String hapticServiceUUID = '0000fe26-0000-1000-8000-00805f9b34fb';
  static const String hapticCharacteristicUUID = '0000fe27-0000-1000-8000-00805f9b34fb';
  
  // Apple Watch Haptic Service
  static const String appleHapticService = '0xFE20';
  static const String appleHapticCharacteristic = '0xFE21';
  
  // Wear OS Haptic Patterns
  static const String wearOSHapticService = '0000fefb-0000-1000-8000-00805f9b34fb';

  BluetoothDevice? _connectedWatch;
  BluetoothCharacteristic? _hapticCharacteristic;
  bool _isConnected = false;

  final StreamController<HapticEvent> _hapticStreamController = 
      StreamController<HapticEvent>.broadcast();
  Stream<HapticEvent> get hapticStream => _hapticStreamController.stream;

  // Connection Management
  Future<bool> connectToWatch() async {
    try {
      _hapticStreamController.add(HapticEvent(HapticEventType.connecting, 'Scanning for devices...'));

      // Start scanning
      await FlutterBluePlus.startScan(timeout: const Duration(seconds: 15));
      
      final Completer<bool> connectionCompleter = Completer<bool>();
      StreamSubscription? scanSubscription;

      scanSubscription = FlutterBluePlus.scanResults.listen((results) async {
        for (ScanResult result in results) {
          if (_isTargetDevice(result.device)) {
            await FlutterBluePlus.stopScan();
            scanSubscription?.cancel();
            
            _hapticStreamController.add(HapticEvent(HapticEventType.connecting, 'Found ${result.device.platformName}'));
            
            // Connect to device
            await _connectToDevice(result.device);
            
            if (_isConnected) {
              connectionCompleter.complete(true);
            } else {
              connectionCompleter.complete(false);
            }
            break;
          }
        }
      });

      // Timeout after 15 seconds
      Timer(const Duration(seconds: 15), () {
        if (!connectionCompleter.isCompleted) {
          FlutterBluePlus.stopScan();
          scanSubscription?.cancel();
          connectionCompleter.complete(false);
        }
      });

      return await connectionCompleter.future;

    } catch (e) {
      _hapticStreamController.add(HapticEvent(HapticEventType.error, 'Connection failed: $e'));
      return false;
    }
  }

  bool _isTargetDevice(BluetoothDevice device) {
    final name = device.platformName.toLowerCase();
    
    // Support for common smartwatches
    return name.contains('watch') ||
           name.contains('wear') ||
           name.contains('galaxy watch') ||
           name.contains('fitbit') ||
           name.contains('garmin') ||
           name.contains('withings');
  }

  Future<void> _connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect();
      _connectedWatch = device;
      
      // Discover services
      List<BluetoothService> services = await device.discoverServices();
      
      for (BluetoothService service in services) {
        // Look for haptic service
        if (service.uuid.toString().toLowerCase().contains(hapticServiceUUID.substring(4, 8)) ||
            service.uuid.toString().toLowerCase().contains(appleHapticService.substring(2, 6)) ||
            service.uuid.toString().toLowerCase().contains(wearOSHapticService.substring(4, 8))) {
          
          for (BluetoothCharacteristic characteristic in service.characteristics) {
            if (characteristic.uuid.toString().toLowerCase().contains(hapticCharacteristicUUID.substring(4, 8)) ||
                characteristic.properties.write) {
              
              _hapticCharacteristic = characteristic;
              _isConnected = true;
              
              _hapticStreamController.add(HapticEvent(HapticEventType.connected, 'Connected to ${device.platformName}'));
              return;
            }
          }
        }
      }
      
      // If no specific haptic service found, try to use any writable characteristic
      if (!_isConnected) {
        for (BluetoothService service in services) {
          for (BluetoothCharacteristic characteristic in service.characteristics) {
            if (characteristic.properties.write) {
              _hapticCharacteristic = characteristic;
              _isConnected = true;
              
              _hapticStreamController.add(HapticEvent(
                HapticEventType.connected, 
                'Connected to ${device.platformName} (generic)'
              ));
              return;
            }
          }
        }
      }
      
      if (!_isConnected) {
        throw Exception('No writable characteristics found');
      }
      
    } catch (e) {
      _isConnected = false;
      _hapticStreamController.add(HapticEvent(HapticEventType.error, 'Connection failed: $e'));
      rethrow;
    }
  }

  // Haptic Feedback Methods
  Future<void> sendHapticFeedback(HapticPattern pattern) async {
    if (!_isConnected || _hapticCharacteristic == null) {
      _hapticStreamController.add(HapticEvent(
        HapticEventType.error, 
        'No device connected for haptic feedback'
      ));
      return;
    }

    try {
      final command = _patternToCommand(pattern);
      await _hapticCharacteristic!.write(command, withoutResponse: true);
      
      _hapticStreamController.add(HapticEvent(
        HapticEventType.feedbackSent, 
        'Sent ${pattern.name} pattern'
      ));
      
    } catch (e) {
      _hapticStreamController.add(HapticEvent(
        HapticEventType.error, 
        'Failed to send haptic: $e'
      ));
    }
  }

  List<int> _patternToCommand(HapticPattern pattern) {
    return switch (pattern) {
      HapticPattern.gentleNudge => [0x01, 100, 50, 100, 0],    // Short buzz
      HapticPattern.offTrack => [0x01, 200, 100, 200, 100, 200, 0], // Alert pattern
      HapticPattern.transition => [0x01, 300, 0],              // Long buzz
      HapticPattern.encouragement => [0x01, 150, 50, 150, 0], // Double buzz
      HapticPattern.warning => [0x01, 100, 30, 100, 30, 100, 30, 100, 0], // Rapid buzz
    };
  }

  // Smartwatch-specific implementations
  Future<void> _sendAppleWatchHaptic(HapticPattern pattern) async {
    // Apple Watch uses specific haptic patterns
    final applePatterns = {
      HapticPattern.gentleNudge: [0x01, 0x03], // Notification
      HapticPattern.offTrack: [0x01, 0x04],    // Retry
      HapticPattern.transition: [0x01, 0x05],  // Success
    };
    
    final command = applePatterns[pattern] ?? [0x01, 0x03];
    await _hapticCharacteristic!.write(command, withoutResponse: true);
  }

  Future<void> _sendWearOSHaptic(HapticPattern pattern) async {
    // Wear OS uses standard vibration patterns
    final command = _patternToCommand(pattern);
    await _hapticCharacteristic!.write(command, withoutResponse: true);
  }

  // Utility Methods
  Future<void> testHapticPatterns() async {
    if (!_isConnected) return;
    
    _hapticStreamController.add(HapticEvent(HapticEventType.testing, 'Testing haptic patterns...'));
    
    // Test each pattern with delays
    for (final pattern in HapticPattern.values) {
      await sendHapticFeedback(pattern);
      await Future.delayed(const Duration(seconds: 1));
    }
    
    _hapticStreamController.add(HapticEvent(HapticEventType.testing, 'Haptic test complete'));
  }

  bool get isConnected => _isConnected;
  String get connectedDeviceName => _connectedWatch?.platformName ?? 'No device';

  Future<void> disconnect() async {
    if (_connectedWatch != null) {
      await _connectedWatch!.disconnect();
    }
    _isConnected = false;
    _connectedWatch = null;
    _hapticCharacteristic = null;
    
    _hapticStreamController.add(HapticEvent(HapticEventType.disconnected, 'Disconnected'));
  }

  void dispose() {
    disconnect();
    _hapticStreamController.close();
  }
}

// Enums and Data Classes
enum HapticPattern {
  gentleNudge,
  offTrack,
  transition,
  encouragement,
  warning,
}

enum HapticEventType {
  connecting,
  connected,
  disconnected,
  feedbackSent,
  error,
  testing,
}

class HapticEvent {
  final HapticEventType type;
  final String message;
  final DateTime timestamp;

  HapticEvent(this.type, this.message) : timestamp = DateTime.now();

  @override
  String toString() => 'HapticEvent($type): $message';
}