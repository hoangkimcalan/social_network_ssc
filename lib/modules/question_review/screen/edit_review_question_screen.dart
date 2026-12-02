import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../academic_management/cubit/course_class_state.dart';
import '../../academic_management/cubit/subject_catalog_cubit.dart';
import '../../academic_management/cubit/subject_catalog_state.dart';
import '../../academic_management/model/academic_models.dart';
import '../cubit/question_review_cubit.dart';
import '../cubit/question_review_state.dart';
import '../model/question_review_models.dart';

class EditReviewQuestionScreen extends StatefulWidget {
  const EditReviewQuestionScreen({
    required this.sessionId,
    required this.questionId,
    super.key,
  });

  final int sessionId;
  final int questionId;

  @override
  State<EditReviewQuestionScreen> createState() =>
      _EditReviewQuestionScreenState();
}

class _EditReviewQuestionScreenState extends State<EditReviewQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contentController = TextEditingController();
  final _explanationController = TextEditingController();
  final List<_OptionEditor> _options = <_OptionEditor>[];

  bool _initialized = false;
  bool _topicChanged = false;
  bool _autoApprove = false;
  int? _topicId;
  int? _loadedSubjectId;
  String _difficulty = 'UNCLASSIFIED';
  String? _correctKey;

  @override
  void dispose() {
    _contentController.dispose();
    _explanationController.dispose();
    for (final option in _options) {
      option.dispose();
    }
    super.dispose();
  }

  void _initialize(ReviewQuestion question) {
    if (_initialized) {
      return;
    }
    _initialized = true;
    _contentController.text = question.content;
    _explanationController.text = question.explanation ?? '';
    _difficulty = question.difficulty;
    _topicId = question.topicId;
    _autoApprove = question.status.toUpperCase() == 'APPROVED';
    _correctKey = question.correctAnswer.isNotEmpty
        ? question.correctAnswer
        : _correctOptionKey(question.options);
    _options.addAll(
      question.options.map(
        (option) => _OptionEditor(
          keyValue: option.key,
          text: option.text,
          mediaUrl: option.mediaUrl,
          mediaId: option.mediaId,
        ),
      ),
    );
    while (_options.length < 2) {
      _options.add(
        _OptionEditor(
          keyValue: String.fromCharCode(65 + _options.length),
          text: '',
        ),
      );
    }
    _correctKey ??= _options.first.keyValue;
  }

  String? _correctOptionKey(List<ReviewQuestionOption> options) {
    for (final option in options) {
      if (option.isCorrect) {
        return option.key;
      }
    }
    return null;
  }

  void _addOption() {
    if (_options.length >= 26) {
      return;
    }
    final usedKeys = _options.map((option) => option.keyValue).toSet();
    String? nextKey;
    for (var code = 65; code <= 90; code++) {
      final candidate = String.fromCharCode(code);
      if (!usedKeys.contains(candidate)) {
        nextKey = candidate;
        break;
      }
    }
    if (nextKey == null) {
      return;
    }
    setState(() {
      _options.add(
        _OptionEditor(
          keyValue: nextKey!,
          text: '',
        ),
      );
    });
  }

  void _removeOption(int index) {
    if (_options.length <= 2) {
      return;
    }
    setState(() {
      final removed = _options.removeAt(index);
      if (_correctKey == removed.keyValue) {
        _correctKey = _options.first.keyValue;
      }
      removed.dispose();
    });
  }

  void _submit(BuildContext context) {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final request = EditReviewQuestionRequest(
      topicId: _topicChanged ? _topicId : null,
      clearTopic: _topicChanged && _topicId == null ? true : null,
      content: _contentController.text,
      options: _options
          .map(
            (option) => EditQuestionOption(
              key: option.keyValue,
              text: option.textController.text,
              isCorrect: option.keyValue == _correctKey,
              mediaUrl: option.mediaUrl,
              mediaId: option.mediaId,
            ),
          )
          .toList(growable: false),
      explanation: _explanationController.text,
      difficulty: _difficulty,
      autoApprove: _autoApprove,
    );
    context.read<QuestionReviewCubit>().updateQuestion(
          questionId: widget.questionId,
          request: request,
        );
  }

  ReviewQuestion? _findQuestion(List<ReviewQuestion> questions) {
    for (final question in questions) {
      if (question.questionId == widget.questionId) {
        return question;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: <BlocListener<dynamic, dynamic>>[
        BlocListener<QuestionReviewCubit, QuestionReviewState>(
          listenWhen: (previous, current) =>
              previous.detail?.subjectId != current.detail?.subjectId ||
              previous.actionStatus != current.actionStatus,
          listener: (context, state) {
            final subjectId = state.detail?.subjectId;
            if (subjectId != null &&
                subjectId > 0 &&
                subjectId != _loadedSubjectId) {
              _loadedSubjectId = subjectId;
              context
                  .read<SubjectCatalogCubit>()
                  .loadTopics(subjectId, canManage: true);
            }
            if (state.action == QuestionReviewAction.updateQuestion &&
                state.actionStatus == QuestionReviewActionStatus.failure &&
                state.message != null) {
              AppSnackbar.showError(context, state.message!);
              context.read<QuestionReviewCubit>().consumeAction();
            } else if (state.action == QuestionReviewAction.updateQuestion &&
                state.actionStatus == QuestionReviewActionStatus.success) {
              context.read<QuestionReviewCubit>().consumeAction();
              context.pop(true);
            }
          },
        ),
      ],
      child: Scaffold(
        appBar: AppBar(title: const Text('Chỉnh sửa câu hỏi')),
        body: BlocBuilder<QuestionReviewCubit, QuestionReviewState>(
          builder: (context, state) {
            if (state.status == QuestionReviewStatus.initial ||
                state.status == QuestionReviewStatus.loading) {
              return const Center(child: CircularProgressIndicator());
            }
            if (state.status == QuestionReviewStatus.failure ||
                state.detail == null) {
              return _EditLoadError(
                message: state.message ?? 'Không thể tải câu hỏi.',
                onRetry: () => context
                    .read<QuestionReviewCubit>()
                    .loadDetail(widget.sessionId),
              );
            }
            if (state.detail!.isReadOnly) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Phiên đã chốt nên câu hỏi chỉ có thể xem, không thể chỉnh sửa.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final question = _findQuestion(state.detail!.questions);
            if (question == null) {
              return const Center(child: Text('Không tìm thấy câu hỏi.'));
            }
            _initialize(question);
            final isSaving =
                state.action == QuestionReviewAction.updateQuestion &&
                    state.actionStatus == QuestionReviewActionStatus.loading;
            return BlocBuilder<SubjectCatalogCubit, SubjectCatalogState>(
              builder: (context, topicState) => _buildForm(
                context,
                question,
                topicState,
                isSaving,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    ReviewQuestion question,
    SubjectCatalogState topicState,
    bool isSaving,
  ) {
    final topics = <SubjectTopic>[...topicState.topics];
    if (question.topicId != null &&
        topics.every((topic) => topic.id != question.topicId)) {
      topics.insert(
        0,
        SubjectTopic(
          id: question.topicId!,
          name: question.topicName ?? 'Chủ đề hiện tại',
          active: false,
        ),
      );
    }
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: <Widget>[
          TextFormField(
            controller: _contentController,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Nội dung câu hỏi',
              alignLabelWithHint: true,
            ),
            validator: (value) => value?.trim().isEmpty == true
                ? 'Nội dung câu hỏi không được để trống.'
                : null,
          ),
          const SizedBox(height: 16),
          if (topicState.topicStatus == AcademicLoadStatus.loading)
            const LinearProgressIndicator()
          else
            DropdownButtonFormField<int>(
              value: _topicId,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Chủ đề'),
              hint: const Text('Chưa gán chủ đề'),
              items: topics
                  .map(
                    (topic) => DropdownMenuItem<int>(
                      value: topic.id,
                      child: Text(topic.name),
                    ),
                  )
                  .toList(growable: false),
              onChanged: isSaving
                  ? null
                  : (value) {
                      setState(() {
                        _topicId = value;
                        _topicChanged = true;
                      });
                    },
            ),
          if (_topicId != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: isSaving
                    ? null
                    : () {
                        setState(() {
                          _topicId = null;
                          _topicChanged = true;
                        });
                      },
                child: const Text('Gỡ chủ đề'),
              ),
            ),
          if (topicState.topicStatus == AcademicLoadStatus.failure)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Không tải được danh sách chủ đề. Bạn vẫn có thể sửa các nội dung khác.',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              const Expanded(
                child: Text(
                  'Các phương án',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              TextButton.icon(
                onPressed: isSaving ? null : _addOption,
                icon: const Icon(Icons.add),
                label: const Text('Thêm'),
              ),
            ],
          ),
          ..._options.indexed.map(
            (entry) => _OptionField(
              editor: entry.$2,
              selected: entry.$2.keyValue == _correctKey,
              canRemove: _options.length > 2,
              enabled: !isSaving,
              onSelected: () {
                setState(() => _correctKey = entry.$2.keyValue);
              },
              onRemove: () => _removeOption(entry.$1),
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _explanationController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: 'Giải thích',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _difficulty,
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
            onChanged: isSaving
                ? null
                : (value) {
                    if (value != null) {
                      setState(() => _difficulty = value);
                    }
                  },
          ),
          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('Phê duyệt sau khi lưu'),
            subtitle: const Text(
              'Tắt tùy chọn này sẽ đưa câu hỏi về trạng thái chờ duyệt.',
            ),
            value: _autoApprove,
            onChanged: isSaving
                ? null
                : (value) => setState(() => _autoApprove = value),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: isSaving ? null : () => _submit(context),
            icon: isSaving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: const Text('Lưu thay đổi'),
          ),
        ],
      ),
    );
  }
}

class _OptionEditor {
  _OptionEditor({
    required this.keyValue,
    required String text,
    this.mediaUrl,
    this.mediaId,
  }) : textController = TextEditingController(text: text);

  final String keyValue;
  final TextEditingController textController;
  final String? mediaUrl;
  final int? mediaId;

  void dispose() => textController.dispose();
}

class _OptionField extends StatelessWidget {
  const _OptionField({
    required this.editor,
    required this.selected,
    required this.canRemove,
    required this.enabled,
    required this.onSelected,
    required this.onRemove,
  });

  final _OptionEditor editor;
  final bool selected;
  final bool canRemove;
  final bool enabled;
  final VoidCallback onSelected;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Radio<String>(
            value: editor.keyValue,
            groupValue: selected ? editor.keyValue : null,
            onChanged: enabled ? (_) => onSelected() : null,
          ),
          Expanded(
            child: TextFormField(
              controller: editor.textController,
              enabled: enabled,
              decoration:
                  InputDecoration(labelText: 'Đáp án ${editor.keyValue}'),
              validator: (value) => value?.trim().isEmpty == true
                  ? 'Nội dung đáp án không được để trống.'
                  : null,
            ),
          ),
          IconButton(
            onPressed: enabled && canRemove ? onRemove : null,
            tooltip: 'Xóa phương án',
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
    );
  }
}

class _EditLoadError extends StatelessWidget {
  const _EditLoadError({required this.message, required this.onRetry});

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
