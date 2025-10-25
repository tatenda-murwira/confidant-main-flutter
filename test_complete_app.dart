import 'dart:io';
import 'lib/features/ai/ai_service.dart';
import 'lib/features/analytics/performance_tracker.dart';

void main() async {
  print('🚀 Testing Complete Confidant App...\n');
  
  // Test 1: AI Service
  await testAIService();
  
  // Test 2: Performance Tracker
  await testPerformanceTracker();
  
  // Test 3: File Structure
  testFileStructure();
  
  print('\n🎉 Complete App Test Finished!');
}

Future<void> testAIService() async {
  print('🤖 Testing AI Service...');
  
  final aiService = AIService();
  
  try {
    await aiService.initialize();
    
    // Test similarity calculations
    final testCases = [
      {
        'text1': 'Today I want to discuss artificial intelligence and machine learning',
        'text2': 'Introduction to AI and ML technologies',
        'expected': 'high'
      },
      {
        'text1': 'The weather is beautiful today',
        'text2': 'Introduction to AI and ML technologies', 
        'expected': 'low'
      },
      {
        'text1': 'Let me present the key benefits of our new software platform',
        'text2': 'Presenting advantages of the software solution',
        'expected': 'high'
      }
    ];
    
    for (final testCase in testCases) {
      final similarity = await aiService.calculateSimilarity(
        testCase['text1'] as String,
        testCase['text2'] as String,
      );
      
      final expected = testCase['expected'] as String;
      final isCorrect = (expected == 'high' && similarity > 0.3) || 
                       (expected == 'low' && similarity < 0.3);
      
      print('   ${isCorrect ? "✅" : "❌"} Similarity: ${(similarity * 100).toStringAsFixed(1)}% (Expected: $expected)');
    }
    
    print('   📊 Using ML Model: ${aiService.isUsingMLModel}');
    print('   ⚡ Avg Inference Time: ${aiService.averageInferenceTime.toStringAsFixed(1)}ms');
    print('   🔢 Total Inferences: ${aiService.totalInferences}');
    
  } catch (e) {
    print('   ❌ AI Service test failed: $e');
  } finally {
    aiService.dispose();
  }
}

Future<void> testPerformanceTracker() async {
  print('\n📊 Testing Performance Tracker...');
  
  final tracker = PerformanceTracker();
  
  try {
    // Simulate a practice session
    tracker.startSession();
    
    // Simulate speech recognition and scoring
    tracker.recordSpeech('Hello everyone, today I want to talk about technology');
    tracker.recordSimilarity(0.8, 'Introduction to technology');
    
    tracker.recordSpeech('Technology has changed our lives significantly');
    tracker.recordSimilarity(0.6, 'Impact of technology');
    
    tracker.recordSpeech('In conclusion, we must embrace technological advancement');
    tracker.recordSimilarity(0.9, 'Conclusion about technology');
    
    await tracker.endSession();
    
    print('   ✅ Session completed successfully');
    print('   📈 Points completed: ${tracker.pointsCompleted}');
    print('   🎯 Average similarity: ${(tracker.averageSimilarity * 100).toStringAsFixed(1)}%');
    print('   🏆 Performance level: ${tracker.performanceLevel}');
    print('   💬 Words per minute: ${tracker.wordsPerMinute.toStringAsFixed(0)}');
    
    // Test session history
    final sessions = await tracker.getSessions();
    print('   📚 Total sessions in history: ${sessions.length}');
    
  } catch (e) {
    print('   ❌ Performance Tracker test failed: $e');
  }
}

void testFileStructure() {
  print('\n📁 Testing File Structure...');
  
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
  
  // Check model file size
  final modelFile = File('assets/models/sentence_bert.tflite');
  if (modelFile.existsSync()) {
    final sizeKB = (modelFile.lengthSync() / 1024).toStringAsFixed(1);
    print('   📦 Model file size: ${sizeKB}KB');
  }
  
  // Check vocabulary
  final vocabFile = File('assets/models/vocab.txt');
  if (vocabFile.existsSync()) {
    final content = vocabFile.readAsStringSync();
    final vocabSize = content.split('\n').where((line) => line.trim().isNotEmpty).length;
    print('   📖 Vocabulary size: $vocabSize tokens');
  }
}