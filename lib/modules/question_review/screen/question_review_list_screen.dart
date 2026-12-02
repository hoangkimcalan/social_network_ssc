import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/question_review_cubit.dart';
import '../cubit/question_review_state.dart';
import '../model/question_review_models.dart';

class QuestionReviewListScreen extends StatefulWidget {
  const QuestionReviewListScreen({super.key});

  @override
  State<QuestionReviewListScreen> createState() =>
      _QuestionReviewListScreenState();
}

class _QuestionReviewListScreenState extends State<QuestionReviewListScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_loadMoreIfNeeded);
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreIfNeeded)
      ..dispose();
    super.dispose();
  }

  void _loadMoreIfNeeded() {
    if (_scrollController.position.extentAfter < 240) {
      context.read<QuestionReviewCubit>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Duyệt câu hỏi')),
      body: BlocConsumer<QuestionReviewCubit, QuestionReviewState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus &&
            current.actionStatus == QuestionReviewActionStatus.failure,
        listener: (context, state) {
          if (state.action == QuestionReviewAction.loadMore &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<QuestionReviewCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.status == QuestionReviewStatus.initial ||
              state.status == QuestionReviewStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == QuestionReviewStatus.failure) {
            return _ReviewErrorState(
              message: state.message ?? 'Không thể tải phiên cần duyệt.',
              onRetry: context.read<QuestionReviewCubit>().loadSessions,
            );
          }
          if (state.status == QuestionReviewStatus.empty) {
            return RefreshIndicator(
              onRefresh: context.read<QuestionReviewCubit>().loadSessions,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const <Widget>[
                  SizedBox(height: 180),
                  Icon(
                    Icons.fact_check_outlined,
                    size: 56,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(height: 12),
                  Center(child: Text('Không có phiên nào đang chờ duyệt.')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: context.read<QuestionReviewCubit>().loadSessions,
            child: ListView.separated(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: state.sessions.length +
                  (state.action == QuestionReviewAction.loadMore &&
                          state.actionStatus ==
                              QuestionReviewActionStatus.loading
                      ? 1
                      : 0),
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == state.sessions.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(12),
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                return _ReviewSessionCard(session: state.sessions[index]);
              },
            ),
          );
        },
      ),
    );
  }
}

class _ReviewSessionCard extends StatelessWidget {
  const _ReviewSessionCard({required this.session});

  final ReviewableSession session;

  @override
  Widget build(BuildContext context) {
    final metadata = <String>[
      session.subjectCode,
      session.classCode,
      session.semesterName,
    ].where((value) => value.isNotEmpty).join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final completed = await context.push<bool>(
            AppRoutes.questionReviewDetail(session.sessionId),
          );
          if (!context.mounted) {
            return;
          }
          await context.read<QuestionReviewCubit>().loadSessions();
          if (completed == true && context.mounted) {
            AppSnackbar.showSuccess(
              context,
              'Đã hoàn tất duyệt và chốt kết quả.',
            );
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Text(
                      session.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _StatusChip(status: session.status),
                ],
              ),
              if (session.topic.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(session.topic),
              ],
              if (metadata.isNotEmpty) ...<Widget>[
                const SizedBox(height: 6),
                Text(
                  metadata,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  const Icon(Icons.person_outline_rounded, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(session.author.displayName)),
                  Text(
                    DateTimeFormatter.short(session.createdAt),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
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

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final isReviewing = status.toUpperCase() == 'REVIEWING';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: isReviewing ? AppColors.warningLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        isReviewing ? 'Đang duyệt' : 'Chờ duyệt',
        style: TextStyle(
          color: isReviewing ? AppColors.warning : AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ReviewErrorState extends StatelessWidget {
  const _ReviewErrorState({required this.message, required this.onRetry});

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
            const Icon(Icons.cloud_off, size: 48, color: AppColors.error),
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
