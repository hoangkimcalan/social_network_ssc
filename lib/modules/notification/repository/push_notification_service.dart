import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../model/notification_models.dart';
import 'notification_repository.dart';

const AndroidNotificationChannel _pushDefaultChannel =
    AndroidNotificationChannel(
  'sqb_push_default_v1',
  'Thông báo SQB HUST',
  description: 'Thông báo học tập và mạng xã hội của SQB HUST.',
  importance: Importance.max,
);
const AndroidNotificationChannel _pushSilentChannel =
    AndroidNotificationChannel(
  'sqb_push_silent_v1',
  'Thông báo SQB HUST không âm thanh',
  description: 'Thông báo SQB HUST không phát âm thanh.',
  importance: Importance.max,
  playSound: false,
);

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  if (message.notification != null) return;
  final title = message.data['title']?.toString();
  final body = message.data['body']?.toString();
  if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
    return;
  }
  final notifications = FlutterLocalNotificationsPlugin();
  await notifications.initialize(
    const InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );
  await notifications
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(_pushDefaultChannel);
  await notifications.show(
    (message.messageId?.hashCode ?? DateTime.now().hashCode) & 0x7fffffff,
    title ?? 'SQB HUST',
    body ?? 'Bạn có thông báo mới.',
    const NotificationDetails(
      android: AndroidNotificationDetails(
        'sqb_push_default_v1',
        'Thông báo SQB HUST',
        channelDescription: 'Thông báo học tập và mạng xã hội của SQB HUST.',
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
    ),
    payload: jsonEncode(message.data),
  );
}

class PushNotificationService {
  PushNotificationService({
    required NotificationRepository notificationRepository,
    required bool enabled,
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
  })  : _notificationRepository = notificationRepository,
        _enabled = enabled,
        _messaging = messaging,
        _localNotifications =
            localNotifications ?? FlutterLocalNotificationsPlugin();

  final NotificationRepository _notificationRepository;
  final bool _enabled;
  final FirebaseMessaging? _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications;
  final StreamController<void> _refreshController =
      StreamController<void>.broadcast();
  final StreamController<Map<String, dynamic>> _navigationController =
      StreamController<Map<String, dynamic>>.broadcast();

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _registeredSubscription;
  Future<NotificationSettings?>? _permissionRequest;
  Map<String, dynamic>? _initialNavigationData;
  int? _activeUserId;
  int _sessionGeneration = 0;
  String? _currentFid;
  int? _lastSyncedUserId;
  String? _lastSyncedFid;
  Future<void>? _fidSyncTask;
  String? _fidSyncKey;

  Stream<void> get refreshRequests => _refreshController.stream;
  Stream<Map<String, dynamic>> get navigationRequests =>
      _navigationController.stream;

  FirebaseMessaging get _firebaseMessaging =>
      _messaging ?? FirebaseMessaging.instance;

