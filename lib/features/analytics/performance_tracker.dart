import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class PerformanceTracker {
  static final PerformanceTracker _instance = PerformanceTracker._internal();
  factory PerformanceTracker() => _instance;
  PerformanceTracker._internal();

  DateTime? _sessionStart;
  int _totalSessions = 0;
  double _totalPracticeTime = 0.0;

  final List<double> _similarityScores = [];
  final List<String> _completedPoints = [];
  final Map<String, int> _strugglingPoints = {};

  double _currentSessionTime = 0.0;
  int _pointsCompleted = 0;
  double _averageSimilarity = 0.0;
  int _totalWords = 0;
  double _wordsPerMinute = 0.0;
  final List<String> _currentSessionSummaries = [];

  void startSession() {
    _sessionStart = DateTime.now();
    _currentSessionTime = 0.0;
    _pointsCompleted = 0;
    _similarityScores.clear();
    _totalWords = 0;
    _currentSessionSummaries.clear();
    print('📊 Performance tracking started');
  }

  void recordSimilarity(double similarity, String point) {
    _similarityScores.add(similarity);

    if (similarity > 0.7) {
      _completedPoints.add(point);
      _pointsCompleted++;
    } else if (similarity < 0.3) {
      _strugglingPoints[point] = (_strugglingPoints[point] ?? 0) + 1;
    }

    _updateAverageSimilarity();
  }

  void recordSpeech(String text) {
    final words = text.split(' ').where((w) => w.trim().isNotEmpty).length;
    _totalWords += words;
    _updateWordsPerMinute();
  }

  void recordCoachSummary(String summary) {
    final trimmed = summary.trim();
    if (trimmed.isEmpty) return;
    if (_currentSessionSummaries.length >= 12) {
      _currentSessionSummaries.removeAt(0);
    }
    _currentSessionSummaries.add(trimmed);
  }

  Future<void> endSession() async {
    if (_sessionStart == null) return;

    _currentSessionTime =
        DateTime.now().difference(_sessionStart!).inMinutes.toDouble();
    _totalSessions++;
    _totalPracticeTime += _currentSessionTime;

    await _saveMetrics();
    print(
      '📊 Session ended: ${_currentSessionTime.toStringAsFixed(1)} minutes',
    );
  }

  void _updateAverageSimilarity() {
    if (_similarityScores.isNotEmpty) {
      _averageSimilarity =
          _similarityScores.reduce((a, b) => a + b) / _similarityScores.length;
    }
  }

  void _updateWordsPerMinute() {
    if (_sessionStart != null && _totalWords > 0) {
      final minutes = DateTime.now().difference(_sessionStart!).inMinutes;
      _wordsPerMinute = minutes > 0 ? _totalWords / minutes : 0.0;
    }
  }

  Future<void> _saveMetrics() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final sessionData = {
        'date': DateTime.now().toIso8601String(),
        'duration': _currentSessionTime,
        'pointsCompleted': _pointsCompleted,
        'averageSimilarity': _averageSimilarity,
        'totalWords': _totalWords,
        'wordsPerMinute': _wordsPerMinute,
        'similarityScores': _similarityScores,
        'coachSummaries': List<String>.from(_currentSessionSummaries),
      };

      final sessions = await getSessions();
      sessions.add(sessionData);

      if (sessions.length > 50) {
        sessions.removeRange(0, sessions.length - 50);
      }

      await prefs.setString('practice_sessions', jsonEncode(sessions));
      await prefs.setInt('total_sessions', _totalSessions);
      await prefs.setDouble('total_practice_time', _totalPracticeTime);
      await prefs.setString('struggling_points', jsonEncode(_strugglingPoints));
    } catch (e) {
      print('Failed to save metrics: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getSessions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final sessionsData = prefs.getString('practice_sessions');

      if (sessionsData != null) {
        final decoded = jsonDecode(sessionsData) as List<dynamic>;
        return decoded.cast<Map<String, dynamic>>();
      }
    } catch (e) {
      print('Failed to load sessions: $e');
    }
    return [];
  }

  int get totalSessions => _totalSessions;
  double get totalPracticeTime => _totalPracticeTime;
  double get averageSimilarity => _averageSimilarity;
  double get wordsPerMinute => _wordsPerMinute;
  int get pointsCompleted => _pointsCompleted;
  List<String> get currentSessionSummaries =>
      List.unmodifiable(_currentSessionSummaries);

  String get performanceLevel {
    if (_averageSimilarity > 0.8) return 'Excellent';
    if (_averageSimilarity > 0.6) return 'Good';
    if (_averageSimilarity > 0.4) return 'Improving';
    return 'Needs Practice';
  }
}
