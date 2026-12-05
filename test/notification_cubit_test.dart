import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/modules/notification/cubit/notification_cubit.dart';
import 'package:socialnetwork/modules/notification/cubit/notification_state.dart';
import 'package:socialnetwork/modules/notification/model/notification_models.dart';
import 'package:socialnetwork/modules/notification/repository/notification_repository.dart';

void main() {
  late _FakeNotificationRepository repository;
  late NotificationCubit cubit;

  setUp(() {
    repository = _FakeNotificationRepository();
    cubit = NotificationCubit(repository, userId: 12);
  });

  tearDown(() => cubit.close());

  test('loads, refreshes and appends cursor pages without duplicates',
      () async {
    repository.pages.addAll(<NotificationPage>[
      _page(ids: <int>[3, 2], unread: 2, after: 2, hasNext: true),
      _page(ids: <int>[3, 4], unread: 3, after: 4, hasNext: true),
      _page(ids: <int>[2, 1], unread: 3, hasNext: false),
    ]);

    await cubit.loadNotifications();
    expect(cubit.state.status, NotificationStatus.success);
    expect(cubit.state.items.map((item) => item.notificationId), <int>[3, 2]);

    await cubit.refresh();
    expect(cubit.state.items.map((item) => item.notificationId), <int>[3, 4]);

    await cubit.loadMore();
    expect(cubit.state.items.map((item) => item.notificationId),
        <int>[3, 4, 2, 1]);
    expect(cubit.state.hasNext, isFalse);
  });

  test('marks one and all notifications as read', () async {
    repository.pages.add(_page(ids: <int>[2, 1], unread: 2));
    repository.readResult = ReadNotificationResult(
      notificationId: 2,
      unreadCount: 1,
      isRead: true,
      readAt: DateTime.utc(2026, 12, 3),
    );

    await cubit.loadNotifications();
    await cubit.markAsRead(2);
    expect(cubit.state.items.first.isRead, isTrue);
    expect(cubit.state.unreadCount, 1);

    await cubit.markAllAsRead();
    expect(cubit.state.items.every((item) => item.isRead), isTrue);
    expect(cubit.state.unreadCount, 0);
    expect(repository.markAllCalls, 1);
  });

  test('loads, edits and saves settings', () async {
    repository.settings = _settings();
    await cubit.loadSettings();

    cubit.setPushEnabled(false);
    cubit.setSoundMode(NotificationSoundMode.voice);
    cubit.setQuietHoursEnabled(true);
    expect(cubit.state.hasSettingsChanges, isTrue);

    await cubit.saveSettings();
    expect(cubit.state.settingsStatus, NotificationSettingsStatus.success);
    expect(cubit.state.hasSettingsChanges, isFalse);
    expect(repository.updatedSettings?.pushEnabled, isFalse);
    expect(repository.updatedSettings?.soundMode, NotificationSoundMode.voice);
  });
}

NotificationPage _page({
  required List<int> ids,
  required int unread,
  int? after,
  bool hasNext = false,
}) {
  return NotificationPage(
    items: ids
        .map(
          (id) => AppNotification(
            notificationId: id,
            type: 'NEW_COMMENT',
            title: 'Thông báo $id',
            body: 'Nội dung',
            createdAt: DateTime.utc(2026, 12, 3),
          ),
        )
        .toList(growable: false),
    unreadCount: unread,
    hasNext: hasNext,
    after: after,
  );
}

PushSettings _settings() {
  return PushSettings(
    pushEnabled: true,
    categories: <String, PushCategorySetting>{
      for (final key in PushSettings.categoryKeys)
        key: PushCategorySetting(enabled: true, description: key),
    },
    quietHours: const QuietHours(
      enabled: false,
      startTime: '22:00',
      endTime: '07:00',
    ),
    soundMode: NotificationSoundMode.defaultSound,
    vibrationEnabled: true,
  );
}

class _FakeNotificationRepository implements NotificationRepository {
  final List<NotificationPage> pages = <NotificationPage>[];
  ReadNotificationResult? readResult;
  PushSettings? settings;
  PushSettings? updatedSettings;
  int markAllCalls = 0;

  @override
  void activateSession(int userId) {}

  @override
  NotificationSoundMode getLocalSoundMode(int userId) =>
      NotificationSoundMode.defaultSound;

  @override
  Future<void> syncFirebaseInstallation(String fid) async {}

  @override
  Future<void> unregisterFirebaseInstallation(String fid) async {}

  @override
  Future<NotificationPage> getNotifications({
    int? after,
    int limit = 20,
  }) async {
    if (pages.isEmpty) throw StateError('No page queued');
    return pages.removeAt(0);
  }

  @override
  Future<ReadNotificationResult> markAsRead(int notificationId) async {
    return readResult ??
        ReadNotificationResult(
          notificationId: notificationId,
          unreadCount: 0,
          isRead: true,
          readAt: DateTime.now(),
        );
  }

  @override
  Future<void> markAllAsRead() async {
    markAllCalls++;
  }

  @override
  Future<PushSettings> getPushSettings({required int userId}) async {
    return settings!;
  }

  @override
  Future<PushSettings> updatePushSettings({
    required int userId,
    required PushSettings settings,
  }) async {
    updatedSettings = settings;
    return settings;
  }

  @override
  Future<void> clearSession() async {}
}
