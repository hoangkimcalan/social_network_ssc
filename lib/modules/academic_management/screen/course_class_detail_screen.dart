import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/app_toast.dart';
import '../cubit/course_class_cubit.dart';
import '../cubit/course_class_state.dart';
import '../model/academic_models.dart';

class CourseClassDetailScreen extends StatefulWidget {
  const CourseClassDetailScreen({required this.courseClassId, super.key});

  final int courseClassId;

  @override
  State<CourseClassDetailScreen> createState() =>
      _CourseClassDetailScreenState();
}

class _CourseClassDetailScreenState extends State<CourseClassDetailScreen> {
  final TextEditingController _studentCodesController = TextEditingController();

  @override
  void dispose() {
    _studentCodesController.dispose();
    super.dispose();
  }

  void _assignStudents() {
    FocusScope.of(context).unfocus();
    context.read<CourseClassCubit>().assignStudents(
          widget.courseClassId,
          _studentCodesController.text,
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CourseClassCubit, CourseClassState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus,
      listener: (context, state) {
        if (state.action != CourseClassAction.assignStudents) {
          return;
        }
        if (state.actionStatus == AcademicActionStatus.failure) {
          AppSnackbar.showError(
            context,
            state.message ?? 'Không thể thêm sinh viên.',
          );
          context.read<CourseClassCubit>().consumeAction();
        } else if (state.actionStatus == AcademicActionStatus.success) {
          _studentCodesController.clear();
          AppToast.showSuccess(
            context,
            state.message ?? 'Đã cập nhật danh sách sinh viên.',
          );
          context.read<CourseClassCubit>().consumeAction();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Chi tiết lớp học phần')),
          body: _buildBody(context, state),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, CourseClassState state) {
    switch (state.detailStatus) {
      case AcademicLoadStatus.initial:
      case AcademicLoadStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case AcademicLoadStatus.empty:
      case AcademicLoadStatus.failure:
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const Icon(
                  Icons.cloud_off_outlined,
                  size: 56,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: 12),
                Text(
                  state.message ?? 'Không thể tải lớp học phần.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  onPressed: () => context
                      .read<CourseClassCubit>()
                      .loadDetail(widget.courseClassId),
                  child: const Text('Thử lại'),
                ),
              ],
            ),
          ),
        );
      case AcademicLoadStatus.success:
        final detail = state.detail;
        if (detail == null) {
          return const SizedBox.shrink();
        }
        return RefreshIndicator(
          onRefresh: () =>
              context.read<CourseClassCubit>().loadDetail(widget.courseClassId),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              _ClassHeader(detail: detail),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  AppRoutes.manageSubjectTopics(detail.subjectId),
                  extra: SubjectCatalogItem(
                    id: detail.subjectId,
                    code: detail.subjectCode,
                    name: detail.subjectName,
                  ),
                ),
                icon: const Icon(Icons.topic_outlined),
                label: const Text('Quản lý chủ đề môn học'),
              ),
              const SizedBox(height: 16),
              _AssignStudentsCard(
                controller: _studentCodesController,
                isLoading: state.action == CourseClassAction.assignStudents &&
                    state.actionStatus == AcademicActionStatus.loading,
                onSubmit: _assignStudents,
              ),
              const SizedBox(height: 20),
              Text(
                'Sinh viên (${state.students.length})',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 10),
              if (state.students.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Lớp học phần chưa có sinh viên.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...state.students.map(_StudentCard.new),
            ],
          ),
        );
    }
  }
}

class _ClassHeader extends StatelessWidget {
  const _ClassHeader({required this.detail});

  final CourseClass detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              '${detail.subjectCode} · ${detail.subjectName}',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 8),
            Text('Mã lớp: ${detail.classCode}'),
            Text('Học kỳ: ${detail.semesterName}'),
            Text('Giảng viên: ${detail.lecturerName}'),
            Text('Tổng sinh viên: ${detail.totalStudents}'),
          ],
        ),
      ),
    );
  }
}

class _AssignStudentsCard extends StatelessWidget {
  const _AssignStudentsCard({
    required this.controller,
    required this.isLoading,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final bool isLoading;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              'Thêm sinh viên',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: controller,
              enabled: !isLoading,
              minLines: 2,
              maxLines: 4,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Mã số sinh viên',
                hintText: '20200069, 20200070',
                helperText: 'Có thể nhập nhiều MSSV, ngăn cách bằng dấu phẩy.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: isLoading ? null : onSubmit,
              icon: isLoading
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.white,
                      ),
                    )
                  : const Icon(Icons.person_add_alt_1_rounded),
              label: Text(isLoading ? 'Đang thêm...' : 'Thêm vào lớp'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentCard extends StatelessWidget {
  const _StudentCard(this.student);

  final ClassStudent student;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(child: Icon(Icons.person_outline_rounded)),
        title: Text(
          student.fullName.isEmpty ? student.studentCode : student.fullName,
        ),
        subtitle: Text('${student.studentCode} · ${student.email}'),
      ),
    );
  }
}
