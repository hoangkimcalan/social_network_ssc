import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/exam_cubit.dart';
import '../cubit/exam_state.dart';
import '../model/exam_models.dart';

class ExamListScreen extends StatelessWidget {
  const ExamListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Đề thi của tôi'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Xuất ngân hàng câu hỏi',
            onPressed: () => context.push(AppRoutes.exportQuestionBank),
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            tooltip: 'Tạo đề thi',
            onPressed: () => context.push(AppRoutes.generateExam),
            icon: const Icon(Icons.add_circle_outline_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.generateExam),
        icon: const Icon(Icons.auto_awesome_rounded),
        label: const Text('Tạo đề'),
      ),
      body: BlocBuilder<ExamCubit, ExamState>(
        builder: (context, state) {
          if (state.status == ExamStatus.loading && state.items.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == ExamStatus.failure && state.items.isEmpty) {
            return _ExamMessage(
              icon: Icons.cloud_off_rounded,
              message: state.message ?? 'Không thể tải danh sách đề thi.',
              onRetry: () => context.read<ExamCubit>().loadExams(),
            );
          }
          if (state.items.isEmpty) {
            return _ExamMessage(
              icon: Icons.description_outlined,
              message: 'Bạn chưa tạo đề thi nào.',
              onRetry: () => context.push(AppRoutes.generateExam),
              actionLabel: 'Tạo đề đầu tiên',
            );
          }
          return NotificationListener<ScrollEndNotification>(
            onNotification: (notification) {
              if (notification.metrics.extentAfter < 240) {
                context.read<ExamCubit>().loadMore();
              }
              return false;
            },
            child: RefreshIndicator(
              onRefresh: () => context.read<ExamCubit>().loadExams(),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 90),
                itemCount: state.items.length + (state.hasNext ? 1 : 0),
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index == state.items.length) {
                    return const Padding(
                      padding: EdgeInsets.all(16),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  return _ExamCard(item: state.items[index]);
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ExamCard extends StatelessWidget {
  const _ExamCard({required this.item});
  final ExamSummary item;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.examDetail(item.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(Icons.description_rounded,
                      color: AppColors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                item.subjectName,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 6,
                children: <Widget>[
                  _ExamMeta(
                      icon: Icons.quiz_outlined,
                      text: '${item.questionCount} câu'),
                  _ExamMeta(
                      icon: Icons.signal_cellular_alt_rounded,
                      text: 'Dễ ${item.statistic.easy}'),
                  _ExamMeta(
                      icon: Icons.bar_chart_rounded,
                      text: 'TB ${item.statistic.medium}'),
                  _ExamMeta(
                      icon: Icons.local_fire_department_outlined,
                      text: 'Khó ${item.statistic.hard}'),
                  if (item.createdAt != null)
                    _ExamMeta(
                      icon: Icons.schedule_rounded,
                      text: DateTimeFormatter.short(item.createdAt!),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExamMeta extends StatelessWidget {
  const _ExamMeta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}

class _ExamMessage extends StatelessWidget {
  const _ExamMessage({
    required this.icon,
    required this.message,
    required this.onRetry,
    this.actionLabel = 'Thử lại',
  });
  final IconData icon;
  final String message;
  final VoidCallback onRetry;
  final String actionLabel;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 52, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
