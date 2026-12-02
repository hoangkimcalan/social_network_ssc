import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/question_interaction_cubit.dart';
import '../cubit/question_interaction_state.dart';
import '../model/question_interaction_models.dart';

class PracticeCatalogScreen extends StatefulWidget {
  const PracticeCatalogScreen({super.key});

  @override
  State<PracticeCatalogScreen> createState() => _PracticeCatalogScreenState();
}

class _PracticeCatalogScreenState extends State<PracticeCatalogScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Luyện tập câu hỏi')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: SearchBar(
              controller: _searchController,
              hintText: 'Tìm bộ câu hỏi, môn học...',
              leading: const Icon(Icons.search_rounded),
              trailing: <Widget>[
                if (_searchController.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                      context.read<QuestionInteractionCubit>().loadCatalog();
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
              ],
              onChanged: (_) => setState(() {}),
              onSubmitted: (value) =>
                  context.read<QuestionInteractionCubit>().loadCatalog(
                        query: value.trim(),
                      ),
            ),
          ),
          Expanded(
            child:
                BlocBuilder<QuestionInteractionCubit, QuestionInteractionState>(
              builder: (context, state) {
                if (state.status == QuestionInteractionStatus.loading &&
                    state.catalog.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.status == QuestionInteractionStatus.failure &&
                    state.catalog.isEmpty) {
                  return _CatalogMessage(
                    icon: Icons.cloud_off_rounded,
                    message:
                        state.message ?? 'Không thể tải danh mục luyện tập.',
                    actionLabel: 'Thử lại',
                    onAction: () => context
                        .read<QuestionInteractionCubit>()
                        .loadCatalog(query: state.query),
                  );
                }
                if (state.catalog.isEmpty) {
                  return _CatalogMessage(
                    icon: Icons.quiz_outlined,
                    message: 'Chưa có bộ câu hỏi phù hợp để luyện tập.',
                    actionLabel: 'Làm mới',
                    onAction: () =>
                        context.read<QuestionInteractionCubit>().loadCatalog(),
                  );
                }
                return NotificationListener<ScrollEndNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.extentAfter < 240) {
                      context
                          .read<QuestionInteractionCubit>()
                          .loadMoreCatalog();
                    }
                    return false;
                  },
                  child: RefreshIndicator(
                    onRefresh: () => context
                        .read<QuestionInteractionCubit>()
                        .loadCatalog(query: state.query),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      itemCount: state.catalog.length + (state.hasNext ? 1 : 0),
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        if (index == state.catalog.length) {
                          return const Padding(
                            padding: EdgeInsets.all(16),
                            child: Center(child: CircularProgressIndicator()),
                          );
                        }
                        return _PracticeSetCard(item: state.catalog[index]);
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticeSetCard extends StatelessWidget {
  const _PracticeSetCard({required this.item});

  final PracticeSet item;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(AppRoutes.practiceSession(item.sessionId)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                item.title.isEmpty ? 'Bộ câu hỏi luyện tập' : item.title,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              Text(
                '${item.subjectCode} · ${item.subjectName}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
              if (item.content.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(item.content,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: <Widget>[
                  _Meta(
                      icon: Icons.quiz_outlined,
                      text: '${item.questionCount} câu'),
                  _Meta(
                      icon: Icons.thumb_up_alt_outlined,
                      text: '${item.reactCount}'),
                  _Meta(
                      icon: Icons.chat_bubble_outline,
                      text: '${item.commentCount}'),
                  if (item.createdAt != null)
                    _Meta(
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

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 17, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(text, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}

class _CatalogMessage extends StatelessWidget {
  const _CatalogMessage({
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });
  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
