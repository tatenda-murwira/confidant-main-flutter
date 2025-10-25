part of 'speech_bloc.dart';

abstract class SpeechState extends Equatable {
  const SpeechState();
  
  @override
  List<Object> get props => [];
}

class SpeechInitial extends SpeechState {}

class SpeechLoading extends SpeechState {}

class SpeechListening extends SpeechState {
  final double currentSimilarity;
  final int currentPointIndex;
  final String? talkingPointCue;
  
  const SpeechListening(this.currentSimilarity, this.currentPointIndex, [this.talkingPointCue]);
  
  @override
  List<Object> get props => [currentSimilarity, currentPointIndex, talkingPointCue ?? ''];
}

class SpeechError extends SpeechState {
  final String message;
  
  const SpeechError(this.message);
  
  @override
  List<Object> get props => [message];
}