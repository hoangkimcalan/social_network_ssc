import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class SubmissionStatusBadge extends StatelessWidget {
  const SubmissionStatusBadge({required this.status, super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final normalized = status.toUpperCase();
    final label = switch (normalized) {
      'PENDING' => 'Chờ duyệt',
      'REVIEWING' => 'Đang duyệt',
      'RESOLVED' => 'Đã xử lý',
      'APPROVED' => 'Đã duyệt',
      'REJECTED' => 'Từ chối',
      _ => status,
    };
    final isPositive = normalized == 'RESOLVED' || normalized == 'APPROVED';
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isPositive ? AppColors.successLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          label,
          style: TextStyle(
            color: isPositive ? AppColors.success : AppColors.primaryDark,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
