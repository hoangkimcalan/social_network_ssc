import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

class QuestionStatusBadge extends StatelessWidget {
  const QuestionStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final config = switch (status.trim().toUpperCase()) {
      'APPROVED' => (
          label: 'Đã duyệt',
          icon: Icons.check_circle_rounded,
          foreground: AppColors.success,
          background: AppColors.successLight,
        ),
      'REJECTED' => (
          label: 'Đã từ chối',
          icon: Icons.cancel_rounded,
          foreground: AppColors.error,
          background: AppColors.primaryLight,
        ),
      'REVIEWING' => (
          label: 'Đang duyệt',
          icon: Icons.rate_review_rounded,
          foreground: AppColors.warning,
          background: AppColors.warningLight,
        ),
      'RESOLVED' => (
          label: 'Đã xử lý',
          icon: Icons.task_alt_rounded,
          foreground: AppColors.success,
          background: AppColors.successLight,
        ),
      'NEEDS_EDIT' => (
          label: 'Cần chỉnh sửa',
          icon: Icons.edit_note_rounded,
          foreground: AppColors.warning,
          background: AppColors.warningLight,
        ),
      'DRAFT' => (
          label: 'Bản nháp',
          icon: Icons.edit_document,
          foreground: AppColors.textSecondary,
          background: AppColors.background,
        ),
      'PENDING' => (
          label: 'Chờ duyệt',
          icon: Icons.schedule_rounded,
          foreground: AppColors.warning,
          background: AppColors.warningLight,
        ),
      _ => (
          label: 'Chưa xác định',
          icon: Icons.help_rounded,
          foreground: AppColors.textSecondary,
          background: AppColors.background,
        ),
    };

    return Semantics(
      label: 'Trạng thái: ${config.label}',
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: config.background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(config.icon, size: 15, color: config.foreground),
              const SizedBox(width: 5),
              Text(
                config.label,
                style: TextStyle(
                  color: config.foreground,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
