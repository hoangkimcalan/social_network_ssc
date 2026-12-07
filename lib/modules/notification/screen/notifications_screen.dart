import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/notification_cubit.dart';
import '../cubit/notification_state.dart';
import '../model/notification_models.dart';
import '../utilities/notification_navigation.dart';
import '../utilities/notification_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NotificationCubit, NotificationState>(
      listenWhen: (previous, current) =>
          previous.feedbackMessage != current.feedbackMessage &&
          current.feedbackMessage != null,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.feedbackMessage!)));
        context.read<NotificationCubit>().consumeFeedback();
      },
      builder: (context, state) {
        final canMarkAllAsRead =
            state.unreadCount > 0 && !state.isMarkingAllRead;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Thông báo'),
            actions: <Widget>[
              IconButton(
                tooltip: 'Đánh dấu tất cả đã đọc',
                onPressed: canMarkAllAsRead
                    ? () => context.read<NotificationCubit>().markAllAsRead()
                    : null,
                icon: state.isMarkingAllRead
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : Icon(
                        Icons.done_all_rounded,
                        color: canMarkAllAsRead
                            ? AppColors.white
                            : AppColors.whiteMuted,
                      ),
              ),
              IconButton(
                tooltip: 'Cài đặt thông báo',
                onPressed: () => context.push(AppRoutes.notificationSettings),
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
          body: _NotificationBody(state: state),
        );
      },
    );
  }
}

class _NotificationBody extends StatelessWidget {
  const _NotificationBody({required this.state});

  final NotificationState state;

  @override
  Widget build(BuildContext context) {
    if (state.status == NotificationStatus.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == NotificationStatus.failure && state.items.isEmpty) {
      return NotificationMessageView(
        icon: Icons.cloud_off_rounded,
        message: state.errorMessage ?? 'Không thể tải thông báo.',
        actionLabel: 'Thử lại',
        onAction: () => context.read<NotificationCubit>().loadNotifications(),
      );
    }
    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: context.read<NotificationCubit>().refresh,
        child: const CustomScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverFillRemaining(
              hasScrollBody: false,
              child: NotificationMessageView(
                icon: Icons.notifications_none_rounded,
                message: 'Bạn chưa có thông báo nào.',
              ),
            ),
          ],
        ),
      );
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.extentAfter < 280) {
          unawaited(context.read<NotificationCubit>().loadMore());
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: context.read<NotificationCubit>().refresh,
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            if (index == state.items.length) {
              return const Padding(
                padding: EdgeInsets.all(18),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            final notification = state.items[index];
            return NotificationTile(
              notification: notification,
              onTap: () => _onNotificationTap(context, notification),
            );
          },
        ),
      ),
    );
  }

  void _onNotificationTap(
    BuildContext context,
    AppNotification notification,
  ) {
    unawaited(
      context.read<NotificationCubit>().markAsRead(notification.notificationId),
    );
    final destination = NotificationNavigation.fromTarget(
      notification.target,
      isLecturer: _isLecturer(context),
    );
    if (destination != null) context.push(destination);
  }

  bool _isLecturer(BuildContext context) {
    final role = context.read<AuthCubit>().state.session?.role.toUpperCase();
    return role == 'LECTURER' || role == 'ADMIN';
  }
}
