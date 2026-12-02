import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/exam_cubit.dart';
import '../cubit/exam_state.dart';
import '../model/exam_models.dart';

class GenerateExamScreen extends StatefulWidget {
  const GenerateExamScreen({super.key});

  @override
  State<GenerateExamScreen> createState() => _GenerateExamScreenState();
}

class _GenerateExamScreenState extends State<GenerateExamScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _countController = TextEditingController(text: '40');
  final _easyController = TextEditingController(text: '30');
  final _mediumController = TextEditingController(text: '50');
  final _hardController = TextEditingController(text: '20');
  int? _subjectId;
  final Set<int> _classIds = <int>{};
  bool _shuffleOptions = true;
  bool _includeAnswers = false;

  @override
  void dispose() {
    _titleController.dispose();
    _countController.dispose();
    _easyController.dispose();
    _mediumController.dispose();
    _hardController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tạo đề thi')),
      body: BlocConsumer<ExamCubit, ExamState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus,
        listener: (context, state) {
          if (state.actionStatus == ExamActionStatus.failure &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<ExamCubit>().consumeAction();
          } else if (state.action == ExamAction.generate &&
              state.actionStatus == ExamActionStatus.success &&
              state.detail != null) {
            final examId = state.detail!.id;
            context.read<ExamCubit>().consumeAction();
            context.go(AppRoutes.examDetail(examId));
          }
        },
        builder: (context, state) {
          if (state.status == ExamStatus.loading && state.subjects.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == ExamStatus.failure && state.subjects.isEmpty) {
            return Center(
              child: OutlinedButton.icon(
                onPressed: () => context.read<ExamCubit>().prepareGenerator(),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(state.message ?? 'Tải lại dữ liệu'),
              ),
            );
          }
          final classes = state.courseClasses
              .where(
                  (item) => _subjectId == null || item.subjectId == _subjectId)
              .toList();
          final submitting = state.action == ExamAction.generate &&
              state.actionStatus == ExamActionStatus.loading;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
              children: <Widget>[
                DropdownButtonFormField<int>(
                  value: _subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Môn học *'),
                  items: state.subjects
                      .map(
                        (item) => DropdownMenuItem<int>(
                          value: item.id,
                          child: Text('${item.code} · ${item.name}'),
                        ),
                      )
                      .toList(),
                  validator: (value) =>
                      value == null ? 'Vui lòng chọn môn học.' : null,
                  onChanged: (value) {
                    setState(() {
                      _subjectId = value;
                      _classIds.clear();
                    });
                    if (value != null) {
                      context.read<ExamCubit>().loadBankSummary(value);
                    }
                  },
                ),
                if (state.bankSummary != null) ...<Widget>[
                  const SizedBox(height: 12),
                  _BankSummaryCard(value: state.bankSummary!),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: 'Tiêu đề đề thi (không bắt buộc)',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _countController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Số câu hỏi *'),
                  validator: _positiveNumberValidator,
                ),
                const SizedBox(height: 18),
                const Text(
                  'Tỷ lệ độ khó (%)',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(
                        child: _PercentField(
                            label: 'Dễ', controller: _easyController)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _PercentField(
                            label: 'Trung bình',
                            controller: _mediumController)),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _PercentField(
                            label: 'Khó', controller: _hardController)),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Lớp áp dụng *',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                if (_subjectId == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Chọn môn học để xem các lớp phù hợp.'),
                  )
                else if (classes.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text('Không có lớp đang hoạt động cho môn này.'),
                  )
                else
                  ...classes.map(
                    (item) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _classIds.contains(item.id),
                      title: Text('${item.classCode} · ${item.subjectCode}'),
                      subtitle: Text(item.semesterName),
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _classIds.add(item.id);
                          } else {
                            _classIds.remove(item.id);
                          }
                        });
                      },
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _shuffleOptions,
                  title: const Text('Đảo thứ tự đáp án'),
                  onChanged: (value) => setState(() => _shuffleOptions = value),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: _includeAnswers,
                  title: const Text('Tạo kèm bảng đáp án'),
                  onChanged: (value) => setState(() => _includeAnswers = value),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: submitting ? null : () => _submit(context),
                    icon: submitting
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: const Text('Tự động tạo đề'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _positiveNumberValidator(String? value) {
    final number = int.tryParse(value?.trim() ?? '');
    return number == null || number <= 0 ? 'Không hợp lệ' : null;
  }

  Future<void> _submit(BuildContext context) async {
    if (_formKey.currentState?.validate() != true) return;
    if (_classIds.isEmpty) {
      AppSnackbar.showError(context, 'Vui lòng chọn ít nhất một lớp học phần.');
      return;
    }
    double ratio(TextEditingController controller) =>
        (double.tryParse(controller.text.trim()) ?? 0) / 100;
    await context.read<ExamCubit>().generate(
          GenerateExamRequest(
            subjectId: _subjectId!,
            title: _titleController.text,
            questionCount: int.parse(_countController.text.trim()),
            difficultyDistribution: DifficultyDistribution(
              easy: ratio(_easyController),
              medium: ratio(_mediumController),
              hard: ratio(_hardController),
            ),
            shuffleOptions: _shuffleOptions,
            includeAnswerKey: _includeAnswers,
            classIds: _classIds.toList(),
          ),
        );
  }
}

class _PercentField extends StatelessWidget {
  const _PercentField({required this.label, required this.controller});
  final String label;
  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, suffixText: '%'),
      validator: (value) {
        final number = double.tryParse(value?.trim() ?? '');
        return number == null || number < 0 || number > 100 ? '0–100' : null;
      },
    );
  }
}

class _BankSummaryCard extends StatelessWidget {
  const _BankSummaryCard({required this.value});
  final ExamBankSummary value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.successLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Ngân hàng có ${value.totalQuestions} câu đã duyệt',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Dễ ${value.statistic.easy} · Trung bình ${value.statistic.medium} · '
            'Khó ${value.statistic.hard}',
          ),
        ],
      ),
    );
  }
}
