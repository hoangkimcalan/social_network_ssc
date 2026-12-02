import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/submission_cubit.dart';
import '../cubit/submission_state.dart';
import '../model/submission_models.dart';
import '../utilities/submission_status_badge.dart';

class SubmissionDetailScreen extends StatelessWidget {
  const SubmissionDetailScreen({required this.sessionId, super.key});

  final int sessionId;

  Future<void> _confirmDelete(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa phiên đề xuất?'),
        content: const Text(
          'Toàn bộ câu hỏi và ảnh liên quan trong phiên sẽ bị xóa. '
          'Thao tác này không thể hoàn tác.',
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Xóa',
            onCancel: () => Navigator.of(dialogContext).pop(false),
            onAction: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (shouldDelete == true && context.mounted) {
      await context.read<SubmissionCubit>().deleteSubmission(sessionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Quay lại',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.submissions);
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Chi tiết đề xuất'),
      ),
      body: BlocConsumer<SubmissionCubit, SubmissionState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus ||
            previous.message != current.message,
        listener: (context, state) {
          if (state.actionStatus == SubmissionActionStatus.failure &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<SubmissionCubit>().consumeAction();
            return;
          }
          if (state.action == SubmissionAction.delete &&
              state.actionStatus == SubmissionActionStatus.success) {
            AppToast.showSuccess(
              context,
              state.message ?? 'Đã xóa phiên đề xuất.',
            );
            context.read<SubmissionCubit>().consumeAction();
            if (context.canPop()) {
              context.pop(true);
            } else {
              context.go(AppRoutes.submissions);
            }
            return;
          }
          if (state.action == SubmissionAction.loadStatistics &&
              state.actionStatus == SubmissionActionStatus.success &&
              state.statistics != null) {
            final statistics = state.statistics!;
            showDialog<void>(
              context: context,
              builder: (dialogContext) => _StatisticsDialog(
                statistics: statistics,
              ),
            );
            context.read<SubmissionCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.status == SubmissionStatus.initial ||
              state.status == SubmissionStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == SubmissionStatus.failure ||
              state.detail == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.error,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message ?? 'Không thể tải chi tiết đề xuất.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.read<SubmissionCubit>().loadDetail(sessionId),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
            );
          }
          final detail = state.detail!;
          return RefreshIndicator(
            onRefresh: () =>
                context.read<SubmissionCubit>().loadDetail(sessionId),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                _SessionOverview(
                  detail: detail,
                  isDeleting: state.action == SubmissionAction.delete &&
                      state.actionStatus == SubmissionActionStatus.loading,
                  onEdit: () async {
                    final updated = await context.push<bool>(
                      AppRoutes.editSubmission(sessionId),
                    );
                    if (updated == true && context.mounted) {
                      await context
                          .read<SubmissionCubit>()
                          .loadDetail(sessionId);
                    }
                  },
                  onDelete: () => _confirmDelete(context),
                ),
                const SizedBox(height: 16),
                Text(
                  '${detail.questions.length} câu hỏi',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                ...detail.questions.indexed.map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _QuestionCard(
                      number: entry.$1 + 1,
                      question: entry.$2,
                      isLoadingStatistics: state.action ==
                              SubmissionAction.loadStatistics &&
                          state.activeQuestionId == entry.$2.questionId &&
                          state.actionStatus == SubmissionActionStatus.loading,
                      onStatistics: () => context
                          .read<SubmissionCubit>()
                          .loadQuestionStatistics(entry.$2.questionId),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _SessionOverview extends StatelessWidget {
  const _SessionOverview({
    required this.detail,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final SubmissionDetail detail;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final subject = <String>[detail.subjectCode, detail.subjectName]
        .where((value) => value.isNotEmpty)
        .join(' · ');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Expanded(
                  child: Text(
                    detail.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                SubmissionStatusBadge(status: detail.status),
              ],
            ),
            if (subject.isNotEmpty) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                subject,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
            if (detail.content?.isNotEmpty == true) ...<Widget>[
              const SizedBox(height: 12),
              Text(detail.content!),
            ],
            const SizedBox(height: 12),
            Text(
              DateTimeFormatter.short(detail.createdAt),
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            if (detail.status.toUpperCase() == 'PENDING') ...<Widget>[
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isDeleting ? null : onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Chỉnh sửa'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isDeleting ? null : onDelete,
                      icon: isDeleting
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.delete_outline),
                      label: const Text('Xóa phiên'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.number,
    required this.question,
    required this.isLoadingStatistics,
    required this.onStatistics,
  });

  final int number;
  final SubmissionQuestion question;
  final bool isLoadingStatistics;
  final VoidCallback onStatistics;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Câu $number',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SubmissionStatusBadge(status: question.status),
              ],
            ),
            const SizedBox(height: 10),
            Text(question.content),
            const SizedBox(height: 12),
            ...question.options.map(
              (option) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      option.isCorrect
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: option.isCorrect
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${option.key}. ${option.text}')),
                  ],
                ),
              ),
            ),
            if (question.explanation?.isNotEmpty == true) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                'Giải thích: ${question.explanation}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
            if (question.rejectionReason?.isNotEmpty == true) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                'Lý do từ chối: ${question.rejectionReason}',
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Nguồn: ${question.source} · Độ tin cậy: '
              '${question.confidence.toStringAsFixed(1)}/4',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: isLoadingStatistics ? null : onStatistics,
              icon: isLoadingStatistics
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.query_stats_outlined),
              label: const Text('Xem thống kê'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatisticsDialog extends StatelessWidget {
  const _StatisticsDialog({required this.statistics});

  final QuestionStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final options = statistics.optionDistribution.entries.toList()
      ..sort((first, second) => first.key.compareTo(second.key));
    return AlertDialog(
      title: const Text('Thống kê câu hỏi'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Tổng lượt trả lời: ${statistics.totalAnswers}'),
            const SizedBox(height: 6),
            Text(
              'Tỷ lệ đúng: '
              '${(statistics.correctRate * 100).toStringAsFixed(1)}%',
            ),
            const SizedBox(height: 12),
            const Text(
              'Phân bố đáp án',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            if (options.isEmpty)
              const Text('Chưa có dữ liệu.')
            else
              ...options.map((entry) => Text('${entry.key}: ${entry.value}')),
            const SizedBox(height: 12),
            Text(
              'Đánh giá trung bình: '
              '${statistics.averageRating.toStringAsFixed(1)}/4 '
              '(${statistics.totalRatings} lượt)',
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}
