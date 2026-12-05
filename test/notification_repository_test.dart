import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:socialnetwork/core/constants/api_client.dart';
import 'package:socialnetwork/core/constants/api_paths.dart';
import 'package:socialnetwork/core/utilities/token_storage.dart';
import 'package:socialnetwork/modules/notification/model/notification_models.dart';
import 'package:socialnetwork/modules/notification/repository/notification_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeApiClient apiClient;
  late SharedPreferences preferences;
  late NotificationRepository repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues(
      <String, Object>{'notification_sound_mode_12': 'VOICE'},
    );
    preferences = await SharedPreferences.getInstance();
    apiClient = _FakeApiClient(
      TokenStorage(const FlutterSecureStorage()),
    );
    repository = NotificationRepository(apiClient, preferences);
  });

  tearDown(() => apiClient.close());

  test('uses notification endpoints and cursor query', () async {
    final page = await repository.getNotifications(after: 105, limit: 30);
    final read = await repository.markAsRead(42);
    await repository.markAllAsRead();

    expect(apiClient.lastGetPath, ApiPaths.notifications);
    expect(apiClient.lastGetQuery, <String, dynamic>{
      'after': 105,
      'limit': 30,
    });
    expect(read.notificationId, 42);
    expect(read.unreadCount, 1);
    expect(
      apiClient.postPaths,
      <String>[
        ApiPaths.readNotification(42),
        ApiPaths.readAllNotifications,
      ],
    );
    expect(page.items.single.notificationId, 42);
  });

  test('maps local sound choice and sends complete push settings body',
      () async {
    final settings = await repository.getPushSettings(userId: 12);
    expect(settings.soundMode, NotificationSoundMode.voice);

    final changed = settings.copyWith(
      pushEnabled: false,
      soundMode: NotificationSoundMode.off,
      vibrationEnabled: false,
    );
    await repository.updatePushSettings(userId: 12, settings: changed);

    expect(apiClient.lastPutPath, ApiPaths.pushSettings);
    expect(apiClient.lastPutData?['push_enabled'], isFalse);
    expect(apiClient.lastPutData?['sound_enabled'], isFalse);
    expect(apiClient.lastPutData?['vibration_enabled'], isFalse);
    expect(apiClient.lastPutData?['categories'], isA<Map>());

    await repository.clearSession();
    expect(preferences.containsKey('notification_sound_mode_12'), isFalse);
  });

  test('synchronizes and unregisters Firebase installation ID', () async {
    await repository.syncFirebaseInstallation(' fid-android-01 ');
    await repository.unregisterFirebaseInstallation('fid-android-01');

    expect(
      apiClient.postPaths,
      <String>[
        ApiPaths.syncFirebaseInstallation,
        ApiPaths.unregisterFirebaseInstallation,
      ],
    );
    expect(
      apiClient.postBodies,
      <Map<String, dynamic>>[
        <String, dynamic>{'fid': 'fid-android-01'},
        <String, dynamic>{'fid': 'fid-android-01'},
      ],
    );
  });
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient(TokenStorage tokenStorage) : super(tokenStorage: tokenStorage);

  String? lastGetPath;
  Map<String, dynamic>? lastGetQuery;
  String? lastPutPath;
  Map<String, dynamic>? lastPutData;
  final List<String> postPaths = <String>[];
  final List<Map<String, dynamic>> postBodies = <Map<String, dynamic>>[];

  @override
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requiresAuth = true,
  }) async {
    lastGetPath = path;
    lastGetQuery = queryParameters;
    if (path == ApiPaths.notifications) {
      return <String, dynamic>{
        'code': '1000',
        'message': 'SUCCESS',
        'data': <String, dynamic>{
          'items': <Map<String, dynamic>>[
            <String, dynamic>{
              'notification_id': 42,
              'type': 'NEW_COMMENT',
              'title': 'Bình luận mới',
              'body': 'Nội dung',
              'created_at': '2026-12-03T10:00:00Z',
            },
          ],
          'pagination': <String, dynamic>{
            'after': 42,
            'has_next': false,
          },
          'unread_count': 2,
        },
      };
    }
    if (path == ApiPaths.pushSettings) return _settingsResponse();
    throw StateError('Unexpected GET $path');
  }

  @override
  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    String? contentType,
    bool requiresAuth = true,
  }) async {
    postPaths.add(path);
    if (data is Map) postBodies.add(Map<String, dynamic>.from(data));
    if (path == ApiPaths.readNotification(42)) {
      return <String, dynamic>{
        'code': '1000',
        'message': 'SUCCESS',
        'data': <String, dynamic>{
          'notification_id': 42,
          'read_at': '2026-12-03T10:05:00Z',
          'unread_count': 1,
          'read': true,
        },
      };
    }
    return <String, dynamic>{
      'code': '1000',
      'message': 'SUCCESS',
      'data': null,
    };
  }

  @override
  Future<Map<String, dynamic>> put(
    String path, {
    Object? data,
    bool requiresAuth = true,
  }) async {
    lastPutPath = path;
    lastPutData = data is Map ? Map<String, dynamic>.from(data) : null;
    return _settingsResponse(soundEnabled: false, pushEnabled: false);
  }

  Map<String, dynamic> _settingsResponse({
    bool soundEnabled = true,
    bool pushEnabled = true,
  }) {
    return <String, dynamic>{
      'code': '1000',
      'message': 'SUCCESS',
      'data': <String, dynamic>{
        'push_enabled': pushEnabled,
        'categories': <String, dynamic>{
          for (final key in PushSettings.categoryKeys)
            key: <String, dynamic>{
              'enabled': true,
              'description': key,
            },
        },
        'quiet_hours': <String, dynamic>{
          'enabled': false,
          'start_time': '22:00',
          'end_time': '07:00',
        },
        'sound_enabled': soundEnabled,
        'vibration_enabled': true,
      },
    };
  }
}
