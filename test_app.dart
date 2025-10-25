import 'package:flutter/material.dart';
import 'lib/features/ai/ai_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  print('🚀 Testing AI Service...');
  
  final aiService = AIService();
  
  try {
    await aiService.initialize();
    
    // Test basic similarity
    final similarity1 = await aiService.calculateSimilarity(
      "Hello everyone, today I want to talk about artificial intelligence",
      "Introduction to AI and machine learning"
    );
    
    final similarity2 = await aiService.calculateSimilarity(
      "The weather is nice today",
      "Introduction to AI and machine learning"
    );
    
    print('✅ AI Service Test Results:');
    print('   Related text similarity: ${(similarity1 * 100).toStringAsFixed(1)}%');
    print('   Unrelated text similarity: ${(similarity2 * 100).toStringAsFixed(1)}%');
    print('   Using ML Model: ${aiService.isUsingMLModel}');
    print('   Average inference time: ${aiService.averageInferenceTime.toStringAsFixed(1)}ms');
    print('   Total inferences: ${aiService.totalInferences}');
    
    if (similarity1 > similarity2) {
      print('🎉 AI is working correctly - related text has higher similarity!');
    } else {
      print('⚠️  AI may need tuning - similarity scores seem inverted');
    }
    
  } catch (e) {
    print('❌ AI Service test failed: $e');
  } finally {
    aiService.dispose();
  }
}