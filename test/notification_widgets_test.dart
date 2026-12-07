import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/app_colors.dart';
import 'package:socialnetwork/modules/notification/cubit/notification_cubit.dart';
import 'package:socialnetwork/modules/notification/model/notification_models.dart';
import 'package:socialnetwork/modules/notification/repository/notification_repository.dart';
import 'package:socialnetwork/modules/notification/screen/notifications_screen.dart';
import 'package:socialnetwork/modules/notification/utilities/notification_widgets.dart';

void main() {
  testWidgets('notification badge caps large count without overflow',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: NotificationBadgeIcon(
              icon: Icons.notifications_outlined,
              count: 1234,
            ),
          ),
        ),
      ),
    );

    expect(find.text('99+'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('message view renders empty and retry states without overflow',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NotificationMessageView(
            icon: Icons.cloud_off,
            message: 'Không thể tải thông báo. Vui lòng thử lại.',
            actionLabel: 'Thử lại',
            onAction: () {},
          ),
        ),
      ),
    );

    expect(find.text('Thử lại'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification screen renders loading then empty state',
      (tester) async {
    final completer = Completer<NotificationPage>();
    final repository = _WidgetNotificationRepository(
      loader: () => completer.future,
    );
    final cubit = NotificationCubit(repository, userId: 12);
    addTearDown(cubit.close);
    unawaited(cubit.loadNotifications());

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<NotificationCubit>.value(
          value: cubit,
          child: const NotificationsScreen(),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.complete(
      const NotificationPage(
        items: <AppNotification>[],
        unreadCount: 0,
        hasNext: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bạn chưa có thông báo nào.'), findsOneWidget);
    final readAllIcon = tester.widget<Icon>(
      find.byIcon(Icons.done_all_rounded),
    );
    expect(readAllIcon.color, AppColors.whiteMuted);
    expect(tester.takeException(), isNull);
  });

  testWidgets('notification screen renders failure and retry action',
      (tester) async {
    final repository = _WidgetNotificationRepository(
      loader: () => Future<NotificationPage>.error(StateError('failed')),
    );
    final cubit = NotificationCubit(repository, userId: 12);
    addTearDown(cubit.close);
    await cubit.loadNotifications();

    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider<NotificationCubit>.value(
          value: cubit,
          child: const NotificationsScreen(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Thử lại'), findsOneWidget);
    expect(find.textContaining('Không thể tải thông báo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _WidgetNotificationRepository implements NotificationRepository {
  _WidgetNotificationRepository({required this.loader});

  final Future<NotificationPage> Function() loader;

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
  }) {
    return loader();
  }

  @override
  Future<ReadNotificationResult> markAsRead(int notificationId) async {
    throw UnimplementedError();
  }

  @override
  Future<void> markAllAsRead() async {}

  @override
  Future<PushSettings> getPushSettings({required int userId}) async {
    throw UnimplementedError();
  }

  @override
  Future<PushSettings> updatePushSettings({
    required int userId,
    required PushSettings settings,
  }) async {
    throw UnimplementedError();
  }

  @override
  Future<void> clearSession() async {}
}
