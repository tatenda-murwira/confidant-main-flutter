import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

class WearableService {
  BluetoothDevice? _connectedDevice;
  BluetoothCharacteristic? _hapticCharacteristic;
  bool _isScanning = false;
  bool _isConnected = false;

  Future<void> initialize() async {
    try {
      // Check Bluetooth availability
      if (await FlutterBluePlus.isAvailable) {
        print('📶 Bluetooth available, scanning for wearables...');
        await _scanForWearables();
      } else {
        print('⚠️ Bluetooth not available, using system haptics');
      }
    } catch (e) {
      print('⚠️ Wearable initialization failed: $e');
    }
  }
  
  Future<void> _scanForWearables() async {
    if (_isScanning) return;
    
    _isScanning = true;
    
    try {
      // Start scanning with timeout
      await FlutterBluePlus.startScan(
        timeout: const Duration(seconds: 10),
        withServices: [], // Scan for all devices
      );
      
      // Listen for scan results
      FlutterBluePlus.scanResults.listen((results) {
        for (ScanResult result in results) {
          if (_isWearableDevice(result.device)) {
            print('👍 Found wearable: ${result.device.platformName}');
            _connectToWearable(result.device);
            break;
          }
        }
      });
      
    } catch (e) {
      print('Scan failed: $e');
    } finally {
      _isScanning = false;
    }
  }

  bool _isWearableDevice(BluetoothDevice device) {
    final name = device.platformName.toLowerCase();
    final wearableKeywords = [
      'watch', 'wear', 'band', 'fit', 'galaxy', 'apple', 'samsung',
      'garmin', 'fitbit', 'amazfit', 'huawei', 'xiaomi'
    ];
    
    return wearableKeywords.any((keyword) => name.contains(keyword));
  }
  
  Future<void> _connectToWearable(BluetoothDevice device) async {
    try {
      print('🔗 Connecting to ${device.platformName}...');
      
      await device.connect(timeout: const Duration(seconds: 15));
      _connectedDevice = device;
      _isConnected = true;
      
      // Discover services and find haptic characteristic
      await _discoverHapticService();
      
      print('✅ Connected to wearable: ${device.platformName}');
      
    } catch (e) {
      print('❌ Failed to connect to wearable: $e');
      _isConnected = false;
    }
  }
  
  Future<void> _discoverHapticService() async {
    if (_connectedDevice == null) return;
    
    try {
      final services = await _connectedDevice!.discoverServices();
      
      for (final service in services) {
        for (final characteristic in service.characteristics) {
          // Look for writable characteristics that could be haptic
          if (characteristic.properties.write || characteristic.properties.writeWithoutResponse) {
            _hapticCharacteristic = characteristic;
            print('📳 Found haptic characteristic: ${characteristic.uuid}');
            return;
          }
        }
      }
      
      print('⚠️ No haptic characteristic found');
      
    } catch (e) {
      print('Service discovery failed: $e');
    }
  }



  void sendHapticFeedback(HapticType type) async {
    final pattern = _getVibrationPattern(type);
    
    if (_isConnected && _hapticCharacteristic != null) {
      // Send to connected wearable
      await _sendHapticToWearable(pattern, type);
    } else {
      // Use system haptic feedback as fallback
      await _useSystemHaptics(type);
    }
    
    print('📳 Haptic feedback sent: ${type.name}');
  }
  
  Future<void> _sendHapticToWearable(List<int> pattern, HapticType type) async {
    try {
      // Convert pattern to bytes for wearable
      final command = _createHapticCommand(pattern, type);
      
      if (_hapticCharacteristic!.properties.writeWithoutResponse) {
        await _hapticCharacteristic!.write(command, withoutResponse: true);
      } else {
        await _hapticCharacteristic!.write(command);
      }
      
      print('✅ Haptic sent to wearable');
      
    } catch (e) {
      print('⚠️ Failed to send haptic to wearable: $e');
      await _useSystemHaptics(type);
    }
  }
  
  List<int> _createHapticCommand(List<int> pattern, HapticType type) {
    // Create a generic haptic command
    // Format: [Command, Type, Pattern Length, ...Pattern]
    final command = <int>[
      0x01, // Haptic command
      type.index, // Haptic type
      pattern.length, // Pattern length
      ...pattern // Vibration pattern
    ];
    
    return command;
  }
  
  Future<void> _useSystemHaptics(HapticType type) async {
    try {
      // Check if device supports vibration
      bool? hasVibrator = await Vibration.hasVibrator();
      
      if (hasVibrator == true) {
        await _useVibrationPatterns(type);
      } else {
        await _useBasicHaptics(type);
      }
    } catch (e) {
      print('Haptic feedback failed: $e');
      await _useBasicHaptics(type);
    }
  }
  
  Future<void> _useVibrationPatterns(HapticType type) async {
    switch (type) {
      case HapticType.gentleNudge:
        await Vibration.vibrate(duration: 100, amplitude: 50);
        print('📳 Gentle vibration (100ms)');
        break;
      case HapticType.offTrack:
        await Vibration.vibrate(
          pattern: [0, 200, 100, 200, 100, 200],
          intensities: [0, 128, 0, 128, 0, 128],
        );
        print('📳 Warning vibration pattern');
        break;
      case HapticType.transition:
        await Vibration.vibrate(
          pattern: [0, 300, 50, 100],
          intensities: [0, 255, 0, 100],
        );
        print('📳 Success vibration pattern');
        break;
    }
  }
  
  Future<void> _useBasicHaptics(HapticType type) async {
    switch (type) {
      case HapticType.gentleNudge:
        await HapticFeedback.lightImpact();
        break;
      case HapticType.offTrack:
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 150));
        await HapticFeedback.mediumImpact();
        await Future.delayed(const Duration(milliseconds: 150));
        await HapticFeedback.mediumImpact();
        break;
      case HapticType.transition:
        await HapticFeedback.heavyImpact();
        await Future.delayed(const Duration(milliseconds: 100));
        await HapticFeedback.lightImpact();
        break;
    }
  }

  List<int> _getVibrationPattern(HapticType type) {
    return switch (type) {
      HapticType.gentleNudge => [100, 50, 100],  // Short buzz
      HapticType.offTrack => [200, 100, 200, 100, 200], // Pattern
      HapticType.transition => [300], // Long buzz
    };
  }

  // Connection status
  bool get isConnected => _isConnected;
  String? get connectedDeviceName => _connectedDevice?.platformName;
  
  // Manual connection method
  Future<void> connectToDevice() async {
    if (!_isConnected) {
      await _scanForWearables();
    }
  }
  
  // Disconnect from wearable
  Future<void> disconnect() async {
    try {
      if (_connectedDevice != null) {
        await _connectedDevice!.disconnect();
        print('🔌 Disconnected from wearable');
      }
    } catch (e) {
      print('Disconnect failed: $e');
    } finally {
      _connectedDevice = null;
      _hapticCharacteristic = null;
      _isConnected = false;
    }
  }

  void dispose() {
    disconnect();
    FlutterBluePlus.stopScan();
  }
}

enum HapticType {
  gentleNudge,
  offTrack,
  transition,
}