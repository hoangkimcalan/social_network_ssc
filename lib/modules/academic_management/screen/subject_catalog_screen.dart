import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../cubit/course_class_state.dart';
import '../cubit/subject_catalog_cubit.dart';
import '../cubit/subject_catalog_state.dart';

class SubjectCatalogScreen extends StatelessWidget {
  const SubjectCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Danh mục môn học')),
      body: BlocBuilder<SubjectCatalogCubit, SubjectCatalogState>(
        builder: (context, state) {
          switch (state.subjectStatus) {
            case AcademicLoadStatus.initial:
            case AcademicLoadStatus.loading:
              return const Center(child: CircularProgressIndicator());
            case AcademicLoadStatus.empty:
              return const Center(child: Text('Danh mục môn học đang trống.'));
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
                        state.message ?? 'Không thể tải danh mục môn học.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed:
                            context.read<SubjectCatalogCubit>().loadSubjects,
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                ),
              );
            case AcademicLoadStatus.success:
              return RefreshIndicator(
                onRefresh: context.read<SubjectCatalogCubit>().loadSubjects,
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: state.subjects.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final subject = state.subjects[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppColors.primaryLight,
                          foregroundColor: AppColors.primary,
                          child: Icon(Icons.menu_book_outlined),
                        ),
                        title: Text(
                          subject.code,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(subject.name),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => context.push(
                          AppRoutes.subjectTopics(subject.id),
                          extra: subject,
                        ),
                      ),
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
