import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'dart:async';
import '../audio/audio_coach_service.dart';

class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final Function(String) onSpeechResult;
  final Function(String) onSpeechError;
  final Function(String)? onPartialResult;
  final AudioCoachService _audioCoach = AudioCoachService();
  
  bool _isListening = false;
  bool _isInitialized = false;
  Timer? _restartTimer;
  String _lastRecognizedText = '';
  DateTime _lastSpeechTime = DateTime.now();

  SpeechService({
    required this.onSpeechResult,
    required this.onSpeechError,
    this.onPartialResult,
  });

  Future<bool> initialize() async {
    try {
      await _audioCoach.initialize();
      
      bool available = await _speech.initialize(
        onError: _handleSpeechError,
        onStatus: _handleSpeechStatus,
      );
      
      _isInitialized = available;
      
      if (available) {
        print('✅ Speech recognition initialized');
        _audioCoach.speakInstruction('Speech coach ready');
      } else {
        print('❌ Speech recognition not available');
        _audioCoach.speakInstruction('Speech recognition unavailable');
      }
      
      return available;
      
    } catch (e) {
      print('❌ Speech initialization failed: $e');
      _audioCoach.speakInstruction('Speech setup failed');
      onSpeechError('Speech initialization failed: $e');
      return false;
    }
  }
  
  void _handleSpeechError(dynamic error) {
    print('🚨 Speech error: ${error.errorMsg}');
    
    // Handle different error types with stability improvements
    final errorMsg = error.toString();
    if (errorMsg.contains('error_busy')) {
      _audioCoach.speakInstruction('Audio busy, retrying');
      Future.delayed(const Duration(seconds: 2), () {
        if (_isInitialized && !_isListening) {
          _startListeningInternal();
        }
      });
    } else if (errorMsg.contains('error_speech_timeout')) {
      _audioCoach.speakInstruction('No speech detected, listening again');
      _scheduleRestart();
    } else if (errorMsg.contains('error_no_match')) {
      _audioCoach.speakInstruction('Speech unclear, try again');
      _scheduleRestart();
    } else if (errorMsg.contains('network_timeout')) {
      _audioCoach.speakInstruction('Network issue, retrying');
      _scheduleRestart();
    } else {
      _audioCoach.speakInstruction('Speech error occurred');
      onSpeechError(errorMsg);
    }
  }
  
  void _handleSpeechStatus(String status) {
    print('🎤 Speech status: $status');
    
    switch (status) {
      case 'listening':
        _isListening = true;
        break;
      case 'notListening':
        _isListening = false;
        // Only restart if we've been stable for a bit
        if (_restartTimer == null) {
          Future.delayed(const Duration(milliseconds: 800), () {
            if (!_isListening && _isInitialized) {
              _scheduleRestart();
            }
          });
        }
        break;
      case 'done':
        _isListening = false;
        break;
    }
  }
  
  void _scheduleRestart() {
    _restartTimer?.cancel();
    _restartTimer = Timer(const Duration(seconds: 1), () {
      if (_isInitialized && !_isListening) {
        print('🔄 Restarting speech recognition...');
        _startListeningInternal();
      }
      _restartTimer = null;
    });
  }

  void startListening() {
    if (!_isInitialized) {
      onSpeechError('Speech service not initialized');
      return;
    }
    
    _startListeningInternal();
  }
  
  void _startListeningInternal() {
    try {
      _speech.listen(
        onResult: _handleSpeechResult,
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
        localeId: 'en_US',
        listenMode: stt.ListenMode.confirmation,
      );
      
      print('🎤 Started listening...');
      
    } catch (e) {
      print('❌ Failed to start listening: $e');
      // Wait before retrying on error
      Future.delayed(const Duration(seconds: 2), () {
        if (_isInitialized && !_isListening) {
          _startListeningInternal();
        }
      });
    }
  }
  
  void _handleSpeechResult(dynamic result) {
    final recognizedText = result.recognizedWords ?? '';
    
    if (recognizedText.isNotEmpty) {
      _lastSpeechTime = DateTime.now();
      
      if (result.finalResult ?? false) {
        // Only process if text is different and substantial
        if (recognizedText != _lastRecognizedText && recognizedText.length > 3) {
          _lastRecognizedText = recognizedText;
          onSpeechResult(recognizedText);
          print('📝 Final: "$recognizedText"');
        }
      } else {
        // Handle partial results for real-time feedback
        onPartialResult?.call(recognizedText);
        print('📝 Partial: "$recognizedText"');
      }
    }
  }

  void stopListening() {
    _restartTimer?.cancel();
    _restartTimer = null;
    
    // Force stop speech recognition
    _speech.cancel(); // Use cancel instead of stop for immediate termination
    _isListening = false;
    
    print('⏹️ Speech transcription stopped');
  }
  
  // Status getters
  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  DateTime get lastSpeechTime => _lastSpeechTime;

  void dispose() {
    _restartTimer?.cancel();
    _speech.cancel();
    _isListening = false;
    _isInitialized = false;
  }
}