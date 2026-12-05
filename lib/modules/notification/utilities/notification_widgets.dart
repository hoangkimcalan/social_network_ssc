import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../../../core/utilities/network_image_url.dart';
import '../model/notification_models.dart';

class NotificationBadgeIcon extends StatelessWidget {
  const NotificationBadgeIcon({
    required this.icon,
    required this.count,
    super.key,
  });

  final IconData icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 28,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: <Widget>[
          Icon(icon),
          if (count > 0)
            Positioned(
              top: -2,
              right: -3,
              child: Container(
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.all(Radius.circular(9)),
                ),
                alignment: Alignment.center,
                child: Text(
                  count > 99 ? '99+' : '$count',
                  maxLines: 1,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    height: 1,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class NotificationTile extends StatelessWidget {
  const NotificationTile({
    required this.notification,
    required this.onTap,
    super.key,
  });

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pointTotal = notification.metadata?.confirmedQuestions.fold<double>(
          0,
          (sum, question) => sum + question.points,
        ) ??
        0;
    return Material(
      color: notification.isRead ? AppColors.surface : AppColors.primaryLight,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _NotificationLeading(notification: notification),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      notification.title.isEmpty
                          ? _fallbackTitle(notification.type)
                          : notification.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: notification.isRead
                            ? FontWeight.w600
                            : FontWeight.w800,
                      ),
                    ),
                    if (notification.body.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        notification.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (pointTotal > 0) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        '+${pointTotal.toStringAsFixed(pointTotal % 1 == 0 ? 0 : 1)} điểm',
                        style: const TextStyle(
                          color: AppColors.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 6),
                    Text(
                      DateTimeFormatter.short(notification.createdAt),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (!notification.isRead) ...<Widget>[
                const SizedBox(width: 8),
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: CircleAvatar(
                    radius: 4,
                    backgroundColor: AppColors.primary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _fallbackTitle(String type) {
    return switch (type) {
      'FRIEND_REQUEST' => 'Lời mời kết bạn',
      'NEW_COMMENT' => 'Bình luận mới',
      'QUESTION_APPROVED' => 'Câu hỏi được duyệt',
      'EARNED_BADGE' => 'Huy hiệu mới',
      'BADGE_REVOKED' => 'Cập nhật huy hiệu',
      'QUESTION_ERROR_PENALTY' => 'Kết quả báo lỗi câu hỏi',
      'GAME5_SEMESTER_RECAP' => 'Tổng kết Game 5',
      'LEADERBOARD_HONOR' => 'Vinh danh bảng xếp hạng',
      'REPORT_REVIEWED' => 'Báo cáo đã được xử lý',
      'MODERATION_NOTICE' => 'Thông báo kiểm duyệt',
      _ => 'Thông báo mới',
    };
  }
}

class _NotificationLeading extends StatelessWidget {
  const _NotificationLeading({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    final imageUrl = notification.actor?.avatarUrl ?? notification.iconUrl;
    if (isValidNetworkImageUrl(imageUrl)) {
      return CircleAvatar(
        radius: 25,
        backgroundColor: AppColors.white,
        foregroundImage: NetworkImage(imageUrl!),
      );
    }
    return CircleAvatar(
      radius: 25,
      backgroundColor: AppColors.white,
      child: Icon(
        _iconFor(notification.type),
        color: AppColors.primary,
        size: 25,
      ),
    );
  }

  static IconData _iconFor(String type) {
    return switch (type) {
      'FRIEND_REQUEST' => Icons.person_add_alt_1_rounded,
      'NEW_COMMENT' => Icons.mode_comment_outlined,
      'QUESTION_APPROVED' => Icons.task_alt_rounded,
      'EARNED_BADGE' => Icons.workspace_premium_rounded,
      'BADGE_REVOKED' => Icons.remove_moderator_outlined,
      'QUESTION_ERROR_PENALTY' => Icons.report_problem_outlined,
      'GAME5_SEMESTER_RECAP' => Icons.sports_esports_outlined,
      'LEADERBOARD_HONOR' => Icons.emoji_events_rounded,
      'REPORT_REVIEWED' => Icons.fact_check_outlined,
      'MODERATION_NOTICE' => Icons.gavel_rounded,
      _ => Icons.notifications_rounded,
    };
  }
}

class NotificationMessageView extends StatelessWidget {
  const NotificationMessageView({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 56, color: AppColors.primary),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
            if (actionLabel != null && onAction != null) ...<Widget>[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
