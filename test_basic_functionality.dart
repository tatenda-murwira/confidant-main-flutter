import 'dart:io';

void main() async {
  print('🚀 Testing Basic Confidant Functionality...\n');
  
  // Test 1: File Structure
  testFileStructure();
  
  // Test 2: Basic Text Processing
  testTextProcessing();
  
  // Test 3: Model Files
  testModelFiles();
  
  print('\n🎉 Basic Functionality Test Complete!');
}

void testFileStructure() {
  print('📁 Testing File Structure...');
  
  final requiredFiles = [
    'lib/features/ai/ai_service.dart',
    'lib/features/ai/model_loader.dart',
    'lib/features/speech/speech_service.dart',
    'lib/features/speech/speech_bloc.dart',
    'lib/features/audio/audio_coach_service.dart',
    'lib/features/wearable/wearable_service.dart',
    'lib/features/analytics/performance_tracker.dart',
    'lib/screens/home_screen.dart',
    'lib/screens/script_upload_screen.dart',
    'lib/screens/presentation_screen.dart',
    'lib/screens/analytics_screen.dart',
    'assets/models/sentence_bert.tflite',
    'assets/models/vocab.txt',
  ];
  
  int foundFiles = 0;
  
  for (final filePath in requiredFiles) {
    final file = File(filePath);
    if (file.existsSync()) {
      foundFiles++;
      print('   ✅ $filePath');
    } else {
      print('   ❌ $filePath (missing)');
    }
  }
  
  print('   📊 Files found: $foundFiles/${requiredFiles.length}');
  
  if (foundFiles == requiredFiles.length) {
    print('   🎉 All required files present!');
  } else {
    print('   ⚠️  Some files are missing');
  }
}

void testTextProcessing() {
  print('\n🔧 Testing Text Processing...');
  
  // Test basic similarity
  final similarity1 = calculateBasicSimilarity(
    "Today I want to discuss artificial intelligence and machine learning",
    "Introduction to AI and ML technologies"
  );
  
  final similarity2 = calculateBasicSimilarity(
    "The weather is beautiful today",
    "Introduction to AI and ML technologies"
  );
  
  print('   Related text similarity: ${(similarity1 * 100).toStringAsFixed(1)}%');
  print('   Unrelated text similarity: ${(similarity2 * 100).toStringAsFixed(1)}%');
  
  if (similarity1 > similarity2) {
    print('   ✅ Text similarity working correctly!');
  } else {
    print('   ⚠️  Text similarity may need adjustment');
  }
  
  // Test text cleaning
  final testText = "Hello, World! This is a TEST with 123 numbers.";
  final cleanedText = cleanText(testText);
  final keywords = extractKeywords(cleanedText);
  
  print('   Original: "$testText"');
  print('   Cleaned: "$cleanedText"');
  print('   Keywords: $keywords');
  
  if (keywords.isNotEmpty) {
    print('   ✅ Text processing working!');
  }
}

void testModelFiles() {
  print('\n📦 Testing Model Files...');
  
  final modelFile = File('assets/models/sentence_bert.tflite');
  final vocabFile = File('assets/models/vocab.txt');
  
  if (modelFile.existsSync()) {
    final sizeKB = (modelFile.lengthSync() / 1024).toStringAsFixed(1);
    print('   ✅ Model file exists: ${sizeKB}KB');
  } else {
    print('   ❌ Model file missing');
  }
  
  if (vocabFile.existsSync()) {
    final content = vocabFile.readAsStringSync();
    final vocabSize = content.split('\n').where((line) => line.trim().isNotEmpty).length;
    print('   ✅ Vocabulary file exists: $vocabSize tokens');
  } else {
    print('   ❌ Vocabulary file missing');
  }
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