  Future<void> initialize() async {
    if (!_enabled) return;
    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _localNotifications.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );
    final androidPlugin =
        _localNotifications.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_pushDefaultChannel);
    await androidPlugin?.createNotificationChannel(_pushSilentChannel);

    _foregroundSubscription =
        FirebaseMessaging.onMessage.listen(_onForegroundMessage);
    _openedSubscription =
        FirebaseMessaging.onMessageOpenedApp.listen(_onRemoteNotificationTap);
    _registeredSubscription =
        _firebaseMessaging.onRegistered.listen(_onRegistered);

    final initialMessage = await _firebaseMessaging.getInitialMessage();
    if (initialMessage != null) {
      _initialNavigationData = _messageData(initialMessage);
    }
    final launchDetails =
        await _localNotifications.getNotificationAppLaunchDetails();
    final payload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        payload != null &&
        payload.isNotEmpty) {
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map) {
          _initialNavigationData = Map<String, dynamic>.from(decoded);
        }
      } on FormatException {
        // Ignore malformed third-party notification payloads.
      }
    }
  }

  Future<void> activateSession(int userId) async {
    if (!_enabled || userId <= 0) return;
    if (kDebugMode) {
      debugPrint('Push session activation started.');
    }
    final generation = ++_sessionGeneration;
    _activeUserId = userId;
    try {
      await requestPermission();
      if (kDebugMode) {
        debugPrint('Push notification permission check completed.');
      }
    } on Object {
      // Permission denial must not block login or REST notifications.
      if (kDebugMode) {
        debugPrint('Push notification permission check failed.');
      }
    }
    try {
      await _firebaseMessaging.setAutoInitEnabled(true);
      final registration =
          _currentFid == null ? _firebaseMessaging.onRegistered.first : null;
      await _firebaseMessaging.register();
      if (_currentFid == null && registration != null) {
        try {
          _currentFid = await registration.timeout(const Duration(seconds: 12));
        } on TimeoutException {
          if (kDebugMode) {
            debugPrint('Push registration did not return an FID in time.');
          }
        }
      }
    } on FirebaseException catch (error) {
      // Never print the FID or token. Firebase's code/message only describe the
      // registration failure and are safe diagnostics in debug builds.
      if (kDebugMode) {
        debugPrint(
          'Push registration failed: code=${error.code}, '
          'message=${error.message ?? 'unknown'}.',
        );
      }
    } on Object catch (error) {
      // Push setup is best effort and must never block an authenticated session.
      if (kDebugMode) {
        debugPrint('Push registration failed: ${error.runtimeType}.');
      }
    }
    if (_activeUserId != userId || generation != _sessionGeneration) return;
    final fid = _currentFid;
    if (fid != null) await _queueFidSync(fid);
  }

  Future<NotificationSettings?> requestPermission() {
    final currentRequest = _permissionRequest;
    if (currentRequest != null) return currentRequest;
    final request = _requestPermission().whenComplete(() {
      _permissionRequest = null;
    });
    _permissionRequest = request;
    return request;
  }

  Future<NotificationSettings?> _requestPermission() async {
    if (!_enabled) return null;
    if (defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    }
    return _firebaseMessaging.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );
  }

  Future<void> deactivateSession() async {
    final hadActiveSession = _activeUserId != null;
    final fid = _currentFid;
    _activeUserId = null;
    _lastSyncedUserId = null;
    _lastSyncedFid = null;
    _sessionGeneration++;
    if (!hadActiveSession || !_enabled || fid == null || fid.isEmpty) return;
    unawaited(_unregisterFid(fid));
  }

  Future<void> _unregisterFid(String fid) async {
    try {
      await _notificationRepository.unregisterFirebaseInstallation(fid);
    } on Object {
      // FID unregister is best effort. Local logout must never wait for the
      // network or fail because this endpoint is unavailable.
    }
  }

  Map<String, dynamic>? takeInitialNavigationData() {
    final data = _initialNavigationData;
    _initialNavigationData = null;
    return data;
  }

  Future<void> _onForegroundMessage(RemoteMessage message) async {
    if (_activeUserId == null) return;
    _refreshController.add(null);
    final notification = message.notification;
    final data = _messageData(message);
    final title = notification?.title ?? data['title']?.toString();
    final body = notification?.body ?? data['body']?.toString();
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }

    final soundMode = _notificationRepository.getLocalSoundMode(
      _activeUserId!,
    );
    final silent = soundMode == NotificationSoundMode.off;
    final channel = silent ? _pushSilentChannel : _pushDefaultChannel;
    await _localNotifications.show(
      _notificationId(message),
      title ?? 'SQB HUST',
      body ?? 'Bạn có thông báo mới.',
      NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          importance: Importance.max,
          priority: Priority.high,
          playSound: !silent,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: !silent,
        ),
      ),
      payload: jsonEncode(data),
    );
  }

  void _onRemoteNotificationTap(RemoteMessage message) {
    _navigationController.add(_messageData(message));
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload == null || payload.isEmpty) return;
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        _navigationController.add(Map<String, dynamic>.from(decoded));
      }
    } on FormatException {
      // Ignore malformed third-party notification payloads.
    }
  }

  void _onRegistered(String fid) {
    final normalizedFid = fid.trim();
    if (normalizedFid.isEmpty) return;
    _currentFid = normalizedFid;
    if (_activeUserId != null) {
      unawaited(_queueFidSync(normalizedFid));
    }
  }

  Future<void> _queueFidSync(String fid) {
    final userId = _activeUserId;
    if (userId == null) return Future<void>.value();
    if (_lastSyncedUserId == userId && _lastSyncedFid == fid) {
      return Future<void>.value();
    }
    final key = '$userId:$fid';
    final currentTask = _fidSyncTask;
    if (currentTask != null && _fidSyncKey == key) return currentTask;
    final generation = _sessionGeneration;
    final task = _syncRegisteredFidWithRetry(
      fid: fid,
      userId: userId,
      generation: generation,
    ).whenComplete(() {
      if (_fidSyncKey == key) {
        _fidSyncTask = null;
        _fidSyncKey = null;
      }
    });
    _fidSyncTask = task;
    _fidSyncKey = key;
    return task;
  }

  Future<void> _syncRegisteredFidWithRetry({
    required String fid,
    required int userId,
    required int generation,
  }) async {
    const retryDelays = <Duration>[
      Duration.zero,
      Duration(seconds: 2),
      Duration(seconds: 5),
    ];
    for (var attempt = 0; attempt < retryDelays.length; attempt++) {
      if (_activeUserId != userId || generation != _sessionGeneration) return;
      final delay = retryDelays[attempt];
      if (delay > Duration.zero) await Future<void>.delayed(delay);
      if (_activeUserId != userId || generation != _sessionGeneration) return;
      try {
        await _notificationRepository.syncFirebaseInstallation(fid);
        if (_activeUserId != userId || generation != _sessionGeneration) return;
        _lastSyncedUserId = userId;
        _lastSyncedFid = fid;
        if (kDebugMode) {
          debugPrint('Push FID synchronization succeeded.');
        }
        return;
      } on Object catch (error) {
        if (kDebugMode) {
          debugPrint(
            'Push FID synchronization attempt ${attempt + 1} failed: '
            '${error.runtimeType}.',
          );
        }
      }
    }
    if (kDebugMode) {
      debugPrint('Push FID synchronization failed after all retries.');
    }
  }

  Map<String, dynamic> _messageData(RemoteMessage message) {
    return <String, dynamic>{
      ...message.data,
      if (message.notification?.title != null)
        'title': message.notification!.title,
      if (message.notification?.body != null)
        'body': message.notification!.body,
    };
  }

  int _notificationId(RemoteMessage message) {
    return (message.messageId?.hashCode ?? DateTime.now().hashCode) &
        0x7fffffff;
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _registeredSubscription?.cancel();
    await _refreshController.close();
    await _navigationController.close();
  }
}
