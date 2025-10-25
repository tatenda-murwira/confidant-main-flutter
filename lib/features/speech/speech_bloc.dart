import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../speech/speech_service.dart';
import '../ai/ai_service.dart';
import '../ai/gemma_service.dart';
import '../wearable/wearable_service.dart';
import '../audio/audio_coach_service.dart';
import '../analytics/performance_tracker.dart';

part 'speech_event.dart';
part 'speech_state.dart';

class SpeechBloc extends Bloc<SpeechEvent, SpeechState> {
  late final SpeechService _speechService;
  final AIService _aiService = AIService();
  final GemmaService _gemmaService = GemmaService();
  final WearableService _wearableService = WearableService();
  final AudioCoachService _audioCoachService = AudioCoachService();
  final PerformanceTracker _performanceTracker = PerformanceTracker();
  final List<String> _outlinePoints = [];
  final Set<int> _pronunciationAnnouncements = {};
  String? _fullScript;
  int _currentPointIndex = 0;
  DateTime _lastSpeechTime = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastFeedbackTime = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastPronunciationTime = DateTime.fromMillisecondsSinceEpoch(0);

  static const Duration _feedbackCooldown = Duration(seconds: 6);
  static const Duration _pronunciationCooldown = Duration(seconds: 8);
  static const Duration _silenceWindow = Duration(seconds: 2);
  static const Duration _pronunciationLeadTime = Duration(milliseconds: 800);

  SpeechBloc() : super(SpeechInitial()) {
    // Initialize speech service with proper callbacks
    _speechService = SpeechService(
      onSpeechResult: (text) => add(SpeechRecognized(text)),
      onSpeechError: (error) => add(SpeechErrorOccurred(error)),
      onPartialResult: (text) => print('Partial: $text'),
    );

    on<StartListening>(_onStartListening);
    on<StopListening>(_onStopListening);
    on<SpeechRecognized>(_onSpeechRecognized);
    on<SpeechErrorOccurred>(_onSpeechError);
  }

  void _onSpeechError(SpeechErrorOccurred event, Emitter<SpeechState> emit) {
    emit(SpeechError(event.error));
  }

  void _onStartListening(
    StartListening event,
    Emitter<SpeechState> emit,
  ) async {
    emit(SpeechLoading());

    try {
      // Initialize all services
      await _speechService.initialize();
      await _aiService.initialize();
      await _gemmaService.initialize();
      await _wearableService.initialize();
      await _audioCoachService.initialize();

      _outlinePoints.clear();
      _outlinePoints.addAll(event.outlinePoints);
      _fullScript = event.fullScript;
      _currentPointIndex = 0;
      _pronunciationAnnouncements.clear();
      _lastSpeechTime = DateTime.fromMillisecondsSinceEpoch(0);
      _lastFeedbackTime = DateTime.fromMillisecondsSinceEpoch(0);
      _lastPronunciationTime = DateTime.fromMillisecondsSinceEpoch(0);

      // Start performance tracking
      _performanceTracker.startSession();

      // Start listening
      _speechService.startListening();
      emit(SpeechListening(0.0, _currentPointIndex));

      scheduleMicrotask(
        () => _preparePronunciationsForPoint(_currentPointIndex),
      );
    } catch (e) {
      emit(SpeechError(e.toString()));
    }
  }

  void _onStopListening(StopListening event, Emitter<SpeechState> emit) async {
    // Stop all services
    _speechService.stopListening();
    await _audioCoachService.stopSpeaking();

    // End performance tracking
    await _performanceTracker.endSession();

    // Reset state
    _currentPointIndex = 0;
    _outlinePoints.clear();
    _fullScript = null;
    _pronunciationAnnouncements.clear();
    _lastFeedbackTime = DateTime.fromMillisecondsSinceEpoch(0);
    _lastPronunciationTime = DateTime.fromMillisecondsSinceEpoch(0);
    _lastSpeechTime = DateTime.fromMillisecondsSinceEpoch(0);

    print('🛑 All transcription and coaching stopped');
    emit(SpeechInitial());
  }

  void _onSpeechRecognized(
    SpeechRecognized event,
    Emitter<SpeechState> emit,
  ) async {
    if (state is! SpeechListening) return;

    try {
      _lastSpeechTime = DateTime.now();

      _performanceTracker.recordSpeech(event.text);

      final currentPoint = _outlinePoints[_currentPointIndex];
      final similarity = await _gemmaService.calculateSemanticSimilarity(
        event.text,
        currentPoint,
        _fullScript,
      );

      _performanceTracker.recordSimilarity(similarity, currentPoint);

      String? talkingPointCue;
      var nextPoint = _getNextPoint();
      var advancedPoint = false;

      if (similarity < 0.2 && _isStuck(event.text)) {
        talkingPointCue = await _gemmaService.generateTalkingPointCue(
          currentPoint,
          _fullScript,
        );
        _wearableService.sendHapticFeedback(HapticType.gentleNudge);
      } else if (similarity < 0.3) {
        _wearableService.sendHapticFeedback(HapticType.offTrack);
      } else if (similarity > 0.8 &&
          _currentPointIndex < _outlinePoints.length - 1) {
        _currentPointIndex++;
        advancedPoint = true;
        nextPoint = _getNextPoint();
        _wearableService.sendHapticFeedback(HapticType.transition);
      }

      final feedback = _composeFeedbackMessage(
        similarity: similarity,
        currentPoint: currentPoint,
        talkingPointCue: talkingPointCue,
        nextPoint: nextPoint,
        advancedPoint: advancedPoint,
      );

      if (feedback != null) {
        _performanceTracker.recordCoachSummary(feedback);
        if (_canSpeakNow()) {
          _lastFeedbackTime = DateTime.now();
          await _audioCoachService.speakFeedback(feedback);
        }
      }

      if (advancedPoint) {
        _preparePronunciationsForPoint(_currentPointIndex);
      }

      emit(SpeechListening(similarity, _currentPointIndex, talkingPointCue));
    } catch (e) {
      emit(SpeechError('AI analysis failed: $e'));
    }
  }

