import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../cubit/course_class_cubit.dart';
import '../cubit/course_class_state.dart';
import '../model/academic_models.dart';

class CourseClassesScreen extends StatelessWidget {
  const CourseClassesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lớp học phần của tôi')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final created = await context.push<bool>(
            AppRoutes.createCourseClass,
          );
          if (created == true && context.mounted) {
            await context.read<CourseClassCubit>().loadMyCourseClasses();
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tạo lớp'),
      ),
      body: BlocBuilder<CourseClassCubit, CourseClassState>(
        builder: (context, state) {
          switch (state.listStatus) {
            case AcademicLoadStatus.initial:
            case AcademicLoadStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case AcademicLoadStatus.empty:
              return _CourseClassMessage(
                icon: Icons.class_outlined,
                message: 'Bạn chưa phụ trách lớp học phần nào trong học kỳ.',
                buttonLabel: 'Tải lại',
                onPressed: context.read<CourseClassCubit>().loadMyCourseClasses,
              );
            case AcademicLoadStatus.failure:
              return _CourseClassMessage(
                icon: Icons.cloud_off_outlined,
                message:
                    state.message ?? 'Không thể tải danh sách lớp học phần.',
                buttonLabel: 'Thử lại',
                onPressed: context.read<CourseClassCubit>().loadMyCourseClasses,
              );
            case AcademicLoadStatus.success:
              return RefreshIndicator(
                onRefresh: context.read<CourseClassCubit>().loadMyCourseClasses,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  itemCount: state.courseClasses.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    return _CourseClassCard(
                      courseClass: state.courseClasses[index],
                    );
                  },
                ),
              );
          }
        },
      ),
    );
  }
}

class _CourseClassCard extends StatelessWidget {
  const _CourseClassCard({required this.courseClass});

  final CourseClass courseClass;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(
          AppRoutes.courseClassDetail(courseClass.id),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              const CircleAvatar(
                backgroundColor: AppColors.primaryLight,
                foregroundColor: AppColors.primary,
                child: Icon(Icons.school_outlined),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      '${courseClass.subjectCode} · ${courseClass.subjectName}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lớp ${courseClass.classCode} · ${courseClass.semesterName}',
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${courseClass.totalStudents} sinh viên',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _CourseClassMessage extends StatelessWidget {
  const _CourseClassMessage({
    required this.icon,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 56, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}
