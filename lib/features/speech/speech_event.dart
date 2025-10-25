part of 'speech_bloc.dart';

abstract class SpeechEvent extends Equatable {
  const SpeechEvent();
  
  @override
  List<Object> get props => [];
}

class StartListening extends SpeechEvent {
  final List<String> outlinePoints;
  final String? fullScript;
  
  const StartListening(this.outlinePoints, [this.fullScript]);
  
  @override
  List<Object> get props => [outlinePoints, fullScript ?? ''];
}

class StopListening extends SpeechEvent {}

class SpeechRecognized extends SpeechEvent {
  final String text;
  
  const SpeechRecognized(this.text);
  
  @override
  List<Object> get props => [text];
}

class SpeechErrorOccurred extends SpeechEvent {
  final String error;
  
  const SpeechErrorOccurred(this.error);
  
  @override
  List<Object> get props => [error];
}