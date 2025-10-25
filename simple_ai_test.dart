import 'dart:io';

// Simple test without Flutter dependencies
void main() async {
  print('🚀 Testing AI Components...');
  
  // Test 1: Basic text similarity (without ML model)
  print('\n📝 Test 1: Basic Text Similarity');
  final similarity1 = calculateBasicSimilarity(
    "Hello everyone, today I want to talk about artificial intelligence",
    "Introduction to AI and machine learning"
  );
  
  final similarity2 = calculateBasicSimilarity(
    "The weather is nice today",
    "Introduction to AI and machine learning"
  );
  
  print('   Related text similarity: ${(similarity1 * 100).toStringAsFixed(1)}%');
  print('   Unrelated text similarity: ${(similarity2 * 100).toStringAsFixed(1)}%');
  
  if (similarity1 > similarity2) {
    print('   ✅ Basic similarity working correctly!');
  } else {
    print('   ⚠️  Basic similarity may need tuning');
  }
  
  // Test 2: Check if model file exists
  print('\n📁 Test 2: Model File Check');
  final modelFile = File('assets/models/sentence_bert.tflite');
  final vocabFile = File('assets/models/vocab.txt');
  
  print('   Model file exists: ${modelFile.existsSync()}');
  print('   Vocab file exists: ${vocabFile.existsSync()}');
  
  if (vocabFile.existsSync()) {
    final vocabContent = await vocabFile.readAsString();
    final vocabLines = vocabContent.split('\n').where((line) => line.trim().isNotEmpty).length;
    print('   Vocabulary size: $vocabLines tokens');
  }
  
  // Test 3: Text preprocessing
  print('\n🔧 Test 3: Text Preprocessing');
  final testText = "Hello, World! This is a TEST with 123 numbers.";
  final cleanedText = cleanText(testText);
  final keywords = extractKeywords(cleanedText);
  
  print('   Original: "$testText"');
  print('   Cleaned: "$cleanedText"');
  print('   Keywords: $keywords');
  
  print('\n🎉 AI Component Tests Complete!');
}

double calculateBasicSimilarity(String text1, String text2) {
  final keywords1 = extractKeywords(cleanText(text1));
  final keywords2 = extractKeywords(cleanText(text2));
  
  if (keywords1.isEmpty || keywords2.isEmpty) return 0.0;
  
  int commonWords = 0;
  for (String word in keywords1) {
    if (keywords2.contains(word)) {
      commonWords++;
    }
  }
  
  // Use Jaccard similarity: intersection / union
  final union = (keywords1.toSet()..addAll(keywords2)).length;
  return union > 0 ? (commonWords / union).clamp(0.0, 1.0) : 0.0;
}

String cleanText(String text) {
  return text
      .toLowerCase()
      .replaceAll(RegExp(r'[^\w\s]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

List<String> extractKeywords(String text) {
  const stopWords = ['the', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for', 'of', 'with', 'by', 'is', 'are', 'was', 'were', 'this', 'that'];
  
  return text
      .split(' ')
      .where((word) => word.length > 3 && !stopWords.contains(word))
      .toList();
}