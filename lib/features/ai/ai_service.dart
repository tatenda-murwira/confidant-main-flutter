import 'model_loader.dart';

class AIService {
  final ModelLoader _modelLoader = ModelLoader();
  bool _isInitialized = false;
  bool _useMLModel = true;

  Future<void> initialize() async {
    try {
      await _modelLoader.loadModel();
      _isInitialized = true;
      print('AI Service initialized with ML model');
    } catch (e) {
      print('ML model failed to load, falling back to basic similarity: $e');
      _useMLModel = false;
      _isInitialized = true;
    }
  }

  Future<double> calculateSimilarity(String spokenText, String targetPoint, [String? fullScript]) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_useMLModel && _modelLoader.isModelLoaded) {
      return await _calculateMLSimilarity(spokenText, targetPoint, fullScript);
    } else {
      return _calculateBasicSimilarity(spokenText, targetPoint, fullScript);
    }
  }

  Future<double> _calculateMLSimilarity(String spokenText, String targetPoint, String? fullScript) async {
    try {
      // Use actual ML model for semantic similarity
      final similarity = await _modelLoader.calculateSimilarity(spokenText, targetPoint);
      
      // If we have full script, also check contextual relevance
      if (fullScript != null) {
        final contextSimilarity = await _modelLoader.calculateSimilarity(spokenText, fullScript);
        // Combine similarities with weights
        return (similarity * 0.7 + contextSimilarity * 0.3).clamp(0.0, 1.0);
      }
      
      return similarity.clamp(0.0, 1.0);
    } catch (e) {
      print('ML similarity calculation failed: $e');
      return _calculateBasicSimilarity(spokenText, targetPoint, fullScript);
    }
  }

  double _calculateBasicSimilarity(String spokenText, String targetPoint, String? fullScript) {
    if (fullScript != null) {
      return _calculateSemanticSimilarity(spokenText, targetPoint, fullScript);
    }
    
    final words1 = spokenText.toLowerCase().split(' ');
    final words2 = targetPoint.toLowerCase().split(' ');
    
    int commonWords = 0;
    for (String word in words1) {
      if (words2.contains(word) && word.length > 3) {
        commonWords++;
      }
    }
    
    final maxWords = words1.length > words2.length ? words1.length : words2.length;
    return maxWords > 0 ? (commonWords / maxWords).clamp(0.0, 1.0) : 0.0;
  }

  double _calculateSemanticSimilarity(String spokenText, String targetPoint, String fullScript) {
    final spokenWords = _extractKeywords(spokenText);
    final targetWords = _extractKeywords(targetPoint);
    final scriptWords = _extractKeywords(fullScript);
    
    double semanticScore = 0.0;
    int matches = 0;
    
    for (String spokenWord in spokenWords) {
      for (String targetWord in targetWords) {
        if (_areSemanticallyRelated(spokenWord, targetWord, scriptWords)) {
          semanticScore += 0.3;
          matches++;
        }
      }
    }
    
    final contextScore = _getContextualRelevance(spokenText, fullScript);
    final finalScore = (semanticScore + contextScore) / 2;
    
    return finalScore.clamp(0.0, 1.0);
  }

  List<String> _extractKeywords(String text) {
    return text.toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .split(' ')
        .where((word) => word.length > 3 && !_isStopWord(word))
        .toList();
  }

  bool _areSemanticallyRelated(String word1, String word2, List<String> context) {
    if (word1 == word2) return true;
    if (word1.contains(word2) || word2.contains(word1)) return true;
    
    final synonyms = {
      'present': ['show', 'display', 'demonstrate'],
      'technology': ['tech', 'digital', 'innovation'],
      'future': ['tomorrow', 'upcoming', 'next'],
      'important': ['crucial', 'vital', 'key'],
    };
    
    for (var entry in synonyms.entries) {
      if ((entry.key == word1 && entry.value.contains(word2)) ||
          (entry.key == word2 && entry.value.contains(word1))) {
        return true;
      }
    }
    
    return false;
  }

  double _getContextualRelevance(String spokenText, String fullScript) {
    final spokenKeywords = _extractKeywords(spokenText);
    final scriptKeywords = _extractKeywords(fullScript);
    
    int relevantWords = 0;
    for (String word in spokenKeywords) {
      if (scriptKeywords.contains(word)) {
        relevantWords++;
      }
    }
    
    return spokenKeywords.isNotEmpty ? relevantWords / spokenKeywords.length : 0.0;
  }

  bool _isStopWord(String word) {
    const stopWords = ['the', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for', 'of', 'with', 'by', 'is', 'are', 'was', 'were', 'be', 'been', 'have', 'has', 'had', 'do', 'does', 'did', 'will', 'would', 'could', 'should', 'may', 'might', 'must', 'can', 'this', 'that', 'these', 'those'];
    return stopWords.contains(word.toLowerCase());
  }



  // Performance metrics
  double get averageInferenceTime => _modelLoader.averageInferenceTime;
  int get totalInferences => _modelLoader.totalInferences;
  bool get isUsingMLModel => _useMLModel && _modelLoader.isModelLoaded;

  void dispose() {
    _modelLoader.dispose();
    _isInitialized = false;
  }
}