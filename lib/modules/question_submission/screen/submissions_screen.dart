import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/submission_cubit.dart';
import '../cubit/submission_state.dart';
import '../model/submission_models.dart';
import '../utilities/submission_status_badge.dart';

class SubmissionsScreen extends StatefulWidget {
  const SubmissionsScreen({super.key});

  @override
  State<SubmissionsScreen> createState() => _SubmissionsScreenState();
}

class _SubmissionsScreenState extends State<SubmissionsScreen> {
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
      context.read<SubmissionCubit>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = context.select<AuthCubit, String?>(
      (cubit) => cubit.state.session?.role.toUpperCase(),
    );
    final canPropose = role == 'STUDENT';
    final cannotPropose = role == 'LECTURER' || role == 'ADMIN';

    return Scaffold(
      appBar: AppBar(title: const Text('Đề xuất câu hỏi')),
      floatingActionButton: canPropose
          ? FloatingActionButton.extended(
              onPressed: () async {
                await context.push<void>(AppRoutes.proposeSubmission);
                if (context.mounted) {
                  await context.read<SubmissionCubit>().loadSubmissions();
                }
              },
              icon: const Icon(Icons.add_rounded),
              label: const Text('Tạo đề xuất'),
            )
          : null,
      body: BlocConsumer<SubmissionCubit, SubmissionState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus &&
            current.actionStatus == SubmissionActionStatus.failure,
        listener: (context, state) {
          if (state.action == SubmissionAction.loadMore &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<SubmissionCubit>().consumeAction();
          }
        },
        builder: (context, state) {
          if (state.status == SubmissionStatus.initial ||
              state.status == SubmissionStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == SubmissionStatus.failure) {
            return _ErrorState(
              message: state.message ?? 'Không thể tải danh sách đề xuất.',
              onRetry: context.read<SubmissionCubit>().loadSubmissions,
            );
          }

          final content = state.status == SubmissionStatus.empty
              ? <Widget>[
                  if (cannotPropose) const _LecturerNotice(),
                  const Expanded(
                    child: Center(
                      child: Text('Bạn chưa có phiên đề xuất nào.'),
                    ),
                  ),
                ]
              : <Widget>[
                  if (cannotPropose) const _LecturerNotice(),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh:
                          context.read<SubmissionCubit>().loadSubmissions,
                      child: ListView.separated(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                        itemCount: state.items.length +
                            (state.action == SubmissionAction.loadMore &&
                                    state.actionStatus ==
                                        SubmissionActionStatus.loading
                                ? 1
                                : 0),
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          if (index == state.items.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(12),
                                child: CircularProgressIndicator(),
                              ),
                            );
                          }
                          return _SubmissionCard(item: state.items[index]);
                        },
                      ),
                    ),
                  ),
                ];
          return Column(children: content);
        },
      ),
    );
  }
}

class _LecturerNotice extends StatelessWidget {
  const _LecturerNotice();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.primaryLight,
      child: const Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Icon(Icons.info_outline, color: AppColors.primary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tạo đề xuất mới chỉ dành cho tài khoản sinh viên.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({required this.item});

  final SubmissionSummary item;

  @override
  Widget build(BuildContext context) {
    final subject = <String>[item.subjectCode, item.subjectName]
        .where((value) => value.isNotEmpty)
        .join(' · ');
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () async {
          final changed = await context.push<bool>(
            AppRoutes.submissionDetail(item.sessionId),
          );
          if (changed == true && context.mounted) {
            await context.read<SubmissionCubit>().loadSubmissions();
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
                      item.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SubmissionStatusBadge(status: item.status),
                ],
              ),
              if (subject.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  subject,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  const Icon(Icons.quiz_outlined, size: 18),
                  const SizedBox(width: 4),
                  Text('${item.questionCount} câu'),
                  const SizedBox(width: 16),
                  const Icon(Icons.chat_bubble_outline, size: 18),
                  const SizedBox(width: 4),
                  Text('${item.commentCount}'),
                  const SizedBox(width: 16),
                  const Icon(Icons.thumb_up_outlined, size: 18),
                  const SizedBox(width: 4),
                  Text('${item.reactCount}'),
                  const Spacer(),
                  Text(
                    DateTimeFormatter.short(item.createdAt),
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

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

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
