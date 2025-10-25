import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class AudioCoachService {
  final FlutterTts _flutterTts = FlutterTts();
  bool _isEnabled = false;
  bool _isSpeaking = false;
  BluetoothDevice? _connectedEarpiece;
  bool _useBluetoothAudio = false;

  Future<void> initialize() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.8);
      await _flutterTts.setVolume(0.8);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() {
        _isSpeaking = true;
      });

      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
      });

      _flutterTts.setErrorHandler((msg) {
        print('TTS Error: $msg');
        _isSpeaking = false;
      });

      // Scan for Bluetooth earpieces
      await _scanForEarpieces();

      _isEnabled = true;
      print('✅ Audio Coach initialized with TTS');
    } catch (e) {
      print('⚠️ Audio Coach initialization failed: $e');
      _isEnabled = false;
    }
  }

  Future<void> _scanForEarpieces() async {
    try {
      if (await FlutterBluePlus.isSupported) {
        print('🎧 Scanning for Bluetooth earpieces...');

        await FlutterBluePlus.startScan(
          timeout: const Duration(seconds: 8),
          withServices: [], // Scan for all devices
        );

        FlutterBluePlus.scanResults.listen((results) {
          for (ScanResult result in results) {
            if (_isAudioDevice(result.device)) {
              print('🎧 Found audio device: ${result.device.platformName}');
              _connectToEarpiece(result.device);
              break;
            }
          }
        });
      }
    } catch (e) {
      print('Earpiece scan failed: $e');
    }
  }

  bool _isAudioDevice(BluetoothDevice device) {
    final name = device.platformName.toLowerCase();
    final audioKeywords = [
      'airpods',
      'earbuds',
      'headphones',
      'headset',
      'buds',
      'audio',
      'beats',
      'sony',
      'bose',
      'jabra',
      'sennheiser',
    ];

    return audioKeywords.any((keyword) => name.contains(keyword));
  }

  Future<void> _connectToEarpiece(BluetoothDevice device) async {
    try {
      print('🔗 Connecting to ${device.platformName}...');

      await device.connect(timeout: const Duration(seconds: 10));
      _connectedEarpiece = device;
      _useBluetoothAudio = true;

      // Configure TTS for Bluetooth audio
      await _flutterTts.setSharedInstance(true);

      print('✅ Connected to earpiece: ${device.platformName}');
    } catch (e) {
      print('❌ Failed to connect to earpiece: $e');
      _useBluetoothAudio = false;
    }
  }

  Future<void> speakInstruction(String message) async {
    await _speak(message, logPrefix: 'Instruction');
  }

  Future<void> speakCoachingCue(String message) async {
    await _speak(message, logPrefix: 'Coach');
  }

  Future<void> speakFeedback(String message) async {
    await _speak(message, logPrefix: 'Feedback');
  }

  Future<void> pronounceWords(List<String> words) async {
    if (words.isEmpty) return;
    final uniqueWords = <String>{};
    final filtered = <String>[];
    for (final word in words) {
      final lower = word.toLowerCase();
      if (uniqueWords.add(lower)) {
        filtered.add(word);
      }
    }
    if (filtered.isEmpty) return;

    final message = 'Pronunciation tip: ${filtered.join(', ')}';
    await _speak(message, logPrefix: 'Pronunciation');
  }

  Future<void> _speak(String message, {String logPrefix = 'Coach'}) async {
    if (!_isEnabled || message.trim().isEmpty || _isSpeaking) return;

    try {
      if (_useBluetoothAudio && _connectedEarpiece != null) {
        await _flutterTts.setSharedInstance(true);
        print('🎧 $logPrefix → $message');
      } else {
        print('🔊 $logPrefix → $message');
      }

      await _flutterTts.speak(message);
    } catch (e) {
      print('TTS failed ($logPrefix): $message');
    }
  }

  Future<void> stopSpeaking() async {
    if (!_isEnabled) return;

    try {
      await _flutterTts.stop();
      _isSpeaking = false;
    } catch (e) {
      print('Failed to stop TTS: $e');
    }
  }

  bool get isSpeaking => _isSpeaking;
  bool get isUsingBluetoothAudio => _useBluetoothAudio;
  String? get connectedEarpieceName => _connectedEarpiece?.platformName;

  Future<void> disconnectEarpiece() async {
    try {
      if (_connectedEarpiece != null) {
        await _connectedEarpiece!.disconnect();
        print('🔌 Disconnected from earpiece');
      }
    } catch (e) {
      print('Earpiece disconnect failed: $e');
    } finally {
      _connectedEarpiece = null;
      _useBluetoothAudio = false;
    }
  }

  void dispose() {
    stopSpeaking();
    disconnectEarpiece();
    _isEnabled = false;
  }
}
