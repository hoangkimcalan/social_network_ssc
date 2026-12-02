import 'package:flutter/material.dart';

import '../../../core/utilities/app_dialog_action_row.dart';
import '../../academic_management/model/academic_models.dart';
import '../../question_submission/model/submission_models.dart';
import '../model/gamification_models.dart';

typedef Game1FormValue = ({int classId, int count});
typedef Game2FormValue = ({int sessionId, int llmCount, int humanCount});
typedef Game4FormValue = ({int subjectId, int bankSize});
typedef ErrorReviewFormValue = ({
  int questionId,
  int ratingUserId,
  bool confirmed,
  String notes,
});

class Game1Dialog extends StatefulWidget {
  const Game1Dialog({required this.classes, super.key});
  final List<PredictionCourseClass> classes;

  @override
  State<Game1Dialog> createState() => _Game1DialogState();
}

class _Game1DialogState extends State<Game1Dialog> {
  final _count = TextEditingController();
  int? _classId;

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Đoán số người tham gia'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<int>(
                value: _classId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Lớp học phần'),
                items: widget.classes
                    .where((item) => !item.alreadyPredicted)
                    .map((item) => DropdownMenuItem<int>(
                          value: item.id,
                          child: Text(
                            '${item.classCode} · ${item.subjectName}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _classId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _count,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số sinh viên dự đoán',
                  helperText: 'Dự đoán số người sẽ nộp câu hỏi ngày mai',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Gửi dự đoán',
            onCancel: () => Navigator.of(context).pop(),
            onAction: () {
              final classId = _classId;
              final count = int.tryParse(_count.text.trim());
              if (classId == null || count == null) return;
              Navigator.of(context).pop<Game1FormValue>(
                (classId: classId, count: count),
              );
            },
          ),
        ],
      );
}

class Game2Dialog extends StatefulWidget {
  const Game2Dialog({required this.submissions, super.key});
  final List<SubmissionSummary> submissions;

  @override
  State<Game2Dialog> createState() => _Game2DialogState();
}

class _Game2DialogState extends State<Game2Dialog> {
  final _llm = TextEditingController();
  final _human = TextEditingController();
  int? _sessionId;

  @override
  void dispose() {
    _llm.dispose();
    _human.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Đoán số câu được duyệt'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<int>(
                value: _sessionId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Phiên đề xuất'),
                items: widget.submissions
                    .map((item) => DropdownMenuItem<int>(
                          value: item.sessionId,
                          child:
                              Text(item.title, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _sessionId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _llm,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Số câu AI được duyệt'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _human,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                    labelText: 'Số câu tự làm được duyệt'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Gửi dự đoán',
            onCancel: () => Navigator.of(context).pop(),
            onAction: () {
              final sessionId = _sessionId;
              final llm = int.tryParse(_llm.text.trim());
              final human = int.tryParse(_human.text.trim());
              if (sessionId == null || llm == null || human == null) return;
              Navigator.of(context).pop<Game2FormValue>(
                (sessionId: sessionId, llmCount: llm, humanCount: human),
              );
            },
          ),
        ],
      );
}

class Game4Dialog extends StatefulWidget {
  const Game4Dialog({required this.subjects, super.key});
  final List<SubjectCatalogItem> subjects;

  @override
  State<Game4Dialog> createState() => _Game4DialogState();
}

class _Game4DialogState extends State<Game4Dialog> {
  final _size = TextEditingController();
  int? _subjectId;

  @override
  void dispose() {
    _size.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Đoán quy mô ngân hàng đề'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<int>(
                value: _subjectId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Môn học'),
                items: widget.subjects
                    .map((item) => DropdownMenuItem<int>(
                          value: item.id,
                          child: Text(
                            '${item.code} · ${item.name}',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _subjectId = value),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _size,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số câu hỏi dự đoán',
                  helperText: 'Mỗi người chỉ được đoán một lần',
                ),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Gửi dự đoán',
            onCancel: () => Navigator.of(context).pop(),
            onAction: () {
              final subjectId = _subjectId;
              final size = int.tryParse(_size.text.trim());
              if (subjectId == null || size == null) return;
              Navigator.of(context).pop<Game4FormValue>(
                (subjectId: subjectId, bankSize: size),
              );
            },
          ),
        ],
      );
}

class Game6Dialog extends StatefulWidget {
  const Game6Dialog({required this.session, super.key});
  final Game6Session session;

  @override
  State<Game6Dialog> createState() => _Game6DialogState();
}

class _Game6DialogState extends State<Game6Dialog> {
  final Set<int> _selected = <int>{};

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Câu nào do AI tạo?'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: widget.session.questions.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final question = widget.session.questions[index];
              return CheckboxListTile(
                value: _selected.contains(question.id),
                contentPadding: EdgeInsets.zero,
                title: Text('Câu ${index + 1}'),
                subtitle: Text(
                  question.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                onChanged: (value) => setState(() {
                  value == true
                      ? _selected.add(question.id)
                      : _selected.remove(question.id);
                }),
              );
            },
          ),
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Nộp một lần',
            onCancel: () => Navigator.of(context).pop(),
            onAction: () => Navigator.of(context).pop<List<int>>(
              _selected.toList(growable: false),
            ),
          ),
        ],
      );
}

class ErrorReviewDialog extends StatefulWidget {
  const ErrorReviewDialog({super.key});

  @override
  State<ErrorReviewDialog> createState() => _ErrorReviewDialogState();
}

class _ErrorReviewDialogState extends State<ErrorReviewDialog> {
  final _questionId = TextEditingController();
  final _ratingUserId = TextEditingController();
  final _notes = TextEditingController();
  bool _confirmed = true;

  @override
  void dispose() {
    _questionId.dispose();
    _ratingUserId.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Thẩm định báo lỗi Game 5'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Text(
                'Swagger hiện chưa có API danh sách báo lỗi; dùng ID từ chi tiết đánh giá câu hỏi.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _questionId,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'ID câu hỏi'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ratingUserId,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'ID người báo lỗi'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Xác nhận câu hỏi có lỗi'),
                value: _confirmed,
                onChanged: (value) => setState(() => _confirmed = value),
              ),
              TextField(
                controller: _notes,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Ghi chú'),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Xác nhận',
            onCancel: () => Navigator.of(context).pop(),
            onAction: () {
              final questionId = int.tryParse(_questionId.text.trim());
              final userId = int.tryParse(_ratingUserId.text.trim());
              if (questionId == null || userId == null) return;
              Navigator.of(context).pop<ErrorReviewFormValue>((
                questionId: questionId,
                ratingUserId: userId,
                confirmed: _confirmed,
                notes: _notes.text.trim(),
              ));
            },
          ),
        ],
      );
}
