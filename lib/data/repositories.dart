// Data repositories for managing app data and persistence

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

// Abstract base class for repositories
abstract class BaseRepository<T> {
  Future<void> save(String id, T item);
  Future<T?> get(String id);
  Future<List<T>> getAll();
  Future<void> delete(String id);
  Future<void> clear();
}

// Presentation Outline Repository
class OutlineRepository implements BaseRepository<PresentationOutline> {
  static const String _storageKey = 'confidant_outlines';
  final SharedPreferences _prefs;

  OutlineRepository(this._prefs);

  @override
  Future<void> save(String id, PresentationOutline outline) async {
    final outlines = await getAll();
    final existingIndex = outlines.indexWhere((o) => o.id == id);
    
    if (existingIndex >= 0) {
      outlines[existingIndex] = outline;
    } else {
      outlines.add(outline);
    }
    
    await _saveAll(outlines);
  }

  @override
  Future<PresentationOutline?> get(String id) async {
    final outlines = await getAll();
    try {
      return outlines.firstWhere((o) => o.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<PresentationOutline>> getAll() async {
    final jsonString = _prefs.getString(_storageKey);
    if (jsonString == null) return [];
    
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => PresentationOutline.fromJson(json)).toList();
    } catch (e) {
      print('Error loading outlines: $e');
      return [];
    }
  }

  @override
  Future<void> delete(String id) async {
    final outlines = await getAll();
    outlines.removeWhere((o) => o.id == id);
    await _saveAll(outlines);
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(_storageKey);
  }

  Future<void> _saveAll(List<PresentationOutline> outlines) async {
    final jsonList = outlines.map((o) => o.toJson()).toList();
    await _prefs.setString(_storageKey, json.encode(jsonList));
  }

  // Get recent outlines
  Future<List<PresentationOutline>> getRecent({int limit = 5}) async {
    final outlines = await getAll();
    outlines.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return outlines.take(limit).toList();
  }

  // Search outlines by title or content
  Future<List<PresentationOutline>> search(String query) async {
    if (query.isEmpty) return await getAll();
    
    final outlines = await getAll();
    final queryLower = query.toLowerCase();
    
    return outlines.where((outline) {
      return outline.title.toLowerCase().contains(queryLower) ||
          outline.points.any((point) => 
              point.content.toLowerCase().contains(queryLower));
    }).toList();
  }
}

// Session Repository
class SessionRepository implements BaseRepository<PresentationSession> {
  static const String _storageKey = 'confidant_sessions';
  final SharedPreferences _prefs;

  SessionRepository(this._prefs);

  @override
  Future<void> save(String id, PresentationSession session) async {
    final sessions = await getAll();
    final existingIndex = sessions.indexWhere((s) => s.id == id);
    
    if (existingIndex >= 0) {
      sessions[existingIndex] = session;
    } else {
      sessions.add(session);
    }
    
    await _saveAll(sessions);
  }

