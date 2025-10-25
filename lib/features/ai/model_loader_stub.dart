import 'package:flutter/services.dart';
import 'dart:math' as math;

/// Web / no-FFI fallback implementation of [ModelLoader].
///
/// On platforms where `dart:ffi` is unavailable (Flutter Web, Wasm runtimes),
/// TensorFlow Lite cannot load. This stub mirrors the enhanced fallback logic
/// from the native implementation so higher layers keep working.
class ModelLoader {
  static final ModelLoader _instance = ModelLoader._internal();
  factory ModelLoader() => _instance;
  ModelLoader._internal();

  static const String _vocabPath = 'assets/models/vocab.txt';
  static const int _embeddingSize = 384;

  Map<String, int>? _vocabulary;
  Map<String, List<String>> _semanticGroups = {};
  bool _isLoaded = false;
  bool _isLoading = false;

  int _totalInferences = 0;
  double _totalInferenceTime = 0.0;

  Future<void> loadModel() async {
    if (_isLoaded || _isLoading) return;
    _isLoading = true;

    try {
      await _loadVocabulary();
    } catch (e) {
      print('Web fallback: could not load vocabulary ($e), using basic tokens.');
      _createFallbackVocabulary();
    }

    _buildSemanticMappings();
    _isLoaded = true;
    _isLoading = false;
  }

  Future<double> calculateSimilarity(String text1, String text2) async {
    final embedding1 = await getSentenceEmbedding(text1);
    final embedding2 = await getSentenceEmbedding(text2);
    return _cosineSimilarity(embedding1, embedding2);
  }

  Future<List<double>> getSentenceEmbedding(String text) async {
    if (!_isLoaded) {
      await loadModel();
    }

    final stopwatch = Stopwatch()..start();
    final embedding = await _getFallbackEmbedding(text, stopwatch);

    _totalInferences++;
    _totalInferenceTime += stopwatch.elapsedMilliseconds;
    return embedding;
  }

  double get averageInferenceTime =>
      _totalInferences > 0 ? _totalInferenceTime / _totalInferences : 0.0;

  int get totalInferences => _totalInferences;
  bool get isModelLoaded => _isLoaded;

  void dispose() {
    _isLoaded = false;
  }

  Future<void> _loadVocabulary() async {
    final vocabData = await rootBundle.loadString(_vocabPath);
    final lines = vocabData.split('\n');

    _vocabulary = {};
    for (int i = 0; i < lines.length; i++) {
      final token = lines[i].trim();
      if (token.isNotEmpty) {
        _vocabulary![token] = i;
      }
    }
    print('✅ Web vocabulary loaded with ${_vocabulary!.length} tokens');
  }

  void _createFallbackVocabulary() {
    _vocabulary = {};
    final basicTokens = [
      '[PAD]', '[UNK]', '[CLS]', '[SEP]', '[MASK]',
      'the', 'a', 'an', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for'
    ];

    for (int i = 0; i < basicTokens.length; i++) {
      _vocabulary![basicTokens[i]] = i;
    }

    for (int i = 0; i < 1000; i++) {
      _vocabulary![i.toString()] = basicTokens.length + i;
    }
  }

  void _buildSemanticMappings() {
    _semanticGroups = {
      'presentation': ['speech', 'talk', 'present', 'show', 'demonstrate', 'explain'],
      'technology': ['tech', 'digital', 'innovation', 'software', 'system', 'platform'],
      'business': ['company', 'organization', 'enterprise', 'corporate', 'commercial'],
      'education': ['learning', 'teaching', 'training', 'knowledge', 'skill', 'development'],
      'future': ['tomorrow', 'upcoming', 'next', 'forward', 'ahead', 'progress'],
      'important': ['crucial', 'vital', 'key', 'essential', 'critical', 'significant'],
      'problem': ['issue', 'challenge', 'difficulty', 'obstacle', 'concern'],
      'solution': ['answer', 'resolution', 'approach', 'method', 'strategy'],
    };
  }

  Future<List<double>> _getFallbackEmbedding(String text, Stopwatch stopwatch) async {
    final words = _extractKeywords(text);
    final embedding = List.filled(_embeddingSize, 0.0);

    if (words.isEmpty) {
      return embedding;
    }

    for (int i = 0; i < words.length && i < 50; i++) {
      final word = words[i];
      final wordHash = word.hashCode.abs();

      for (int j = 0; j < _embeddingSize; j++) {
        final dimension = (wordHash + j) % _embeddingSize;
        embedding[dimension] += _getSemanticWeight(word) / words.length;
      }
    }

    return _normalizeVector(embedding);
  }

  double _getSemanticWeight(String word) {
    for (final group in _semanticGroups.entries) {
      if (group.value.contains(word)) {
        return 2.0;
      }
    }
    return 1.0;
  }

  List<String> _extractKeywords(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((word) => word.length > 2)
        .toList();
  }

  List<double> _normalizeVector(List<double> vector) {
    double sumSquares = 0.0;
    for (final value in vector) {
      sumSquares += value * value;
    }

    if (sumSquares == 0.0) {
      return vector;
    }

    final norm = Math.sqrt(sumSquares);
    return vector.map((value) => value / norm).toList();
  }

  double _cosineSimilarity(List<double> a, List<double> b) {
    double dotProduct = 0.0;
    double normA = 0.0;
    double normB = 0.0;

    for (int i = 0; i < math.min(a.length, b.length); i++) {
      dotProduct += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }

    if (normA == 0.0 || normB == 0.0) {
      return 0.0;
    }

    return dotProduct / (Math.sqrt(normA) * Math.sqrt(normB));
  }
}

class Math {
  static double sqrt(double x) => math.sqrt(x);
}
