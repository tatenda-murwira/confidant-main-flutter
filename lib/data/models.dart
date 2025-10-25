// Core data models for the Confidant application

// Presentation Outline Model
class PresentationOutline {
  final String id;
  final String title;
  final DateTime createdAt;
  final List<OutlinePoint> points;
  final PresentationConfig config;

  PresentationOutline({
    required this.id,
    required this.title,
    required this.points,
    required this.config,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  // Convert to JSON for storage
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'points': points.map((point) => point.toJson()).toList(),
      'config': config.toJson(),
    };
  }

  // Create from JSON
  factory PresentationOutline.fromJson(Map<String, dynamic> json) {
    return PresentationOutline(
      id: json['id'],
      title: json['title'],
      createdAt: DateTime.parse(json['createdAt']),
      points: (json['points'] as List)
          .map((point) => OutlinePoint.fromJson(point))
          .toList(),
      config: PresentationConfig.fromJson(json['config']),
    );
  }

  // Get current point by index
  OutlinePoint? getPoint(int index) {
    if (index >= 0 && index < points.length) {
      return points[index];
    }
    return null;
  }

  // Get total duration estimate
  Duration get estimatedDuration {
    final totalSeconds = points.fold(0, (sum, point) => sum + point.estimatedSeconds);
    return Duration(seconds: totalSeconds);
  }
}

// Individual Outline Point
class OutlinePoint {
  final String id;
  final String content;
  final String? notes;
  final int estimatedSeconds;
  final double importance; // 0.0 to 1.0
  final List<String> keywords;

  OutlinePoint({
    required this.id,
    required this.content,
    this.notes,
    this.estimatedSeconds = 60,
    this.importance = 0.5,
    this.keywords = const [],
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'content': content,
      'notes': notes,
      'estimatedSeconds': estimatedSeconds,
      'importance': importance,
      'keywords': keywords,
    };
  }

  factory OutlinePoint.fromJson(Map<String, dynamic> json) {
    return OutlinePoint(
      id: json['id'],
      content: json['content'],
      notes: json['notes'],
      estimatedSeconds: json['estimatedSeconds'] ?? 60,
      importance: json['importance'] ?? 0.5,
      keywords: List<String>.from(json['keywords'] ?? []),
    );
  }

  // Check if this point contains specific keywords
  bool containsKeywords(List<String> searchKeywords) {
    final contentLower = content.toLowerCase();
    return searchKeywords.any((keyword) => contentLower.contains(keyword.toLowerCase()));
  }
}

// Presentation Configuration
class PresentationConfig {
  final double similarityThreshold; // 0.0 to 1.0
  final HapticIntensity hapticIntensity;
  final bool autoAdvance;
  final bool enableVoiceFeedback;
  final Duration checkInterval;

  PresentationConfig({
    this.similarityThreshold = 0.3,
    this.hapticIntensity = HapticIntensity.medium,
    this.autoAdvance = true,
    this.enableVoiceFeedback = false,
    this.checkInterval = const Duration(seconds: 2),
  });

  Map<String, dynamic> toJson() {
    return {
      'similarityThreshold': similarityThreshold,
      'hapticIntensity': hapticIntensity.name,
      'autoAdvance': autoAdvance,
      'enableVoiceFeedback': enableVoiceFeedback,
      'checkInterval': checkInterval.inMilliseconds,
    };
  }

  factory PresentationConfig.fromJson(Map<String, dynamic> json) {
    return PresentationConfig(
      similarityThreshold: json['similarityThreshold'] ?? 0.3,
      hapticIntensity: HapticIntensity.values.firstWhere(
        (e) => e.name == json['hapticIntensity'],
        orElse: () => HapticIntensity.medium,
      ),
      autoAdvance: json['autoAdvance'] ?? true,
      enableVoiceFeedback: json['enableVoiceFeedback'] ?? false,
      checkInterval: Duration(milliseconds: json['checkInterval'] ?? 2000),
    );
  }
}