  String? _composeFeedbackMessage({
    required double similarity,
    required String currentPoint,
    String? talkingPointCue,
    String? nextPoint,
    required bool advancedPoint,
  }) {
    final pointLabel = 'Point ${_currentPointIndex + 1}';

    if (talkingPointCue != null && talkingPointCue.isNotEmpty) {
      return '$pointLabel needs clarity. Try "$talkingPointCue".';
    }

    if (similarity < 0.2 && nextPoint != null) {
      return '$pointLabel is drifting. Pivot to "$nextPoint" next.';
    }

    if (similarity < 0.4 && nextPoint != null) {
      return '$pointLabel is close. Add the detail on "$nextPoint".';
    }

    if (advancedPoint && nextPoint != null) {
      return 'Nice work on $pointLabel. Transition toward "$nextPoint".';
    }

    if (similarity > 0.6) {
      return '$pointLabel is sounding balanced—keep the pace steady.';
    }

    return null;
  }

  bool _canSpeakNow({Duration? cooldownOverride}) {
    final now = DateTime.now();
    if (now.difference(_lastSpeechTime) < _silenceWindow) {
      return false;
    }
    final cooldown = cooldownOverride ?? _feedbackCooldown;
    return now.difference(_lastFeedbackTime) >= cooldown;
  }

  void _preparePronunciationsForPoint(int index) {
    if (index < 0 || index >= _outlinePoints.length) return;
    if (_pronunciationAnnouncements.contains(index)) return;

    final words = _collectChallengingWords(index);
    if (words.isEmpty) return;

    Future.delayed(_pronunciationLeadTime, () async {
      if (state is! SpeechListening) return;
      if (_pronunciationAnnouncements.contains(index)) return;
      final now = DateTime.now();
      if (now.difference(_lastPronunciationTime) < _pronunciationCooldown)
        return;
      if (!_canSpeakNow(cooldownOverride: _pronunciationCooldown)) return;

      _pronunciationAnnouncements.add(index);
      _lastPronunciationTime = DateTime.now();
      await _audioCoachService.pronounceWords(words);
      _lastFeedbackTime = DateTime.now();
      _performanceTracker.recordCoachSummary(
        'Pronunciation: ${words.join(', ')}',
      );
    });
  }

  List<String> _collectChallengingWords(int index) {
    final words = <String>[];
    if (_outlinePoints[index].trim().isEmpty) {
      return words;
    }
    words.addAll(_extractChallengingWords(_outlinePoints[index]));

    if (_fullScript != null) {
      final sentences = _fullScript!.split(RegExp(r'[.!?]'));
      final keyword = _outlinePoints[index].split(' ').first.toLowerCase();
      for (final sentence in sentences) {
        if (sentence.toLowerCase().contains(keyword)) {
          words.addAll(_extractChallengingWords(sentence));
        }
      }
    }

    final seen = <String>{};
    final deduped = <String>[];
    for (final word in words) {
      final lower = word.toLowerCase();
      if (seen.add(lower)) {
        deduped.add(word);
      }
      if (deduped.length >= 3) break;
    }
    return deduped;
  }

  static const Set<String> _commonVocabulary = {
    'presentation',
    'summary',
    'market',
    'growth',
    'customer',
    'product',
    'solution',
    'team',
    'vision',
    'future',
    'value',
    'community',
    'technology',
    'service',
    'analysis',
    'strategy',
    'impact',
    'platform',
  };

  List<String> _extractChallengingWords(String text) {
    final tokens =
        text
            .split(RegExp(r'[^A-Za-z\-]+'))
            .where((token) => token.isNotEmpty)
            .map((token) => token.trim())
            .toList();

    final results = <String>[];
    for (final token in tokens) {
      final lower = token.toLowerCase();
      if (lower.length >= 9 || lower.contains('-')) {
        if (!_commonVocabulary.contains(lower)) {
          results.add(token);
        }
      }
      if (results.length >= 3) {
        break;
      }
    }
    return results;
  }

  bool _isStuck(String currentText) {
    final words = currentText.toLowerCase().split(' ');
    final fillerWords = ['um', 'uh', 'so', 'like', 'you know', 'well'];
    final fillerCount = words.where((w) => fillerWords.contains(w)).length;

    return fillerCount > words.length * 0.3 || words.length < 3;
  }

  String? _getNextPoint() {
    if (_currentPointIndex < _outlinePoints.length - 1) {
      return _outlinePoints[_currentPointIndex + 1];
    } else if (_currentPointIndex < _outlinePoints.length) {
      return _outlinePoints[_currentPointIndex];
    }
    return "conclusion";
  }

  @override
  Future<void> close() {
    _speechService.dispose();
    _aiService.dispose();
    _gemmaService.dispose();
    _wearableService.dispose();
    _audioCoachService.dispose();
    return super.close();
  }
}
