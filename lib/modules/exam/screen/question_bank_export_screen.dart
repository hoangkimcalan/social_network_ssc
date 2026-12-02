import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/exam_cubit.dart';
import '../cubit/exam_state.dart';

class QuestionBankExportScreen extends StatefulWidget {
  const QuestionBankExportScreen({super.key});

  @override
  State<QuestionBankExportScreen> createState() =>
      _QuestionBankExportScreenState();
}

class _QuestionBankExportScreenState extends State<QuestionBankExportScreen> {
  int? _subjectId;
  String _format = 'pdf';
  bool _includeAnswers = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Xuất ngân hàng câu hỏi')),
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
              builder: (dialogContext) => AlertDialog(
                title: const Text('Tài liệu đã sẵn sàng'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${result.questionCount} câu · '
                      '${result.fileSizeMb.toStringAsFixed(2)} MB',
                    ),
                    const SizedBox(height: 10),
                    const Text('Liên kết tải có thời hạn:'),
                    const SizedBox(height: 5),
                    SelectableText(result.downloadUrl),
                  ],
                ),
                actions: <Widget>[
                  AppDialogActionRow(
                    cancelLabel: 'Đóng',
                    actionLabel: 'Sao chép',
                    onCancel: () => Navigator.of(dialogContext).pop(),
                    onAction: () async {
                      await Clipboard.setData(
                        ClipboardData(text: result.downloadUrl),
                      );
                      if (dialogContext.mounted) {
                        AppSnackbar.showSuccess(
                          dialogContext,
                          'Đã sao chép liên kết tải.',
                        );
                      }
                    },
                  ),
                ],
              ),
            );
            if (context.mounted) context.read<ExamCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.status == ExamStatus.loading && state.subjects.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.subjects.isEmpty) {
            return Center(
              child: OutlinedButton.icon(
                onPressed: () => context.read<ExamCubit>().prepareGenerator(),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(state.message ?? 'Tải lại danh sách môn học'),
              ),
            );
          }
          final exporting = state.action == ExamAction.export &&
              state.actionStatus == ExamActionStatus.loading;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.info_outline_rounded, color: AppColors.primary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Xuất tài liệu ôn tập gồm các câu hỏi của môn học. '
                        'Liên kết tải do máy chủ tạo sẽ hết hạn.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<int>(
                value: _subjectId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Môn học'),
                items: state.subjects
                    .map(
                      (item) => DropdownMenuItem<int>(
                        value: item.id,
                        child: Text('${item.code} · ${item.name}'),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _subjectId = value),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _format,
                decoration: const InputDecoration(labelText: 'Định dạng'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'pdf', child: Text('PDF')),
                  DropdownMenuItem(value: 'xlsx', child: Text('Excel')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _format = value);
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Kèm đáp án và lời giải'),
                value: _includeAnswers,
                onChanged: (value) => setState(() => _includeAnswers = value),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: FilledButton.icon(
                  onPressed: exporting || _subjectId == null
                      ? null
                      : () => context.read<ExamCubit>().exportQuestions(
                            subjectId: _subjectId!,
                            format: _format,
                            includeAnswer: _includeAnswers,
                          ),
                  icon: exporting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_rounded),
                  label: const Text('Tạo file xuất'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
