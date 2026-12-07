import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/ai_cubit.dart';
import '../cubit/ai_state.dart';
import '../model/ai_models.dart';

class AiRefineScreen extends StatefulWidget {
  const AiRefineScreen({required this.questionId, super.key});

  final int questionId;

  @override
  State<AiRefineScreen> createState() => _AiRefineScreenState();
}

class _AiRefineScreenState extends State<AiRefineScreen> {
  final TextEditingController _promptController = TextEditingController();
  bool _auditAcknowledged = false;

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AiCubit, AiState>(
      listener: (context, state) {
        final message = state.message;
        if (message == null) return;
        if (state.status == AiStatus.applied) {
          AppSnackbar.showSuccess(context, message);
          context.pop(true);
        } else if (state.status == AiStatus.failure) {
          AppSnackbar.showError(context, message);
        }
      },
      builder: (context, state) {
        final busy = state.status == AiStatus.loading ||
            state.status == AiStatus.streaming;
        return Scaffold(
          appBar: AppBar(title: const Text('AI tinh chỉnh câu hỏi')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              const Text(
                'Yêu cầu chỉnh sửa',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _promptController,
                enabled: !busy,
                minLines: 3,
                maxLines: 6,
                maxLength: 1000,
                decoration: const InputDecoration(
                  hintText:
                      'Ví dụ: Viết lại đề bài rõ ràng và cải thiện các phương án nhiễu.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: busy ? null : () => _refine(stream: false),
                      icon: busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.auto_awesome_rounded),
                      label: const Text('Tinh chỉnh'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: busy ? null : () => _refine(stream: true),
                      icon: const Icon(Icons.stream_rounded),
                      label: const Text('Xem trực tiếp'),
                    ),
                  ),
                ],
              ),
              if (state.status == AiStatus.streaming) ...<Widget>[
                const SizedBox(height: 20),
                const LinearProgressIndicator(),
                const SizedBox(height: 10),
                Text(
                  state.streamMessage.isEmpty
                      ? 'AI đang phân tích câu hỏi…'
                      : state.streamMessage,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
              if (state.result != null) ...<Widget>[
                const SizedBox(height: 22),
                _SuggestionCard(result: state.result!),
                if (state.result!.requiresAuditAcknowledgement)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _auditAcknowledged,
                    onChanged: busy
                        ? null
                        : (value) => setState(
                              () => _auditAcknowledged = value ?? false,
                            ),
                    title: const Text(
                      'Tôi đã tự rà soát các cảnh báo BTProp',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'AI chỉ hỗ trợ; giảng viên chịu trách nhiệm kiểm chứng nội dung trước khi áp dụng.',
                    ),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: busy ? null : () => _apply(approve: false),
                        icon: const Icon(Icons.close_rounded),
                        label: const Text('Loại bỏ'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: busy ||
                                (state.result!.requiresAuditAcknowledgement &&
                                    !_auditAcknowledged)
                            ? null
                            : () => _apply(approve: true),
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Áp dụng'),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _refine({required bool stream}) {
    context.read<AiCubit>().refine(
          questionId: widget.questionId,
          prompt: _promptController.text,
          stream: stream,
        );
  }

  void _apply({required bool approve}) {
    context.read<AiCubit>().apply(
          questionId: widget.questionId,
          approve: approve,
          auditAcknowledged: _auditAcknowledged,
        );
  }
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({required this.result});

  final AiRefineResult result;

  @override
  Widget build(BuildContext context) {
    final warning = result.requiresAuditAcknowledgement;
    return Card(
      color: warning ? AppColors.warningLight : AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Icon(
                  warning
                      ? Icons.warning_amber_rounded
                      : Icons.verified_rounded,
                  color: warning ? AppColors.warning : AppColors.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    warning
                        ? 'Có cảnh báo cần kiểm chứng'
                        : 'Bản đề xuất của AI',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(result.content),
            const SizedBox(height: 12),
            ...result.options.map(
              (option) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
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
            if (result.explanation != null) ...<Widget>[
              const Divider(),
              Text('Giải thích: ${result.explanation}'),
            ],
            if (result.refusalReason != null) ...<Widget>[
              const Divider(),
              Text(
                'AI từ chối: ${result.refusalReason}',
                style: const TextStyle(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              'Độ tin cậy: ${(result.confidenceScore * 100).toStringAsFixed(1)}%'
              '${result.model == null ? '' : ' · ${result.model}'}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            ...result.violations.map(
              (item) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '${item.severity}: ${item.detail}',
                  style: const TextStyle(color: AppColors.error),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
