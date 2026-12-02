import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/submission_cubit.dart';
import '../cubit/submission_state.dart';
import '../model/submission_models.dart';

class EditSubmissionScreen extends StatefulWidget {
  const EditSubmissionScreen({required this.sessionId, super.key});

  final int sessionId;

  @override
  State<EditSubmissionScreen> createState() => _EditSubmissionScreenState();
}

class _EditSubmissionScreenState extends State<EditSubmissionScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();
  final List<_EditQuestionController> _questions = <_EditQuestionController>[];
  bool _initialized = false;

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  void _initialize(SubmissionDetail detail) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _titleController.text = detail.title;
    _contentController.text = detail.content ?? '';
    _questions.addAll(
      detail.questions.map(_EditQuestionController.fromQuestion),
    );
  }

  String? _required(String? value) {
    return value?.trim().isEmpty == true
        ? 'Trường này không được để trống.'
        : null;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    final request = UpdateSubmissionRequest(
      title: _titleController.text.trim(),
      content: _contentController.text.trim(),
      questions: _questions.map((draft) {
        return UpdateSubmissionQuestionInput(
          questionId: draft.questionId,
          content: draft.contentController.text.trim(),
          mediaUrls: draft.mediaUrls,
          options: draft.options.indexed.map((entry) {
            final original = entry.$2.original;
            return QuestionOptionInput(
              key: original.key,
              text: entry.$2.controller.text.trim(),
              isCorrect: draft.correctOptionIndex == entry.$1,
              mediaUrl: original.mediaUrl,
              mediaId: original.mediaId,
            );
          }).toList(),
          explanation: draft.explanationController.text.trim(),
          difficulty: draft.difficulty,
          source: draft.source,
          confidence: draft.confidence,
        );
      }).toList(),
    );
    context.read<SubmissionCubit>().updateSubmission(widget.sessionId, request);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SubmissionCubit, SubmissionState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus ||
          previous.message != current.message,
      listener: (context, state) {
        if (state.action != SubmissionAction.update) {
          return;
        }
        if (state.actionStatus == SubmissionActionStatus.failure &&
            state.message != null) {
          AppSnackbar.showError(context, state.message!);
          context.read<SubmissionCubit>().consumeAction();
          return;
        }
        if (state.actionStatus == SubmissionActionStatus.success) {
          AppToast.showSuccess(
            context,
            state.message ?? 'Đã cập nhật phiên đề xuất.',
          );
          context.read<SubmissionCubit>().consumeAction();
          context.pop(true);
        }
      },
      builder: (context, state) {
        final detail = state.detail;
        if (state.status == SubmissionStatus.initial ||
            state.status == SubmissionStatus.loading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state.status == SubmissionStatus.failure || detail == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Sửa đề xuất')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  state.message ?? 'Không thể tải phiên đề xuất.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }
        _initialize(detail);
        if (detail.status.toUpperCase() != 'PENDING') {
          return Scaffold(
            appBar: AppBar(title: const Text('Sửa đề xuất')),
            body: const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Chỉ phiên đang chờ duyệt mới được phép chỉnh sửa.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          );
        }

        final isSaving = state.action == SubmissionAction.update &&
            state.actionStatus == SubmissionActionStatus.loading;
        return Scaffold(
          appBar: AppBar(title: const Text('Sửa đề xuất')),
          body: SafeArea(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  TextFormField(
                    controller: _titleController,
                    enabled: !isSaving,
                    validator: _required,
                    decoration: const InputDecoration(labelText: 'Tiêu đề'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contentController,
                    enabled: !isSaving,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Mô tả chung',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    '${_questions.length} câu hỏi',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 12),
                  ..._questions.indexed.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _EditQuestionCard(
                        number: entry.$1 + 1,
                        draft: entry.$2,
                        enabled: !isSaving,
                        validator: _required,
                        onChanged: () => setState(() {}),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: isSaving ? null : _submit,
                    child: isSaving
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Text('Lưu thay đổi'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _EditQuestionController {
  _EditQuestionController({
    required this.questionId,
    required String content,
    required String explanation,
    required this.options,
    required this.correctOptionIndex,
    required this.mediaUrls,
    required this.difficulty,
    required this.source,
    required this.confidence,
  })  : contentController = TextEditingController(text: content),
        explanationController = TextEditingController(text: explanation);

  factory _EditQuestionController.fromQuestion(SubmissionQuestion question) {
    final options = question.options
        .map(
          (option) => _EditOptionController(
            original: option,
            controller: TextEditingController(text: option.text),
          ),
        )
        .toList();
    final correctIndex =
        options.indexWhere((option) => option.original.isCorrect);
    return _EditQuestionController(
      questionId: question.questionId,
      content: question.content,
      explanation: question.explanation ?? '',
      options: options,
      correctOptionIndex: correctIndex < 0 ? 0 : correctIndex,
      mediaUrls: question.imageUrls,
      difficulty: const <String>{'UNCLASSIFIED', 'EASY', 'MEDIUM', 'HARD'}
              .contains(question.difficulty)
          ? question.difficulty
          : 'UNCLASSIFIED',
      source: question.source == 'LLM' ? 'LLM' : 'HOMO_SAPIENS',
      confidence: question.confidence,
    );
  }

  final int questionId;
  final TextEditingController contentController;
  final TextEditingController explanationController;
  final List<_EditOptionController> options;
  final List<String> mediaUrls;
  int correctOptionIndex;
  String difficulty;
  String source;
  double confidence;

  void dispose() {
    contentController.dispose();
    explanationController.dispose();
    for (final option in options) {
      option.controller.dispose();
    }
  }
}

class _EditOptionController {
  const _EditOptionController({
    required this.original,
    required this.controller,
  });

  final QuestionOptionInput original;
  final TextEditingController controller;
}

class _EditQuestionCard extends StatelessWidget {
  const _EditQuestionCard({
    required this.number,
    required this.draft,
    required this.enabled,
    required this.validator,
    required this.onChanged,
  });

  final int number;
  final _EditQuestionController draft;
  final bool enabled;
  final String? Function(String?) validator;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Câu $number',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: draft.contentController,
              enabled: enabled,
              validator: validator,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Nội dung'),
            ),
            const SizedBox(height: 12),
            ...draft.options.indexed.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextFormField(
                  controller: entry.$2.controller,
                  enabled: enabled,
                  validator: validator,
                  decoration: InputDecoration(
                    labelText: 'Đáp án ${entry.$2.original.key}',
                    prefixIcon: Radio<int>(
                      value: entry.$1,
                      groupValue: draft.correctOptionIndex,
                      onChanged: enabled
                          ? (value) {
                              if (value != null) {
                                draft.correctOptionIndex = value;
                                onChanged();
                              }
                            }
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            TextFormField(
              controller: draft.explanationController,
              enabled: enabled,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Giải thích'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: draft.difficulty,
              decoration: const InputDecoration(labelText: 'Độ khó'),
              items: const <DropdownMenuItem<String>>[
                DropdownMenuItem(
                  value: 'UNCLASSIFIED',
                  child: Text('Chưa phân loại'),
                ),
                DropdownMenuItem(value: 'EASY', child: Text('Dễ')),
                DropdownMenuItem(value: 'MEDIUM', child: Text('Trung bình')),
                DropdownMenuItem(value: 'HARD', child: Text('Khó')),
              ],
              onChanged: enabled
                  ? (value) {
                      if (value != null) {
                        draft.difficulty = value;
                        onChanged();
                      }
                    }
                  : null,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Câu hỏi do AI/LLM tạo'),
              value: draft.source == 'LLM',
              onChanged: enabled
                  ? (value) {
                      draft.source = value ? 'LLM' : 'HOMO_SAPIENS';
                      onChanged();
                    }
                  : null,
            ),
            Text('Độ tự tin: ${draft.confidence.toStringAsFixed(1)}/4'),
            Slider(
              value: draft.confidence.clamp(0, 4),
              min: 0,
              max: 4,
              divisions: 8,
              onChanged: enabled
                  ? (value) {
                      draft.confidence = value;
                      onChanged();
                    }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