// Haptic Intensity Levels
enum HapticIntensity {
  low,
  medium,
  high,
  custom,
}

// Speech Recognition Result
class SpeechResult {
  final String text;
  final bool isFinal;
  final double confidence;
  final DateTime timestamp;

  SpeechResult({
    required this.text,
    required this.isFinal,
    required this.confidence,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  // Check if result is meaningful (not just filler words)
  bool get isMeaningful {
    if (text.length < 3) return false;
    
    final fillerWords = ['um', 'uh', 'ah', 'er', 'like', 'you know'];
    final cleanText = text.toLowerCase().trim();
    
    // Check if it's mostly filler words
    final words = cleanText.split(' ');
    final fillerCount = words.where((word) => fillerWords.contains(word)).length;
    
    return fillerCount < words.length / 2;
  }
}

// AI Analysis Result
class AIAnalysis {
  final String inputText;
  final OutlinePoint targetPoint;
  final double similarityScore;
  final List<String> matchedKeywords;
  final bool isOnTrack;
  final DateTime analyzedAt;

  AIAnalysis({
    required this.inputText,
    required this.targetPoint,
    required this.similarityScore,
    required this.matchedKeywords,
    DateTime? analyzedAt,
  })  : isOnTrack = similarityScore > 0.3,
        analyzedAt = analyzedAt ?? DateTime.now();

  // Get suggested action based on analysis
  SuggestedAction get suggestedAction {
    if (similarityScore > 0.8) {
      return SuggestedAction.advance;
    } else if (similarityScore > 0.5) {
      return SuggestedAction.continuePresenting;
    } else if (similarityScore > 0.3) {
      return SuggestedAction.gentleNudge;
    } else {
      return SuggestedAction.strongNudge;
    }
  }

  // Get confidence level
  ConfidenceLevel get confidenceLevel {
    if (similarityScore > 0.7) return ConfidenceLevel.high;
    if (similarityScore > 0.4) return ConfidenceLevel.medium;
    return ConfidenceLevel.low;
  }
}

// Suggested Actions
enum SuggestedAction {
  advance,        // Move to next point
  continuePresenting,       // Keep on current point
  gentleNudge,    // Subtle reminder
  strongNudge,    // Clear guidance needed
  pause,          // Speaker is stuck
}

// Confidence Levels
enum ConfidenceLevel {
  low,
  medium,
  high,
}

// Wearable Device Information
class WearableDevice {
  final String id;
  final String name;
  final DeviceType type;
  final bool isConnected;
  final int batteryLevel;
  final List<DeviceCapability> capabilities;

  WearableDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.isConnected,
    this.batteryLevel = 100,
    this.capabilities = const [],
  });

  bool get supportsHaptics => capabilities.contains(DeviceCapability.haptics);
  bool get supportsAudio => capabilities.contains(DeviceCapability.audio);
  bool get supportsDisplay => capabilities.contains(DeviceCapability.display);
}

// Device Types
enum DeviceType {
  smartwatch,
  earpiece,
  glasses,
  other,
}

// Device Capabilities
enum DeviceCapability {
  haptics,
  audio,
  display,
  sensors,
  voiceInput,
}

// Presentation Session
class PresentationSession {
  final String id;
  final PresentationOutline outline;
  final DateTime startedAt;
  DateTime? endedAt;
  final List<SessionEvent> events;
  final SessionStats stats;

  PresentationSession({
    required this.id,
    required this.outline,
    required this.startedAt,
    this.endedAt,
    List<SessionEvent>? events,
  })  : events = events ?? [],
        stats = SessionStats();

  bool get isActive => endedAt == null;

  Duration get duration {
    final end = endedAt ?? DateTime.now();
    return end.difference(startedAt);
  }

  void addEvent(SessionEvent event) {
    events.add(event);
    stats.updateWithEvent(event);
  }

  void endSession() {
    endedAt = DateTime.now();
  }
}

