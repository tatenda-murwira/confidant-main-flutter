import 'dart:convert';
import 'package:http/http.dart' as http;

class GemmaService {
  static const String _baseUrl = 'https://generativelanguage.googleapis.com/v1beta';
  static const String _apiKey = 'AIzaSyDummy_Key_For_Demo'; // Demo key - replace with real key
  bool _isInitialized = false;
  bool _useOfflineMode = true; // Default to offline for demo

  Future<void> initialize() async {
    await Future.delayed(const Duration(milliseconds: 300));
    _isInitialized = true;
  }

  Future<List<String>> extractKeyPoints(String script) async {
    if (!_isInitialized) await initialize();

    // Use offline mode for demo or when API fails
    if (_useOfflineMode) {
      print('📱 Using offline AI extraction...');
      return _intelligentLocalExtraction(script);
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-pro:generateContent?key=$_apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [{
            'parts': [{
              'text': '''Extract 5-6 main talking points from this presentation script. 
              Return only the key points as a numbered list:
              
              $script'''
            }]
          }],
          'generationConfig': {
            'temperature': 0.3,
            'maxOutputTokens': 200,
          }
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates'][0]['content']['parts'][0]['text'];
        return _parseKeyPoints(text);
      }
    } catch (e) {
      print('🔄 API unavailable, using offline extraction: $e');
      _useOfflineMode = true;
    }

    return _intelligentLocalExtraction(script);
  }

  Future<double> calculateSemanticSimilarity(String spokenText, String targetPoint, String? fullScript) async {
    if (!_isInitialized) await initialize();

    // Always use local similarity for reliability
    return _enhancedLocalSimilarity(spokenText, targetPoint);
  }

  Future<String> generateTalkingPointCue(String currentPoint, String? fullScript) async {
    if (!_isInitialized) await initialize();

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/models/gemini-pro:generateContent'),
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': _apiKey,
        },
        body: jsonEncode({
          'contents': [{
            'parts': [{
              'text': '''Generate a helpful talking point cue for: "$currentPoint"
              
              Context: ${fullScript ?? 'No additional context'}
              
              Return a short, actionable phrase (max 10 words):'''
            }]
          }],
          'generationConfig': {
            'temperature': 0.4,
            'maxOutputTokens': 30,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['candidates'][0]['content']['parts'][0]['text'].trim();
      }
    } catch (e) {
      print('Gemma cue generation failed: $e');
    }

    return 'Focus on: $currentPoint';
  }

  List<String> _parseKeyPoints(String text) {
    final lines = text.split('\n');
    final points = <String>[];
    
    for (String line in lines) {
      final cleaned = line.trim().replaceAll(RegExp(r'^\d+\.?\s*'), '');
      if (cleaned.isNotEmpty && cleaned.length > 10) {
        points.add(cleaned);
      }
    }
    
    return points.take(6).toList();
  }

  List<String> _intelligentLocalExtraction(String script) {
    final sentences = script.split(RegExp(r'[.!?]+'));
    final points = <String>[];
    
    // Look for key indicators
    final keyPhrases = ['first', 'second', 'third', 'next', 'finally', 'in conclusion', 'moreover', 'furthermore', 'however', 'therefore'];
    
    for (String sentence in sentences) {
      final cleaned = sentence.trim();
      if (cleaned.length > 30) {
        // Prioritize sentences with key phrases or that start paragraphs
        final hasKeyPhrase = keyPhrases.any((phrase) => cleaned.toLowerCase().contains(phrase));
        final isLongEnough = cleaned.split(' ').length >= 8;
        
        if (hasKeyPhrase || isLongEnough) {
          final words = cleaned.split(' ');
          final point = words.take(12).join(' ');
          if (point.length > 20) {
            points.add(point);
          }
        }
      }
    }
    
    // If not enough points found, use paragraph-based extraction
    if (points.length < 3) {
      final paragraphs = script.split(RegExp(r'\n\s*\n'));
      for (String paragraph in paragraphs) {
        if (paragraph.trim().length > 50) {
          final firstSentence = paragraph.split(RegExp(r'[.!?]')).first.trim();
          if (firstSentence.length > 20) {
            points.add(firstSentence.split(' ').take(10).join(' '));
          }
        }
      }
    }
    
    return points.take(6).toList();
  }
  
  List<String> _localExtraction(String script) {
    return _intelligentLocalExtraction(script);
  }

  double _enhancedLocalSimilarity(String text1, String text2) {
    final words1 = text1.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    final words2 = text2.toLowerCase().replaceAll(RegExp(r'[^\w\s]'), '').split(' ');
    
    // Remove common stop words
    final stopWords = {'the', 'a', 'an', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for', 'of', 'with', 'by', 'is', 'are', 'was', 'were', 'be', 'been', 'have', 'has', 'had', 'do', 'does', 'did', 'will', 'would', 'could', 'should'};
    
    final filteredWords1 = words1.where((w) => w.length > 2 && !stopWords.contains(w)).toList();
    final filteredWords2 = words2.where((w) => w.length > 2 && !stopWords.contains(w)).toList();
    
    if (filteredWords1.isEmpty || filteredWords2.isEmpty) return 0.0;
    
    int exactMatches = 0;
    int partialMatches = 0;
    
    for (String word1 in filteredWords1) {
      for (String word2 in filteredWords2) {
        if (word1 == word2) {
          exactMatches++;
        } else if (word1.length > 4 && word2.length > 4) {
          // Check for partial matches (similar words)
          if (word1.contains(word2.substring(0, word2.length ~/ 2)) || 
              word2.contains(word1.substring(0, word1.length ~/ 2))) {
            partialMatches++;
          }
        }
      }
    }
    
    final totalWords = (filteredWords1.length + filteredWords2.length) / 2;
    final score = (exactMatches * 1.0 + partialMatches * 0.5) / totalWords;
    
    return score.clamp(0.0, 1.0);
  }
  
  double _localSimilarity(String text1, String text2) {
    return _enhancedLocalSimilarity(text1, text2);
  }

  void dispose() {
    _isInitialized = false;
  }
}