  @override
  Future<PresentationSession?> get(String id) async {
    final sessions = await getAll();
    try {
      return sessions.firstWhere((s) => s.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<PresentationSession>> getAll() async {
    final jsonString = _prefs.getString(_storageKey);
    if (jsonString == null) return [];
    
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => _sessionFromJson(json)).toList();
    } catch (e) {
      print('Error loading sessions: $e');
      return [];
    }
  }

  @override
  Future<void> delete(String id) async {
    final sessions = await getAll();
    sessions.removeWhere((s) => s.id == id);
    await _saveAll(sessions);
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(_storageKey);
  }

  Future<void> _saveAll(List<PresentationSession> sessions) async {
    final jsonList = sessions.map((s) => _sessionToJson(s)).toList();
    await _prefs.setString(_storageKey, json.encode(jsonList));
  }

  // Custom JSON conversion for sessions (due to complex event structure)
  Map<String, dynamic> _sessionToJson(PresentationSession session) {
    return {
      'id': session.id,
      'outline': session.outline.toJson(),
      'startedAt': session.startedAt.toIso8601String(),
      'endedAt': session.endedAt?.toIso8601String(),
      'events': session.events.map((e) => e.toJson()).toList(),
      'stats': {
        'totalPoints': session.stats.totalPoints,
        'pointsCompleted': session.stats.pointsCompleted,
        'hapticTriggers': session.stats.hapticTriggers,
        'lowSimilarityEvents': session.stats.lowSimilarityEvents,
        'averageSimilarity': session.stats.averageSimilarity,
        'totalSpeakingTime': session.stats.totalSpeakingTime.inMilliseconds,
      },
    };
  }

  PresentationSession _sessionFromJson(Map<String, dynamic> json) {
    final session = PresentationSession(
      id: json['id'],
      outline: PresentationOutline.fromJson(json['outline']),
      startedAt: DateTime.parse(json['startedAt']),
      endedAt: json['endedAt'] != null ? DateTime.parse(json['endedAt']) : null,
      events: (json['events'] as List)
          .map((e) => SessionEvent(
                type: EventType.values.firstWhere((et) => et.name == e['type']),
                message: e['message'],
                timestamp: DateTime.parse(e['timestamp']),
                metadata: Map<String, dynamic>.from(e['metadata'] ?? {}),
              ))
          .toList(),
    );
    
    // Restore stats
    final statsJson = json['stats'] as Map<String, dynamic>;
    session.stats
      ..totalPoints = statsJson['totalPoints'] ?? 0
      ..pointsCompleted = statsJson['pointsCompleted'] ?? 0
      ..hapticTriggers = statsJson['hapticTriggers'] ?? 0
      ..lowSimilarityEvents = statsJson['lowSimilarityEvents'] ?? 0
      ..averageSimilarity = statsJson['averageSimilarity'] ?? 0.0
      ..totalSpeakingTime = Duration(milliseconds: statsJson['totalSpeakingTime'] ?? 0);
    
    return session;
  }

  // Get active session (if any)
  Future<PresentationSession?> getActiveSession() async {
    final sessions = await getAll();
    try {
      return sessions.firstWhere((s) => s.isActive);
    } catch (e) {
      return null;
    }
  }

  // Get session statistics
  Future<SessionStats> getOverallStats() async {
    final sessions = await getAll();
    final completedSessions = sessions.where((s) => !s.isActive).toList();
    
    if (completedSessions.isEmpty) {
      return SessionStats();
    }
    
    return SessionStats(
      totalPoints: completedSessions.fold(0, (sum, s) => sum + s.stats.totalPoints),
      pointsCompleted: completedSessions.fold(0, (sum, s) => sum + s.stats.pointsCompleted),
      hapticTriggers: completedSessions.fold(0, (sum, s) => sum + s.stats.hapticTriggers),
      lowSimilarityEvents: completedSessions.fold(0, (sum, s) => sum + s.stats.lowSimilarityEvents),
      averageSimilarity: completedSessions.fold(0.0, (sum, s) => sum + s.stats.averageSimilarity) / completedSessions.length,
      totalSpeakingTime: Duration(
        milliseconds: completedSessions.fold(0, (sum, s) => sum + s.stats.totalSpeakingTime.inMilliseconds),
      ),
    );
  }
}

// Settings Repository
class SettingsRepository {
  static const String _storageKey = 'confidant_settings';
  final SharedPreferences _prefs;

  SettingsRepository(this._prefs);

  Future<AppSettings> getSettings() async {
    final jsonString = _prefs.getString(_storageKey);
    if (jsonString == null) {
      return AppSettings(); // Return default settings
    }
    
    try {
      final jsonMap = json.decode(jsonString) as Map<String, dynamic>;
      return AppSettings.fromJson(jsonMap);
    } catch (e) {
      print('Error loading settings: $e');
      return AppSettings();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    try {
      await _prefs.setString(_storageKey, json.encode(settings.toJson()));
    } catch (e) {
      print('Error saving settings: $e');
      throw Exception('Failed to save settings');
    }
  }

  Future<void> resetToDefaults() async {
    await _prefs.remove(_storageKey);
  }
}

// Device Repository
class DeviceRepository implements BaseRepository<WearableDevice> {
  static const String _storageKey = 'confidant_devices';
  final SharedPreferences _prefs;

