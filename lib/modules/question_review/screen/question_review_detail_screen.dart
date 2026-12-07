import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/question_status_badge.dart';
import '../cubit/question_review_cubit.dart';
import '../cubit/question_review_state.dart';
import '../model/question_review_models.dart';
import '../utilities/question_reject_dialog.dart';

class QuestionReviewDetailScreen extends StatelessWidget {
  const QuestionReviewDetailScreen({required this.sessionId, super.key});

  final int sessionId;

  Future<void> _confirmCompleteReview(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hoàn tất duyệt?'),
        content: const Text(
          'Kết quả sẽ được khóa và không thể thay đổi. '
          'Các câu vẫn đang chờ sẽ tự động bị từ chối.',
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Chốt kết quả',
            onCancel: () => Navigator.of(dialogContext).pop(false),
            onAction: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<QuestionReviewCubit>().completeReview(sessionId);
    }
  }

  Future<void> _showRejectDialog(BuildContext context) async {
    final result = await showDialog<QuestionRejectionResult>(
      context: context,
      builder: (_) => const QuestionRejectDialog(),
    );
    if (result != null && context.mounted) {
      await context.read<QuestionReviewCubit>().rejectSelected(
            sessionId: sessionId,
            rejectionCode: result.code,
            reason: result.reason,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết kiểm duyệt')),
      body: BlocConsumer<QuestionReviewCubit, QuestionReviewState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus,
        listener: (context, state) {
          if (state.actionStatus == QuestionReviewActionStatus.failure &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<QuestionReviewCubit>().consumeAction();
          } else if (state.actionStatus == QuestionReviewActionStatus.success &&
              state.action == QuestionReviewAction.complete) {
            context.read<QuestionReviewCubit>().consumeAction();
            context.pop(true);
          } else if (state.actionStatus == QuestionReviewActionStatus.success &&
              (state.action == QuestionReviewAction.approve ||
                  state.action == QuestionReviewAction.reject ||
                  state.action == QuestionReviewAction.retryDuplicateCheck) &&
              state.message != null) {
            AppSnackbar.showSuccess(context, state.message!);
            context.read<QuestionReviewCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.status == QuestionReviewStatus.initial ||
              state.status == QuestionReviewStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == QuestionReviewStatus.failure ||
              state.detail == null) {
            return _DetailError(
              message: state.message ?? 'Không thể tải chi tiết phiên.',
              onRetry: () =>
                  context.read<QuestionReviewCubit>().loadDetail(sessionId),
            );
          }
          final detail = state.detail!;
          final isSubmitting = state.actionStatus ==
                  QuestionReviewActionStatus.loading &&
              (state.action == QuestionReviewAction.approve ||
                  state.action == QuestionReviewAction.reject ||
                  state.action == QuestionReviewAction.retryDuplicateCheck ||
                  state.action == QuestionReviewAction.complete);
          return Column(
            children: <Widget>[
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      context.read<QuestionReviewCubit>().loadDetail(sessionId),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    children: <Widget>[
                      _SessionWarnings(detail: detail),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${detail.questions.length} câu hỏi · '
                              '${_statusLabel(detail.status)}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          if (!detail.isReadOnly)
                            TextButton(
                              onPressed: isSubmitting
                                  ? null
                                  : context
                                      .read<QuestionReviewCubit>()
                                      .selectAll,
                              child: const Text('Chọn tất cả'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...detail.questions.indexed.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _ReviewQuestionCard(
                            number: entry.$1 + 1,
                            question: entry.$2,
                            readOnly: detail.isReadOnly,
                            selected: state.selectedQuestionIds
                                .contains(entry.$2.questionId),
                            duplicateWarnings: detail.duplicateWarnings
                                .where(
                                  (warning) =>
                                      warning.questionId == entry.$2.questionId,
                                )
                                .toList(),
                            onChanged: () => context
                                .read<QuestionReviewCubit>()
                                .toggleQuestion(entry.$2.questionId),
                            onEdit: () async {
                              final changed = await context.push<bool>(
                                AppRoutes.editReviewQuestion(
                                  sessionId,
                                  entry.$2.questionId,
                                ),
                              );
                              if (changed == true && context.mounted) {
                                await context
                                    .read<QuestionReviewCubit>()
                                    .loadDetail(sessionId);
                                if (context.mounted) {
                                  AppSnackbar.showSuccess(
                                    context,
                                    'Đã cập nhật câu hỏi.',
                                  );
                                }
                              }
                            },
                            onRetryDuplicateCheck: !detail.isReadOnly &&
                                    entry.$2.canRetryDuplicateCheck
                                ? () => context
                                    .read<QuestionReviewCubit>()
                                    .retryDuplicateCheck(
                                      sessionId: sessionId,
                                      questionId: entry.$2.questionId,
                                    )
                                : null,
                            onAiRefine: !detail.isReadOnly
                                ? () async {
                                    final changed = await context.push<bool>(
                                      AppRoutes.aiRefineQuestion(
                                        entry.$2.questionId,
                                      ),
                                    );
                                    if (changed == true && context.mounted) {
                                      await context
                                          .read<QuestionReviewCubit>()
                                          .loadDetail(sessionId);
                                    }
                                  }
                                : null,
                            onViewDuplicateMatches:
                                detail.duplicateWarnings.any(
                              (warning) =>
                                  warning.questionId == entry.$2.questionId,
                            )
                                    ? () => context.push(
                                          AppRoutes.questionDuplicateMatches(
                                            sessionId,
                                            entry.$2.questionId,
                                          ),
                                        )
                                    : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!detail.isReadOnly)
                SafeArea(
                  top: false,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      boxShadow: <BoxShadow>[
                        BoxShadow(color: AppColors.shadow, blurRadius: 8),
                      ],
                    ),
                    child: Column(
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: isSubmitting
                                    ? null
                                    : () => _showRejectDialog(context),
                                icon: const Icon(Icons.close_rounded),
                                label: const Text('Từ chối'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: isSubmitting
                                    ? null
                                    : () => context
                                        .read<QuestionReviewCubit>()
                                        .approveSelected(sessionId),
                                icon: isSubmitting
                                    ? const SizedBox.square(
                                        dimension: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.check_rounded),
                                label: Text(
                                  'Duyệt (${state.selectedQuestionIds.length})',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: isSubmitting
                                ? null
                                : () => _confirmCompleteReview(context),
                            icon: const Icon(Icons.task_alt_rounded),
                            label: const Text('Hoàn tất duyệt'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  static String _statusLabel(String status) {
    return switch (status.toUpperCase()) {
      'REVIEWING' => 'Đang duyệt',
      'RESOLVED' => 'Đã chốt',
      _ => 'Chờ duyệt',
    };
  }
}

class _SessionWarnings extends StatelessWidget {
  const _SessionWarnings({required this.detail});

  final ReviewSessionDetail detail;

  @override
  Widget build(BuildContext context) {
    if (detail.qualityWarning?.isNotEmpty != true &&
        detail.duplicateWarnings.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Icon(Icons.warning_amber_rounded, color: AppColors.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              <String>[
                if (detail.qualityWarning?.isNotEmpty == true)
                  detail.qualityWarning!,
                if (detail.duplicateWarnings.isNotEmpty)
                  '${detail.duplicateWarnings.length} cảnh báo trùng lặp.',
              ].join('\n'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewQuestionCard extends StatelessWidget {
  const _ReviewQuestionCard({
    required this.number,
    required this.question,
    required this.readOnly,
    required this.selected,
    required this.duplicateWarnings,
    required this.onChanged,
    required this.onEdit,
    this.onAiRefine,
    this.onRetryDuplicateCheck,
    this.onViewDuplicateMatches,
  });

  final int number;
  final ReviewQuestion question;
  final bool readOnly;
  final bool selected;
  final List<DuplicateWarning> duplicateWarnings;
  final VoidCallback onChanged;
  final VoidCallback onEdit;
  final VoidCallback? onAiRefine;
  final VoidCallback? onRetryDuplicateCheck;
  final VoidCallback? onViewDuplicateMatches;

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
                if (!readOnly)
                  Checkbox(value: selected, onChanged: (_) => onChanged()),
                Expanded(
                  child: Text(
                    'Câu $number',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                QuestionStatusBadge(status: question.status),
              ],
            ),
            const SizedBox(height: 8),
            Text(question.content),
            if (question.imageUrls.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              ...question.imageUrls.map(
                (url) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 100,
                        color: AppColors.background,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
                      color: option.isCorrect
                          ? AppColors.success
                          : AppColors.textSecondary,
                      size: 20,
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
            if (question.qualityWarning?.isNotEmpty == true) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                question.qualityWarning!,
                style: const TextStyle(color: AppColors.warning),
              ),
            ],
            if (duplicateWarnings.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              ...duplicateWarnings.map(
                (warning) => Text(
                  'Trùng ${warning.kind} · ${warning.tier}'
                  '${warning.similarityScore == null ? '' : ' · ${(warning.similarityScore! * 100).toStringAsFixed(1)}%'}',
                  style: const TextStyle(color: AppColors.warning),
                ),
              ),
            ],
            if (question.rejectionReason?.isNotEmpty == true) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                'Lý do từ chối: ${question.rejectionReason}',
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '${question.difficulty} · Dò trùng: '
              '${question.duplicateCheckStatus}',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            if (!readOnly ||
                onRetryDuplicateCheck != null ||
                onViewDuplicateMatches != null) ...<Widget>[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  if (!readOnly)
                    TextButton.icon(
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Chỉnh sửa'),
                    ),
                  if (onAiRefine != null)
                    TextButton.icon(
                      onPressed: onAiRefine,
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: const Text('AI tinh chỉnh'),
                    ),
                  if (onRetryDuplicateCheck != null)
                    TextButton.icon(
                      onPressed: onRetryDuplicateCheck,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Dò trùng lại'),
                    ),
                  if (onViewDuplicateMatches != null)
                    TextButton.icon(
                      onPressed: onViewDuplicateMatches,
                      icon: const Icon(Icons.content_copy_outlined),
                      label: const Text('Xem câu trùng'),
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

class _DetailError extends StatelessWidget {
  const _DetailError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.error_outline, size: 48, color: AppColors.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
