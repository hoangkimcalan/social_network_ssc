import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/submission_cubit.dart';
import '../cubit/submission_state.dart';
import '../model/submission_models.dart';
import '../utilities/submission_status_badge.dart';

class SubmissionDetailScreen extends StatelessWidget {
  const SubmissionDetailScreen({required this.sessionId, super.key});

  final int sessionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chi tiết đề xuất')),
      body: BlocBuilder<SubmissionCubit, SubmissionState>(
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
                _SessionOverview(detail: detail),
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
  const _SessionOverview({required this.detail});

  final SubmissionDetail detail;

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
          ],
        ),
      ),
    );
  }
}

class _QuestionCard extends StatelessWidget {
  const _QuestionCard({required this.number, required this.question});

  final int number;
  final SubmissionQuestion question;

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
          ],
        ),
      ),
    );
  }
}
