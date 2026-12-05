import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/notification_models.dart';
import '../repository/notification_repository.dart';
import 'notification_state.dart';

class NotificationCubit extends Cubit<NotificationState> {
  NotificationCubit(
    this._repository, {
    required int userId,
    Stream<void>? refreshRequests,
  })  : _userId = userId,
        super(const NotificationState()) {
    _repository.activateSession(userId);
    _refreshSubscription = refreshRequests?.listen((_) {
      unawaited(loadNotifications(refresh: true));
    });
  }

  final NotificationRepository _repository;
  final int _userId;
  StreamSubscription<void>? _refreshSubscription;

  Future<void> loadNotifications({bool refresh = false}) async {
    if (state.status == NotificationStatus.loading || state.isRefreshing) {
      return;
    }
    emit(
      state.copyWith(
        status: state.items.isEmpty
            ? NotificationStatus.loading
            : NotificationStatus.success,
        isRefreshing: state.items.isNotEmpty,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final page = await _repository.getNotifications();
      emit(
        state.copyWith(
          status: NotificationStatus.success,
          items: page.items,
          unreadCount: page.unreadCount,
          hasNext: page.hasNext,
          nextAfter: page.after,
          clearNextAfter: page.after == null,
          isRefreshing: false,
          isLoadingMore: false,
          clearError: true,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          status: state.items.isEmpty
              ? NotificationStatus.failure
              : NotificationStatus.success,
          isRefreshing: false,
          errorMessage: error.message,
          feedbackMessage: state.items.isEmpty ? null : error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          status: state.items.isEmpty
              ? NotificationStatus.failure
              : NotificationStatus.success,
          isRefreshing: false,
          errorMessage: 'Không thể tải thông báo. Vui lòng thử lại.',
          feedbackMessage: state.items.isEmpty
              ? null
              : 'Không thể làm mới thông báo. Vui lòng thử lại.',
        ),
      );
    }
  }

  Future<void> refresh() => loadNotifications(refresh: true);

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.nextAfter == null ||
        state.isLoadingMore ||
        state.isRefreshing) {
      return;
    }
    emit(
      state.copyWith(
        isLoadingMore: true,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final page = await _repository.getNotifications(after: state.nextAfter);
      final ids = state.items.map((item) => item.notificationId).toSet();
      emit(
        state.copyWith(
          items: <AppNotification>[
            ...state.items,
            ...page.items.where((item) => ids.add(item.notificationId)),
          ],
          unreadCount: page.unreadCount,
          hasNext: page.hasNext,
          nextAfter: page.after,
          clearNextAfter: page.after == null,
          isLoadingMore: false,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          isLoadingMore: false,
          feedbackMessage: error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          isLoadingMore: false,
          feedbackMessage: 'Không thể tải thêm thông báo.',
        ),
      );
    }
  }

  Future<void> markAsRead(int notificationId) async {
    final index = state.items.indexWhere(
      (item) => item.notificationId == notificationId,
    );
    if (index < 0 || state.items[index].isRead) return;

    final previousItems = state.items;
    final previousUnreadCount = state.unreadCount;
    final optimisticItems = List<AppNotification>.of(previousItems);
    optimisticItems[index] = optimisticItems[index].markRead(DateTime.now());
    emit(
      state.copyWith(
        items: optimisticItems,
        unreadCount: (previousUnreadCount - 1).clamp(0, 1 << 31),
        clearFeedback: true,
      ),
    );

    try {
      final result = await _repository.markAsRead(notificationId);
      final currentItems = List<AppNotification>.of(state.items);
      final currentIndex = currentItems.indexWhere(
        (item) => item.notificationId == result.notificationId,
      );
      if (currentIndex >= 0 && result.isRead) {
        currentItems[currentIndex] = currentItems[currentIndex].markRead(
          result.readAt ?? DateTime.now(),
        );
      }
      emit(
        state.copyWith(
          items: currentItems,
          unreadCount: result.unreadCount,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          items: previousItems,
          unreadCount: previousUnreadCount,
          feedbackMessage: 'Không thể đánh dấu thông báo đã đọc.',
        ),
      );
    }
  }

