import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/notification_models.dart';

class NotificationRepository {
  NotificationRepository(this._apiClient, this._preferences);

  static const String _soundModeKeyPrefix = 'notification_sound_mode_';

  final ApiClient _apiClient;
  final SharedPreferences _preferences;
  int? _activeUserId;

  void activateSession(int userId) {
    if (userId > 0) _activeUserId = userId;
  }

  Future<NotificationPage> getNotifications({
    int? after,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.notifications,
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        'limit': limit.clamp(1, 50),
      },
    );
    return NotificationPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<ReadNotificationResult> markAsRead(int notificationId) async {
    final response = await _apiClient.post(
      ApiPaths.readNotification(notificationId),
    );
    return ReadNotificationResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> markAllAsRead() async {
    final response = await _apiClient.post(ApiPaths.readAllNotifications);
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> syncFirebaseInstallation(String fid) async {
    final normalizedFid = fid.trim();
    if (normalizedFid.isEmpty) return;
    final response = await _apiClient.post(
      ApiPaths.syncFirebaseInstallation,
      data: <String, dynamic>{'fid': normalizedFid},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> unregisterFirebaseInstallation(String fid) async {
    final normalizedFid = fid.trim();
    if (normalizedFid.isEmpty) return;
    final response = await _apiClient.post(
      ApiPaths.unregisterFirebaseInstallation,
      data: <String, dynamic>{'fid': normalizedFid},
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  NotificationSoundMode getLocalSoundMode(int userId) {
    return NotificationSoundModeValue.parse(
      _preferences.getString(_soundModeKey(userId)),
    );
  }

  Future<PushSettings> getPushSettings({required int userId}) async {
    _activeUserId = userId;
    final response = await _apiClient.get(ApiPaths.pushSettings);
    final storedMode = NotificationSoundModeValue.parse(
      _preferences.getString(_soundModeKey(userId)),
    );
    return PushSettings.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
      localSoundMode: storedMode,
    );
  }

  Future<PushSettings> updatePushSettings({
    required int userId,
    required PushSettings settings,
  }) async {
    _activeUserId = userId;
    final response = await _apiClient.put(
      ApiPaths.pushSettings,
      data: settings.toRequestJson(),
    );
    await _preferences.setString(
      _soundModeKey(userId),
      settings.soundMode.storageValue,
    );
    return PushSettings.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
      localSoundMode: settings.soundMode,
    );
  }

  Future<void> clearSession() async {
    final userId = _activeUserId;
    _activeUserId = null;
    if (userId != null) {
      await _preferences.remove(_soundModeKey(userId));
    }
  }

  static String _soundModeKey(int userId) => '$_soundModeKeyPrefix$userId';
}
