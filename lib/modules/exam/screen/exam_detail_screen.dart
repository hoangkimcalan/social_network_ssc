import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/exam_cubit.dart';
import '../cubit/exam_state.dart';
import '../model/exam_models.dart';

class ExamDetailScreen extends StatelessWidget {
  const ExamDetailScreen({required this.examId, super.key});
  final int examId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết đề thi'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Xuất đề',
            onPressed: () => _showExportOptions(context),
            icon: const Icon(Icons.download_outlined),
          ),
        ],
      ),
      body: BlocConsumer<ExamCubit, ExamState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus,
        listener: (context, state) async {
          if (state.actionStatus == ExamActionStatus.failure &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<ExamCubit>().consumeAction();
          } else if (state.action == ExamAction.export &&
              state.actionStatus == ExamActionStatus.success &&
              state.exportResult != null) {
            final result = state.exportResult!;
            await showDialog<void>(
              context: context,
              builder: (_) => _ExportResultDialog(result: result),
            );
            if (context.mounted) context.read<ExamCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.status == ExamStatus.loading && state.detail == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final detail = state.detail;
          if (detail == null) {
            return Center(
              child: OutlinedButton.icon(
                onPressed: () => context.read<ExamCubit>().loadDetail(examId),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(state.message ?? 'Tải lại đề thi'),
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () => context.read<ExamCubit>().loadDetail(examId),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
              children: <Widget>[
                _ExamHeader(detail: detail),
                const SizedBox(height: 12),
                ...detail.questions.map(
                  (question) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ExamQuestionCard(question: question),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showExportOptions(BuildContext context) async {
    var format = 'pdf';
    var includeAnswers = false;
    final options = await showDialog<({String format, bool includeAnswers})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Xuất đề thi'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: format,
                decoration: const InputDecoration(labelText: 'Định dạng'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                  DropdownMenuItem(value: 'xlsx', child: Text('Excel')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => format = value);
                },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kèm đáp án'),
                value: includeAnswers,
                onChanged: (value) => setState(() => includeAnswers = value),
              ),
            ],
          ),
          actions: <Widget>[
            AppDialogActionRow(
              cancelLabel: 'Hủy',
              actionLabel: 'Xuất đề',
              onCancel: () => Navigator.of(dialogContext).pop(),
              onAction: () => Navigator.of(dialogContext).pop(
                (format: format, includeAnswers: includeAnswers),
              ),
            ),
          ],
        ),
      ),
    );
    if (options != null && context.mounted) {
      await context.read<ExamCubit>().exportExam(
            examId,
            format: options.format,
            includeAnswerKey: options.includeAnswers,
          );
    }
  }
}

class _ExamHeader extends StatelessWidget {
  const _ExamHeader({required this.detail});
  final ExamDetail detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              detail.title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(detail.subjectName),
            const SizedBox(height: 10),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: <Widget>[
                Chip(label: Text('${detail.questionCount} câu')),
                Chip(label: Text('Dễ ${detail.statistic.easy}')),
                Chip(label: Text('Trung bình ${detail.statistic.medium}')),
                Chip(label: Text('Khó ${detail.statistic.hard}')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ExamQuestionCard extends StatelessWidget {
  const _ExamQuestionCard({required this.question});
  final ExamQuestion question;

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
                    'Câu ${question.order}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  _difficultyLabel(question.difficulty),
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(question.content),
            const SizedBox(height: 8),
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
                      size: 19,
                      color: option.isCorrect
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(child: Text('${option.key}. ${option.text}')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Chủ đề: ${question.topic}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  String _difficultyLabel(String value) => switch (value.toUpperCase()) {
        'EASY' => 'Dễ',
        'MEDIUM' => 'Trung bình',
        'HARD' => 'Khó',
        _ => 'Chưa phân loại',
      };
}

class _ExportResultDialog extends StatelessWidget {
  const _ExportResultDialog({required this.result});
  final ExportResult result;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('File đã sẵn sàng'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
              '${result.questionCount} câu · ${result.fileSizeMb.toStringAsFixed(2)} MB'),
          const SizedBox(height: 10),
          const Text('Liên kết tải có thời hạn:'),
          const SizedBox(height: 4),
          SelectableText(result.downloadUrl),
        ],
      ),
      actions: <Widget>[
        AppDialogActionRow(
          cancelLabel: 'Đóng',
          actionLabel: 'Sao chép',
          onCancel: () => Navigator.of(context).pop(),
          onAction: () async {
            await Clipboard.setData(ClipboardData(text: result.downloadUrl));
            if (context.mounted) {
              AppSnackbar.showSuccess(context, 'Đã sao chép liên kết tải.');
            }
          },
        ),
      ],
    );
  }
}
