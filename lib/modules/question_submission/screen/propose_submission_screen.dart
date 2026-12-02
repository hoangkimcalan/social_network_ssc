import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/submission_cubit.dart';
import '../cubit/submission_state.dart';
import '../model/submission_models.dart';

class ProposeSubmissionScreen extends StatefulWidget {
  const ProposeSubmissionScreen({super.key});

  @override
  State<ProposeSubmissionScreen> createState() =>
      _ProposeSubmissionScreenState();
}

class _ProposeSubmissionScreenState extends State<ProposeSubmissionScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _sourceUrlController = TextEditingController();
  final List<_QuestionDraftController> _questions =
      List<_QuestionDraftController>.generate(
    3,
    (_) => _QuestionDraftController(),
  );

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _sourceUrlController.dispose();
    for (final question in _questions) {
      question.dispose();
    }
    super.dispose();
  }

  void _addQuestion() {
    setState(() => _questions.add(_QuestionDraftController()));
  }

  void _removeQuestion(int index) {
    if (_questions.length <= 3) {
      return;
    }
    final removed = _questions.removeAt(index);
    removed.dispose();
    setState(() {});
  }

  String? _required(String? value) {
    return value?.trim().isEmpty == true
        ? 'Trường này không được để trống.'
        : null;
  }

  String? _optionalUrl(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !uri.hasScheme ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return 'URL phải bắt đầu bằng http:// hoặc https://.';
    }
    return null;
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true) {
      return;
    }
    final courseClassId =
        context.read<SubmissionCubit>().state.selectedCourseClassId;
    if (courseClassId == null) {
      return;
    }
    final request = ProposeSessionRequest(
      title: _titleController.text.trim(),
      courseClassId: courseClassId,
      content: _descriptionController.text.trim(),
      sourceUrl: _sourceUrlController.text.trim(),
      questions: _questions.map((draft) {
        return ProposedQuestionInput(
          content: draft.contentController.text.trim(),
          explanation: draft.explanationController.text.trim(),
          difficulty: draft.difficulty,
          llmGenerated: draft.llmGenerated,
          confidence: draft.confidence,
          options: draft.optionControllers.indexed.map((entry) {
            return QuestionOptionInput(
              key: String.fromCharCode(65 + entry.$1),
              text: entry.$2.text.trim(),
              isCorrect: draft.correctOptionIndex == entry.$1,
            );
          }).toList(),
        );
      }).toList(),
    );
    context.read<SubmissionCubit>().proposeSession(request);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SubmissionCubit, SubmissionState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus ||
          previous.message != current.message,
      listener: (context, state) {
        if (state.action != SubmissionAction.propose) {
          return;
        }
        if (state.actionStatus == SubmissionActionStatus.failure &&
            state.message != null) {
          AppSnackbar.showError(context, state.message!);
          context.read<SubmissionCubit>().consumeAction();
          return;
        }
        if (state.actionStatus == SubmissionActionStatus.success &&
            state.proposeResult != null) {
          AppToast.showSuccess(
            context,
            state.message ?? 'Đã gửi đề xuất câu hỏi.',
          );
          final sessionId = state.proposeResult!.sessionId;
          context.read<SubmissionCubit>().consumeAction();
          context.pushReplacement(AppRoutes.submissionDetail(sessionId));
        }
      },
      builder: (context, state) {
        final isSubmitting = state.action == SubmissionAction.propose &&
            state.actionStatus == SubmissionActionStatus.loading;
        final canSubmit = state.courseClassStatus == CourseClassStatus.success;
        return Scaffold(
          appBar: AppBar(title: const Text('Tạo đề xuất câu hỏi')),
          body: SafeArea(
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  TextFormField(
                    controller: _titleController,
                    enabled: !isSubmitting,
                    validator: _required,
                    decoration: const InputDecoration(
                      labelText: 'Tiêu đề phiên',
                      prefixIcon: Icon(Icons.title_rounded),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _CourseClassField(
                    state: state,
                    enabled: !isSubmitting,
                    onChanged:
                        context.read<SubmissionCubit>().selectCourseClass,
                    onRetry: context
                        .read<SubmissionCubit>()
                        .loadEnrolledCourseClasses,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    enabled: !isSubmitting,
                    minLines: 2,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Mô tả chung (không bắt buộc)',
                      alignLabelWithHint: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _sourceUrlController,
                    enabled: !isSubmitting,
                    validator: _optionalUrl,
                    keyboardType: TextInputType.url,
                    decoration: const InputDecoration(
                      labelText: 'URL nguồn tham khảo (không bắt buộc)',
                      prefixIcon: Icon(Icons.link_rounded),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          'Danh sách câu hỏi',
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      Text('${_questions.length} câu'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ..._questions.indexed.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _QuestionEditor(
                        number: entry.$1 + 1,
                        draft: entry.$2,
                        enabled: !isSubmitting,
                        canRemove: _questions.length > 3,
                        onRemove: () => _removeQuestion(entry.$1),
                        onChanged: () => setState(() {}),
                        requiredValidator: _required,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: isSubmitting ? null : _addQuestion,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Thêm câu hỏi'),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: isSubmitting || !canSubmit ? null : _submit,
                    child: isSubmitting
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.white,
                            ),
                          )
                        : const Text('Gửi đề xuất'),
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

class _CourseClassField extends StatelessWidget {
  const _CourseClassField({
    required this.state,
    required this.enabled,
    required this.onChanged,
    required this.onRetry,
  });

  final SubmissionState state;
  final bool enabled;
  final ValueChanged<int?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    switch (state.courseClassStatus) {
      case CourseClassStatus.initial:
      case CourseClassStatus.loading:
        return const InputDecorator(
          decoration: InputDecoration(
            labelText: 'Lớp học phần',
            prefixIcon: Icon(Icons.class_outlined),
          ),
          child: Row(
            children: <Widget>[
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Text('Đang tải lớp học phần...'),
            ],
          ),
        );
      case CourseClassStatus.empty:
        return const InputDecorator(
          decoration: InputDecoration(
            labelText: 'Lớp học phần',
            prefixIcon: Icon(Icons.class_outlined),
          ),
          child: Text(
            'Bạn chưa có lớp học phần đang mở đề xuất câu hỏi.',
          ),
        );
      case CourseClassStatus.failure:
        return InputDecorator(
          decoration: const InputDecoration(
            labelText: 'Lớp học phần',
            prefixIcon: Icon(Icons.error_outline_rounded),
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  state.courseClassMessage ??
                      'Không thể tải danh sách lớp học phần.',
                ),
              ),
              TextButton(onPressed: onRetry, child: const Text('Thử lại')),
            ],
          ),
        );
      case CourseClassStatus.success:
        return DropdownButtonFormField<int>(
          value: state.selectedCourseClassId,
          isExpanded: true,
          validator: (value) =>
              value == null ? 'Vui lòng chọn lớp học phần.' : null,
          decoration: const InputDecoration(
            labelText: 'Lớp học phần',
            prefixIcon: Icon(Icons.class_outlined),
          ),
          hint: const Text('Chọn lớp học phần'),
          items: state.courseClasses.map((courseClass) {
            final subject = courseClass.subjectName.isEmpty
                ? courseClass.subjectCode
                : '${courseClass.subjectCode} - ${courseClass.subjectName}';
            return DropdownMenuItem<int>(
              value: courseClass.courseClassId,
              child: Text(
                '$subject · Lớp ${courseClass.classCode} · ${courseClass.semesterName}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: enabled ? onChanged : null,
        );
    }
  }
}

class _QuestionDraftController {
  _QuestionDraftController()
      : optionControllers = List<TextEditingController>.generate(
          4,
          (_) => TextEditingController(),
        );

  final TextEditingController contentController = TextEditingController();
  final TextEditingController explanationController = TextEditingController();
  final List<TextEditingController> optionControllers;
  int correctOptionIndex = 0;
  bool llmGenerated = false;
  double confidence = 3;
  String difficulty = 'UNCLASSIFIED';

  void dispose() {
    contentController.dispose();
    explanationController.dispose();
    for (final controller in optionControllers) {
      controller.dispose();
    }
  }
}

class _QuestionEditor extends StatelessWidget {
  const _QuestionEditor({
    required this.number,
    required this.draft,
    required this.enabled,
    required this.canRemove,
    required this.onRemove,
    required this.onChanged,
    required this.requiredValidator,
  });

  final int number;
  final _QuestionDraftController draft;
  final bool enabled;
  final bool canRemove;
  final VoidCallback onRemove;
  final VoidCallback onChanged;
  final String? Function(String?) requiredValidator;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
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
                if (canRemove)
                  IconButton(
                    tooltip: 'Xóa câu hỏi',
                    onPressed: enabled ? onRemove : null,
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: draft.contentController,
              enabled: enabled,
              validator: requiredValidator,
              minLines: 2,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Nội dung câu hỏi',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            ...draft.optionControllers.indexed.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextFormField(
                  controller: entry.$2,
                  enabled: enabled,
                  validator: requiredValidator,
                  decoration: InputDecoration(
                    labelText: 'Đáp án ${String.fromCharCode(65 + entry.$1)}',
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
            const Text(
              'Chọn nút tròn cạnh đáp án đúng.',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: draft.explanationController,
              enabled: enabled,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Giải thích (không bắt buộc)',
              ),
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
              subtitle: const Text(
                'Thông tin này được backend ẩn với giảng viên.',
              ),
              value: draft.llmGenerated,
              onChanged: enabled
                  ? (value) {
                      draft.llmGenerated = value;
                      onChanged();
                    }
                  : null,
            ),
            Text('Độ tự tin: ${draft.confidence.toStringAsFixed(1)}/4'),
            Slider(
              value: draft.confidence,
              min: 0,
              max: 4,
              divisions: 8,
              label: draft.confidence.toStringAsFixed(1),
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