  DeviceRepository(this._prefs);

  @override
  Future<void> save(String id, WearableDevice device) async {
    final devices = await getAll();
    final existingIndex = devices.indexWhere((d) => d.id == id);
    
    if (existingIndex >= 0) {
      devices[existingIndex] = device;
    } else {
      devices.add(device);
    }
    
    await _saveAll(devices);
  }

  @override
  Future<WearableDevice?> get(String id) async {
    final devices = await getAll();
    try {
      return devices.firstWhere((d) => d.id == id);
    } catch (e) {
      return null;
    }
  }

  @override
  Future<List<WearableDevice>> getAll() async {
    final jsonString = _prefs.getString(_storageKey);
    if (jsonString == null) return [];
    
    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      return jsonList.map((json) => _deviceFromJson(json)).toList();
    } catch (e) {
      print('Error loading devices: $e');
      return [];
    }
  }

  @override
  Future<void> delete(String id) async {
    final devices = await getAll();
    devices.removeWhere((d) => d.id == id);
    await _saveAll(devices);
  }

  @override
  Future<void> clear() async {
    await _prefs.remove(_storageKey);
  }

  Future<void> _saveAll(List<WearableDevice> devices) async {
    final jsonList = devices.map((d) => _deviceToJson(d)).toList();
    await _prefs.setString(_storageKey, json.encode(jsonList));
  }

  Map<String, dynamic> _deviceToJson(WearableDevice device) {
    return {
      'id': device.id,
      'name': device.name,
      'type': device.type.name,
      'isConnected': device.isConnected,
      'batteryLevel': device.batteryLevel,
      'capabilities': device.capabilities.map((c) => c.name).toList(),
    };
  }

  WearableDevice _deviceFromJson(Map<String, dynamic> json) {
    return WearableDevice(
      id: json['id'],
      name: json['name'],
      type: DeviceType.values.firstWhere((e) => e.name == json['type']),
      isConnected: json['isConnected'] ?? false,
      batteryLevel: json['batteryLevel'] ?? 100,
      capabilities: (json['capabilities'] as List)
          .map((c) => DeviceCapability.values.firstWhere((e) => e.name == c))
          .toList(),
    );
  }

  // Get connected devices
  Future<List<WearableDevice>> getConnectedDevices() async {
    final devices = await getAll();
    return devices.where((d) => d.isConnected).toList();
  }

  // Set device connection status
  Future<void> setDeviceConnection(String deviceId, bool isConnected) async {
    final device = await get(deviceId);
    if (device != null) {
      final updatedDevice = WearableDevice(
        id: device.id,
        name: device.name,
        type: device.type,
        isConnected: isConnected,
        batteryLevel: device.batteryLevel,
        capabilities: device.capabilities,
      );
      await save(deviceId, updatedDevice);
    }
  }
}

// Repository Provider
class RepositoryProvider {
  static late SharedPreferences _prefs;
  static late OutlineRepository _outlineRepository;
  static late SessionRepository _sessionRepository;
  static late SettingsRepository _settingsRepository;
  static late DeviceRepository _deviceRepository;

  static Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();
    _outlineRepository = OutlineRepository(_prefs);
    _sessionRepository = SessionRepository(_prefs);
    _settingsRepository = SettingsRepository(_prefs);
    _deviceRepository = DeviceRepository(_prefs);
  }

  static OutlineRepository get outlines => _outlineRepository;
  static SessionRepository get sessions => _sessionRepository;
  static SettingsRepository get settings => _settingsRepository;
  static DeviceRepository get devices => _deviceRepository;
}