// Session Events
class SessionEvent {
  final EventType type;
  final String message;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  SessionEvent({
    required this.type,
    required this.message,
    DateTime? timestamp,
    this.metadata = const {},
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'type': type.name,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'metadata': metadata,
    };
  }
}

// Event Types
enum EventType {
  sessionStarted,
  sessionEnded,
  pointAdvanced,
  hapticTriggered,
  similarityLow,
  similarityHigh,
  deviceConnected,
  deviceDisconnected,
  errorOccurred,
}

// Session Statistics
class SessionStats {
  int totalPoints;
  int pointsCompleted;
  int hapticTriggers;
  int lowSimilarityEvents;
  double averageSimilarity;
  Duration totalSpeakingTime;

  SessionStats({
    this.totalPoints = 0,
    this.pointsCompleted = 0,
    this.hapticTriggers = 0,
    this.lowSimilarityEvents = 0,
    this.averageSimilarity = 0.0,
    this.totalSpeakingTime = Duration.zero,
  });

  void updateWithEvent(SessionEvent event) {
    switch (event.type) {
      case EventType.pointAdvanced:
        pointsCompleted++;
        break;
      case EventType.hapticTriggered:
        hapticTriggers++;
        break;
      case EventType.similarityLow:
        lowSimilarityEvents++;
        break;
      case EventType.sessionStarted:
        totalPoints = event.metadata['totalPoints'] ?? 0;
        break;
      case EventType.sessionEnded:
        // Handle session end
        break;
      case EventType.deviceConnected:
      case EventType.deviceDisconnected:
      case EventType.errorOccurred:
      case EventType.similarityHigh:
        // Handle other events
        break;
    }
  }

  double get completionRate {
    return totalPoints > 0 ? pointsCompleted / totalPoints : 0.0;
  }

  double get confidenceScore {
    final baseScore = 1.0 - (lowSimilarityEvents / (totalPoints + 1));
    return (baseScore * averageSimilarity).clamp(0.0, 1.0);
  }
}

// App Settings
class AppSettings {
  final bool autoConnectDevices;
  final bool saveSessionHistory;
  final bool enableAnalytics;
  final String themeMode;
  final String languageCode;
  final double minimumSimilarityThreshold;

  AppSettings({
    this.autoConnectDevices = true,
    this.saveSessionHistory = true,
    this.enableAnalytics = false,
    this.themeMode = 'system',
    this.languageCode = 'en',
    this.minimumSimilarityThreshold = 0.3,
  });

  Map<String, dynamic> toJson() {
    return {
      'autoConnectDevices': autoConnectDevices,
      'saveSessionHistory': saveSessionHistory,
      'enableAnalytics': enableAnalytics,
      'themeMode': themeMode,
      'languageCode': languageCode,
      'minimumSimilarityThreshold': minimumSimilarityThreshold,
    };
  }

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    return AppSettings(
      autoConnectDevices: json['autoConnectDevices'] ?? true,
      saveSessionHistory: json['saveSessionHistory'] ?? true,
      enableAnalytics: json['enableAnalytics'] ?? false,
      themeMode: json['themeMode'] ?? 'system',
      languageCode: json['languageCode'] ?? 'en',
      minimumSimilarityThreshold: json['minimumSimilarityThreshold'] ?? 0.3,
    );
  }

  AppSettings copyWith({
    bool? autoConnectDevices,
    bool? saveSessionHistory,
    bool? enableAnalytics,
    String? themeMode,
    String? languageCode,
    double? minimumSimilarityThreshold,
  }) {
    return AppSettings(
      autoConnectDevices: autoConnectDevices ?? this.autoConnectDevices,
      saveSessionHistory: saveSessionHistory ?? this.saveSessionHistory,
      enableAnalytics: enableAnalytics ?? this.enableAnalytics,
      themeMode: themeMode ?? this.themeMode,
      languageCode: languageCode ?? this.languageCode,
      minimumSimilarityThreshold: minimumSimilarityThreshold ?? this.minimumSimilarityThreshold,
    );
  }
}