  Future<void> markAllAsRead() async {
    if (state.unreadCount == 0 || state.isMarkingAllRead) return;
    final previousItems = state.items;
    final previousUnreadCount = state.unreadCount;
    final readAt = DateTime.now();
    emit(
      state.copyWith(
        items: state.items
            .map((item) => item.isRead ? item : item.markRead(readAt))
            .toList(growable: false),
        unreadCount: 0,
        isMarkingAllRead: true,
        clearFeedback: true,
      ),
    );
    try {
      await _repository.markAllAsRead();
      emit(
        state.copyWith(
          isMarkingAllRead: false,
          feedbackMessage: 'Đã đánh dấu tất cả thông báo là đã đọc.',
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          items: previousItems,
          unreadCount: previousUnreadCount,
          isMarkingAllRead: false,
          feedbackMessage: 'Không thể đánh dấu tất cả thông báo.',
        ),
      );
    }
  }

  Future<void> loadSettings() async {
    emit(
      state.copyWith(
        settingsStatus: NotificationSettingsStatus.loading,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final settings = await _repository.getPushSettings(userId: _userId);
      emit(
        state.copyWith(
          settingsStatus: NotificationSettingsStatus.success,
          settings: settings,
          savedSettings: settings,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          settingsStatus: NotificationSettingsStatus.failure,
          errorMessage: error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          settingsStatus: NotificationSettingsStatus.failure,
          errorMessage: 'Không thể tải cài đặt thông báo.',
        ),
      );
    }
  }

  void setPushEnabled(bool value) {
    _editSettings((settings) => settings.copyWith(pushEnabled: value));
  }

  void setCategoryEnabled(String category, bool value) {
    _editSettings((settings) {
      final current = settings.categories[category];
      if (current == null) return settings;
      final updated = Map<String, PushCategorySetting>.of(settings.categories)
        ..[category] = current.copyWith(enabled: value);
      return settings.copyWith(categories: updated);
    });
  }

  void setVibrationEnabled(bool value) {
    _editSettings((settings) => settings.copyWith(vibrationEnabled: value));
  }

  void setSoundMode(NotificationSoundMode value) {
    _editSettings((settings) => settings.copyWith(soundMode: value));
  }

  void setQuietHoursEnabled(bool value) {
    _editSettings(
      (settings) => settings.copyWith(
        quietHours: settings.quietHours.copyWith(enabled: value),
      ),
    );
  }

  void setQuietHours({String? startTime, String? endTime}) {
    _editSettings(
      (settings) => settings.copyWith(
        quietHours: settings.quietHours.copyWith(
          startTime: startTime,
          endTime: endTime,
        ),
      ),
    );
  }

  void _editSettings(PushSettings Function(PushSettings) update) {
    final current = state.settings;
    if (current == null ||
        state.settingsStatus == NotificationSettingsStatus.saving) {
      return;
    }
    emit(
      state.copyWith(
        settings: update(current),
        settingsStatus: NotificationSettingsStatus.success,
        clearFeedback: true,
      ),
    );
  }

  Future<void> saveSettings() async {
    final settings = state.settings;
    if (settings == null ||
        !state.hasSettingsChanges ||
        state.settingsStatus == NotificationSettingsStatus.saving) {
      return;
    }
    emit(
      state.copyWith(
        settingsStatus: NotificationSettingsStatus.saving,
        clearError: true,
        clearFeedback: true,
      ),
    );
    try {
      final saved = await _repository.updatePushSettings(
        userId: _userId,
        settings: settings,
      );
      emit(
        state.copyWith(
          settingsStatus: NotificationSettingsStatus.success,
          settings: saved,
          savedSettings: saved,
          feedbackMessage: 'Đã lưu cài đặt thông báo.',
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          settingsStatus: NotificationSettingsStatus.success,
          feedbackMessage: error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          settingsStatus: NotificationSettingsStatus.success,
          feedbackMessage: 'Không thể lưu cài đặt thông báo.',
        ),
      );
    }
  }

  void consumeFeedback() => emit(state.copyWith(clearFeedback: true));

  @override
  Future<void> close() async {
    await _refreshSubscription?.cancel();
    return super.close();
  }
}
