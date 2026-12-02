import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/course_class_cubit.dart';
import '../cubit/course_class_state.dart';
import '../cubit/subject_catalog_cubit.dart';
import '../cubit/subject_catalog_state.dart';
import '../model/academic_models.dart';

class CreateCourseClassScreen extends StatefulWidget {
  const CreateCourseClassScreen({required this.isAdmin, super.key});

  final bool isAdmin;

  @override
  State<CreateCourseClassScreen> createState() =>
      _CreateCourseClassScreenState();
}

class _CreateCourseClassScreenState extends State<CreateCourseClassScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _classCodeController = TextEditingController();
  int? _subjectId;
  int? _lecturerId;

  @override
  void dispose() {
    _classCodeController.dispose();
    super.dispose();
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (_formKey.currentState?.validate() != true || _subjectId == null) {
      return;
    }
    context.read<CourseClassCubit>().createCourseClass(
          CreateCourseClassRequest(
            classCode: _classCodeController.text.trim(),
            subjectId: _subjectId!,
            lecturerId: widget.isAdmin ? _lecturerId : null,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CourseClassCubit, CourseClassState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      listener: (context, state) {
        if (state.action != CourseClassAction.create) {
          return;
        }
        if (state.actionStatus == AcademicActionStatus.failure) {
          AppSnackbar.showError(
            context,
            state.message ?? 'Không thể tạo lớp học phần.',
          );
          context.read<CourseClassCubit>().consumeAction();
        } else if (state.actionStatus == AcademicActionStatus.success) {
          AppToast.showSuccess(
            context,
            state.message ?? 'Đã tạo lớp học phần.',
          );
          context.read<CourseClassCubit>().consumeAction();
          context.pop(true);
        }
      },
      builder: (context, classState) {
        final isSubmitting = classState.action == CourseClassAction.create &&
            classState.actionStatus == AcademicActionStatus.loading;
        return Scaffold(
          appBar: AppBar(title: const Text('Tạo lớp học phần')),
          body: BlocBuilder<SubjectCatalogCubit, SubjectCatalogState>(
            builder: (context, subjectState) {
              return Form(
                key: _formKey,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: <Widget>[
                    TextFormField(
                      controller: _classCodeController,
                      enabled: !isSubmitting,
                      maxLength: 50,
                      validator: (value) => value?.trim().isEmpty == true
                          ? 'Vui lòng nhập mã lớp học phần.'
                          : null,
                      decoration: const InputDecoration(
                        labelText: 'Mã lớp học phần',
                        prefixIcon: Icon(Icons.class_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SubjectDropdown(
                      state: subjectState,
                      value: _subjectId,
                      enabled: !isSubmitting,
                      onChanged: (value) => setState(() => _subjectId = value),
                      onRetry: context.read<SubjectCatalogCubit>().loadSubjects,
                    ),
                    if (widget.isAdmin) ...<Widget>[
                      const SizedBox(height: 16),
                      _LecturerDropdown(
                        state: classState,
                        value: _lecturerId,
                        enabled: !isSubmitting,
                        onChanged: (value) =>
                            setState(() => _lecturerId = value),
                        onRetry: context.read<CourseClassCubit>().loadLecturers,
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      'Học kỳ được backend tự chọn theo học kỳ đang hoạt động.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: isSubmitting ? null : _submit,
                      child: isSubmitting
                          ? const SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.white,
                              ),
                            )
                          : const Text('Tạo lớp học phần'),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _SubjectDropdown extends StatelessWidget {
  const _SubjectDropdown({
    required this.state,
    required this.value,
    required this.enabled,
    required this.onChanged,
    required this.onRetry,
  });

  final SubjectCatalogState state;
  final int? value;
  final bool enabled;
  final ValueChanged<int?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.subjectStatus == AcademicLoadStatus.loading ||
        state.subjectStatus == AcademicLoadStatus.initial) {
      return const LinearProgressIndicator();
    }
    if (state.subjectStatus == AcademicLoadStatus.failure) {
      return OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: Text(state.message ?? 'Tải lại danh mục môn học'),
      );
    }
    return DropdownButtonFormField<int>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Môn học',
        prefixIcon: Icon(Icons.menu_book_outlined),
      ),
      validator: (selected) =>
          selected == null ? 'Vui lòng chọn môn học.' : null,
      items: state.subjects
          .map(
            (subject) => DropdownMenuItem<int>(
              value: subject.id,
              child: Text(
                '${subject.code} · ${subject.name}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: enabled ? onChanged : null,
    );
  }
}

class _LecturerDropdown extends StatelessWidget {
  const _LecturerDropdown({
    required this.state,
    required this.value,
    required this.enabled,
    required this.onChanged,
    required this.onRetry,
  });

  final CourseClassState state;
  final int? value;
  final bool enabled;
  final ValueChanged<int?> onChanged;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.lecturersStatus == AcademicLoadStatus.loading ||
        state.lecturersStatus == AcademicLoadStatus.initial) {
      return const LinearProgressIndicator();
    }
    if (state.lecturersStatus == AcademicLoadStatus.failure) {
      return OutlinedButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Tải lại danh sách giảng viên'),
      );
    }
    return DropdownButtonFormField<int>(
      value: value,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Giảng viên phụ trách (không bắt buộc)',
        prefixIcon: Icon(Icons.person_outline_rounded),
      ),
      items: state.lecturers
          .map(
            (lecturer) => DropdownMenuItem<int>(
              value: lecturer.id,
              child: Text(
                '${lecturer.fullName} · ${lecturer.email}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(),
      onChanged: enabled ? onChanged : null,
    );
  }
}
