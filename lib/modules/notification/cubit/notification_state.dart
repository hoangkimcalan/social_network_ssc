import 'package:equatable/equatable.dart';

import '../model/notification_models.dart';

enum NotificationStatus { initial, loading, success, failure }

enum NotificationSettingsStatus { initial, loading, success, saving, failure }

class NotificationState extends Equatable {
  const NotificationState({
    this.status = NotificationStatus.initial,
    this.items = const <AppNotification>[],
    this.unreadCount = 0,
    this.hasNext = false,
    this.nextAfter,
    this.isRefreshing = false,
    this.isLoadingMore = false,
    this.isMarkingAllRead = false,
    this.settingsStatus = NotificationSettingsStatus.initial,
    this.settings,
    this.savedSettings,
    this.errorMessage,
    this.feedbackMessage,
  });

  final NotificationStatus status;
  final List<AppNotification> items;
  final int unreadCount;
  final bool hasNext;
  final int? nextAfter;
  final bool isRefreshing;
  final bool isLoadingMore;
  final bool isMarkingAllRead;
  final NotificationSettingsStatus settingsStatus;
  final PushSettings? settings;
  final PushSettings? savedSettings;
  final String? errorMessage;
  final String? feedbackMessage;

  bool get hasSettingsChanges => settings != null && settings != savedSettings;

  NotificationState copyWith({
    NotificationStatus? status,
    List<AppNotification>? items,
    int? unreadCount,
    bool? hasNext,
    int? nextAfter,
    bool clearNextAfter = false,
    bool? isRefreshing,
    bool? isLoadingMore,
    bool? isMarkingAllRead,
    NotificationSettingsStatus? settingsStatus,
    PushSettings? settings,
    PushSettings? savedSettings,
    String? errorMessage,
    String? feedbackMessage,
    bool clearError = false,
    bool clearFeedback = false,
  }) {
    return NotificationState(
      status: status ?? this.status,
      items: items ?? this.items,
      unreadCount: unreadCount ?? this.unreadCount,
      hasNext: hasNext ?? this.hasNext,
      nextAfter: clearNextAfter ? null : nextAfter ?? this.nextAfter,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      isMarkingAllRead: isMarkingAllRead ?? this.isMarkingAllRead,
      settingsStatus: settingsStatus ?? this.settingsStatus,
      settings: settings ?? this.settings,
      savedSettings: savedSettings ?? this.savedSettings,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      feedbackMessage:
          clearFeedback ? null : feedbackMessage ?? this.feedbackMessage,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        items,
        unreadCount,
        hasNext,
        nextAfter,
        isRefreshing,
        isLoadingMore,
        isMarkingAllRead,
        settingsStatus,
        settings,
        savedSettings,
        errorMessage,
        feedbackMessage,
      ];
}
