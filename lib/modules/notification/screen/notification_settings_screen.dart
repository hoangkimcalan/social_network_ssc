import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../cubit/notification_cubit.dart';
import '../cubit/notification_state.dart';
import '../model/notification_models.dart';
import '../utilities/notification_widgets.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  static const Map<String, String> _categoryNames = <String, String>{
    'SOCIAL': 'Mạng xã hội',
    'ACADEMIC': 'Học tập',
    'GAMIFICATION': 'Trò chơi & thành tích',
    'SYSTEM': 'Hệ thống & bảo mật',
  };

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
        return Scaffold(
          appBar: AppBar(title: const Text('Cài đặt thông báo')),
          body: _body(context, state),
          bottomNavigationBar: state.settings == null
              ? null
              : SafeArea(
                  minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: FilledButton.icon(
                    onPressed: state.hasSettingsChanges &&
                            state.settingsStatus !=
                                NotificationSettingsStatus.saving
                        ? context.read<NotificationCubit>().saveSettings
                        : null,
                    icon: state.settingsStatus ==
                            NotificationSettingsStatus.saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Icon(Icons.save_outlined),
                    label: const Text('Lưu cài đặt'),
                  ),
                ),
        );
      },
    );
  }

  Widget _body(BuildContext context, NotificationState state) {
    if (state.settingsStatus == NotificationSettingsStatus.loading ||
        state.settingsStatus == NotificationSettingsStatus.initial) {
      return const Center(child: CircularProgressIndicator());
    }
    final settings = state.settings;
    if (state.settingsStatus == NotificationSettingsStatus.failure ||
        settings == null) {
      return NotificationMessageView(
        icon: Icons.notifications_off_outlined,
        message: state.errorMessage ?? 'Không thể tải cài đặt thông báo.',
        actionLabel: 'Thử lại',
        onAction: context.read<NotificationCubit>().loadSettings,
      );
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: <Widget>[
        _SectionCard(
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            title: const Text(
              'Nhận thông báo đẩy',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            subtitle:
                const Text('Bật hoặc tắt toàn bộ thông báo trên thiết bị.'),
            secondary: const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.primary,
            ),
            value: settings.pushEnabled,
            onChanged: context.read<NotificationCubit>().setPushEnabled,
          ),
        ),
        const SizedBox(height: 18),
        const _SectionTitle(
          title: 'Nhóm thông báo',
          subtitle: 'Chọn loại thông báo bạn muốn nhận.',
        ),
        _SectionCard(
          child: Column(
            children: PushSettings.categoryKeys.map((category) {
              final value = settings.categories[category];
              return SwitchListTile.adaptive(
                title: Text(_categoryNames[category] ?? category),
                subtitle: value?.description.isNotEmpty == true
                    ? Text(value!.description)
                    : null,
                value: value?.enabled ?? false,
                onChanged: settings.pushEnabled
                    ? (enabled) => context
                        .read<NotificationCubit>()
                        .setCategoryEnabled(category, enabled)
                    : null,
              );
            }).toList(growable: false),
          ),
        ),
        const SizedBox(height: 18),
        const _SectionTitle(
          title: 'Âm thanh & rung',
          subtitle: 'Âm thanh thực tế sẽ được áp dụng khi tích hợp FCM.',
        ),
        _SectionCard(
          child: Column(
            children: <Widget>[
              RadioListTile<NotificationSoundMode>(
                title: const Text('Tắt âm thanh'),
                value: NotificationSoundMode.off,
                groupValue: settings.soundMode,
                onChanged: settings.pushEnabled
                    ? (value) {
                        if (value != null) {
                          context.read<NotificationCubit>().setSoundMode(value);
                        }
                      }
                    : null,
              ),
              RadioListTile<NotificationSoundMode>(
                title: const Text('Âm thanh mặc định'),
                value: NotificationSoundMode.defaultSound,
                groupValue: settings.soundMode,
                onChanged: settings.pushEnabled
                    ? (value) {
                        if (value != null) {
                          context.read<NotificationCubit>().setSoundMode(value);
                        }
                      }
                    : null,
              ),
              RadioListTile<NotificationSoundMode>(
                title: const Text('Âm thanh giọng nói'),
                subtitle:
                    const Text('Lưu trên thiết bị để dùng ở giai đoạn FCM.'),
                value: NotificationSoundMode.voice,
                groupValue: settings.soundMode,
                onChanged: settings.pushEnabled
                    ? (value) {
                        if (value != null) {
                          context.read<NotificationCubit>().setSoundMode(value);
                        }
                      }
                    : null,
              ),
              const Divider(height: 1),
              SwitchListTile.adaptive(
                title: const Text('Rung'),
                value: settings.vibrationEnabled,
                onChanged: settings.pushEnabled
                    ? context.read<NotificationCubit>().setVibrationEnabled
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        const _SectionTitle(
          title: 'Khung giờ yên tĩnh',
          subtitle: 'Tạm dừng làm phiền trong khoảng thời gian đã chọn.',
        ),
        _SectionCard(
          child: Column(
            children: <Widget>[
              SwitchListTile.adaptive(
                title: const Text('Bật khung giờ yên tĩnh'),
                value: settings.quietHours.enabled,
                onChanged: settings.pushEnabled
                    ? context.read<NotificationCubit>().setQuietHoursEnabled
                    : null,
              ),
              const Divider(height: 1),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _TimeButton(
                      label: 'Bắt đầu',
                      value: settings.quietHours.startTime,
                      enabled:
                          settings.pushEnabled && settings.quietHours.enabled,
                      onChanged: (value) => context
                          .read<NotificationCubit>()
                          .setQuietHours(startTime: value),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _TimeButton(
                      label: 'Kết thúc',
                      value: settings.quietHours.endTime,
                      enabled:
                          settings.pushEnabled && settings.quietHours.enabled,
                      onChanged: (value) => context
                          .read<NotificationCubit>()
                          .setQuietHours(endTime: value),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _TimeButton extends StatelessWidget {
  const _TimeButton({
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: OutlinedButton(
        onPressed: enabled ? () => _pickTime(context) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: <Widget>[
              Text(label),
              const SizedBox(height: 3),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final parts = value.split(':');
    final initialTime = parts.length == 2
        ? TimeOfDay(
            hour: int.tryParse(parts[0])?.clamp(0, 23) ?? 0,
            minute: int.tryParse(parts[1])?.clamp(0, 59) ?? 0,
          )
        : const TimeOfDay(hour: 0, minute: 0);
    final selected = await showTimePicker(
      context: context,
      initialTime: initialTime,
    );
    if (selected == null) return;
    final hour = selected.hour.toString().padLeft(2, '0');
    final minute = selected.minute.toString().padLeft(2, '0');
    onChanged('$hour:$minute');
  }
}
