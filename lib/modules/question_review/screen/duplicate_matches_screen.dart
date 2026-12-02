import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../cubit/question_review_cubit.dart';
import '../cubit/question_review_state.dart';
import '../model/question_review_models.dart';

class DuplicateMatchesScreen extends StatelessWidget {
  const DuplicateMatchesScreen({
    required this.sessionId,
    required this.questionId,
    super.key,
  });

  final int sessionId;
  final int questionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kết quả dò trùng')),
      body: BlocBuilder<QuestionReviewCubit, QuestionReviewState>(
        builder: (context, state) {
          if (state.status == QuestionReviewStatus.initial ||
              state.status == QuestionReviewStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == QuestionReviewStatus.failure) {
            return _LoadError(
              message: state.message ?? 'Không thể tải kết quả dò trùng.',
              onRetry: () =>
                  context.read<QuestionReviewCubit>().loadDuplicateMatches(
                        sessionId: sessionId,
                        questionId: questionId,
                      ),
            );
          }
          if (state.status == QuestionReviewStatus.empty) {
            return RefreshIndicator(
              onRefresh: () =>
                  context.read<QuestionReviewCubit>().loadDuplicateMatches(
                        sessionId: sessionId,
                        questionId: questionId,
                      ),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: const <Widget>[
                  SizedBox(height: 180),
                  Icon(
                    Icons.find_in_page_outlined,
                    size: 56,
                    color: AppColors.textSecondary,
                  ),
                  SizedBox(height: 12),
                  Center(child: Text('Không tìm thấy câu hỏi trùng khớp.')),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () =>
                context.read<QuestionReviewCubit>().loadDuplicateMatches(
                      sessionId: sessionId,
                      questionId: questionId,
                    ),
            child: ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              itemCount: state.duplicateMatches.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _DuplicateMatchCard(
                index: index + 1,
                match: state.duplicateMatches[index],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DuplicateMatchCard extends StatelessWidget {
  const _DuplicateMatchCard({required this.index, required this.match});

  final int index;
  final DuplicateMatch match;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Kết quả $index · ID ${match.questionId}',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            Text(match.content),
            if (match.imageUrls.isNotEmpty) ...<Widget>[
              const SizedBox(height: 12),
              ...match.imageUrls.map(
                (url) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      width: double.infinity,
                      height: 180,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 100,
                        color: AppColors.background,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.broken_image_outlined,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            ...match.options.map(
              (option) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      option.isCorrect
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 20,
                      color: option.isCorrect
                          ? AppColors.success
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text('${option.key}. ${option.text}')),
                  ],
                ),
              ),
            ),
            if (match.explanation?.isNotEmpty == true) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                'Giải thích: ${match.explanation}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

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
