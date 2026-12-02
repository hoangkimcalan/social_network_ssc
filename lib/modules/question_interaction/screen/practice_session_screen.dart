import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../cubit/question_interaction_cubit.dart';
import '../cubit/question_interaction_state.dart';
import '../model/question_interaction_models.dart';

typedef _RatingDialogResult = ({int rating, String comment});

class PracticeSessionScreen extends StatelessWidget {
  const PracticeSessionScreen({required this.sessionId, super.key});

  final int sessionId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Làm câu hỏi')),
      body: BlocConsumer<QuestionInteractionCubit, QuestionInteractionState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus,
        listener: (context, state) async {
          if (state.actionStatus == QuestionInteractionActionStatus.failure &&
              state.message != null) {
            AppSnackbar.showError(context, state.message!);
            context.read<QuestionInteractionCubit>().consumeAction();
            return;
          }
          if (state.actionStatus != QuestionInteractionActionStatus.success) {
            return;
          }
          final cubit = context.read<QuestionInteractionCubit>();
          if (state.action == QuestionInteractionAction.statistics &&
              state.statistics != null) {
            await showDialog<void>(
              context: context,
              builder: (_) => _StatisticsDialog(value: state.statistics!),
            );
          } else if (state.action == QuestionInteractionAction.ratings &&
              state.ratings != null) {
            await showDialog<void>(
              context: context,
              builder: (_) => _RatingsDialog(page: state.ratings!),
            );
          } else if (state.message != null) {
            AppSnackbar.showSuccess(context, state.message!);
          }
          if (context.mounted) cubit.consumeAction();
        },
        builder: (context, state) {
          if (state.status == QuestionInteractionStatus.loading &&
              state.session == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == QuestionInteractionStatus.failure ||
              state.session == null) {
            return _SessionError(
              message: state.message ?? 'Không thể tải câu hỏi luyện tập.',
              onRetry: () => context
                  .read<QuestionInteractionCubit>()
                  .loadSession(sessionId),
            );
          }
          final session = state.session!;
          return RefreshIndicator(
            onRefresh: () =>
                context.read<QuestionInteractionCubit>().loadSession(sessionId),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 28),
              children: <Widget>[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          session.title,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${session.subjectCode} · ${session.subjectName}',
                          style:
                              const TextStyle(color: AppColors.textSecondary),
                        ),
                        if (session.content.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 8),
                          Text(session.content),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          '${session.questions.length} câu hỏi',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                ...session.questions.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _PracticeQuestionCard(
                          number: entry.key + 1,
                          question: entry.value,
                          selected: state.selectedOptions[entry.value.id] ??
                              const <String>{},
                          busy: state.actionStatus ==
                                  QuestionInteractionActionStatus.loading &&
                              state.activeQuestionId == entry.value.id,
                        ),
                      ),
                    ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _PracticeQuestionCard extends StatelessWidget {
  const _PracticeQuestionCard({
    required this.number,
    required this.question,
    required this.selected,
    required this.busy,
  });

  final int number;
  final PracticeQuestion question;
  final Set<String> selected;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final answered = question.interaction.answered;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Câu $number',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (answered)
                  const Chip(
                    avatar: Icon(Icons.task_alt_rounded, size: 17),
                    label: Text('Đã trả lời'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(question.content),
            if (question.imageUrls.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              ...question.imageUrls.map(
                (url) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      url,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      errorBuilder: (_, __, ___) => const SizedBox(
                        height: 80,
                        child: Center(child: Icon(Icons.broken_image_outlined)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            ...question.options.map(
              (option) => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                controlAffinity: ListTileControlAffinity.leading,
                value: selected.contains(option.key) ||
                    question.hiddenFields.selectedOptions.contains(option.key),
                onChanged: answered || busy
                    ? null
                    : (_) => context
                        .read<QuestionInteractionCubit>()
                        .toggleOption(question.id, option.key, multiple: true),
                title: Text('${option.key}. ${option.text}'),
              ),
            ),
            if (answered) _AnswerResult(question: question),
            if (!answered) ...<Widget>[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: busy
                      ? null
                      : () => context
                          .read<QuestionInteractionCubit>()
                          .answer(question),
                  icon: busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                  label: const Text('Nộp câu trả lời'),
                ),
              ),
            ],
            const SizedBox(height: 14),
            _QuestionActionPanel(
              question: question,
              busy: busy,
              onStatistics: () => context
                  .read<QuestionInteractionCubit>()
                  .loadStatistics(question.id),
              onRatings: () => context
                  .read<QuestionInteractionCubit>()
                  .loadRatings(question.id),
              onRate: () => _showRateDialog(context),
              onReport: () => _showReportDialog(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRateDialog(BuildContext context) async {
    final result = await showDialog<_RatingDialogResult>(
      context: context,
      builder: (_) => _RateQuestionDialog(
        initialRating: question.interaction.myRating?.round() ?? 4,
        initialComment: question.interaction.ratingComment ?? '',
      ),
    );
    if (result != null && context.mounted) {
      await context
          .read<QuestionInteractionCubit>()
          .rate(question.id, result.rating, result.comment);
    }
  }

  Future<void> _showReportDialog(BuildContext context) async {
    final description = await showDialog<String>(
      context: context,
      builder: (_) => const _ReportQuestionDialog(),
    );
    if (description?.isNotEmpty == true && context.mounted) {
      await context
          .read<QuestionInteractionCubit>()
          .report(question.id, description!);
    }
  }
}

class _QuestionActionPanel extends StatelessWidget {
  const _QuestionActionPanel({
    required this.question,
    required this.busy,
    required this.onStatistics,
    required this.onRatings,
    required this.onRate,
    required this.onReport,
  });

  final PracticeQuestion question;
  final bool busy;
  final VoidCallback onStatistics;
  final VoidCallback onRatings;
  final VoidCallback onRate;
  final VoidCallback onReport;

  @override
  Widget build(BuildContext context) {
    final rated = question.interaction.rated;
    final reported = question.interaction.reported;
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Tương tác câu hỏi',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          if (rated) ...<Widget>[
            const SizedBox(height: 9),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.stars_rounded,
                    color: AppColors.success,
                    size: 20,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'Bạn đã đánh giá '
                      '${((question.interaction.myRating ?? 0) + 1).toStringAsFixed(0)}/5 sao',
                      style: const TextStyle(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 9),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  _QuestionActionButton(
                    width: itemWidth,
                    icon: Icons.query_stats_rounded,
                    label: 'Thống kê',
                    onTap: busy ? null : onStatistics,
                  ),
                  _QuestionActionButton(
                    width: itemWidth,
                    icon: Icons.forum_outlined,
                    label: 'Nhận xét (${question.ratingCount})',
                    onTap: busy ? null : onRatings,
                  ),
                  if (!rated)
                    _QuestionActionButton(
                      width: itemWidth,
                      icon: Icons.star_outline_rounded,
                      label: 'Chấm sao',
                      onTap: busy ? null : onRate,
                    ),
                  _QuestionActionButton(
                    width: itemWidth,
                    icon: reported
                        ? Icons.outlined_flag_rounded
                        : Icons.flag_outlined,
                    label: reported ? 'Cập nhật báo lỗi' : 'Báo lỗi',
                    onTap: busy ? null : onReport,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _QuestionActionButton extends StatelessWidget {
  const _QuestionActionButton({
    required this.width,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final double width;
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 50,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          borderRadius: BorderRadius.circular(11),
          onTap: onTap,
          child: Opacity(
            opacity: onTap == null ? 0.55 : 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9),
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.divider),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 17, color: AppColors.primary),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RateQuestionDialog extends StatefulWidget {
  const _RateQuestionDialog({
    required this.initialRating,
    required this.initialComment,
  });

  final int initialRating;
  final String initialComment;

  @override
  State<_RateQuestionDialog> createState() => _RateQuestionDialogState();
}

class _RateQuestionDialogState extends State<_RateQuestionDialog> {
  late final TextEditingController _controller;
  late int _rating;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialComment);
    _rating = widget.initialRating.clamp(0, 4);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scoreLabel = switch (_rating) {
      0 => 'Cần cải thiện',
      1 => 'Tạm ổn',
      2 => 'Tốt',
      3 => 'Rất tốt',
      _ => 'Xuất sắc',
    };
    return AlertDialog(
      title: const _DialogTitle(
        icon: Icons.star_rounded,
        title: 'Chấm sao câu hỏi',
        color: AppColors.warning,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              '${_rating + 1}/5 · $scoreLabel',
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              children: List<Widget>.generate(
                5,
                (index) => IconButton(
                  tooltip: '${index + 1} sao',
                  onPressed: () => setState(() => _rating = index),
                  icon: Icon(
                    index <= _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: AppColors.warning,
                    size: 32,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _controller,
              maxLength: 500,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Nhận xét (không bắt buộc)',
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        AppDialogActionRow(
          cancelLabel: 'Hủy',
          actionLabel: 'Gửi đánh giá',
          onCancel: () => Navigator.of(context).pop(),
          onAction: () => Navigator.of(context).pop<_RatingDialogResult>(
            (rating: _rating, comment: _controller.text),
          ),
        ),
      ],
    );
  }
}

class _ReportQuestionDialog extends StatefulWidget {
  const _ReportQuestionDialog();

  @override
  State<_ReportQuestionDialog> createState() => _ReportQuestionDialogState();
}

class _ReportQuestionDialogState extends State<_ReportQuestionDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const _DialogTitle(
        icon: Icons.flag_rounded,
        title: 'Báo lỗi câu hỏi',
        color: AppColors.error,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Mô tả rõ nội dung sai để giảng viên dễ kiểm tra và xử lý.',
                      style: TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              maxLength: 500,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Mô tả lỗi',
                hintText: 'Ví dụ: đáp án đúng chưa chính xác...',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        AppDialogActionRow(
          cancelLabel: 'Hủy',
          actionLabel: 'Gửi báo lỗi',
          onCancel: () => Navigator.of(context).pop(),
          onAction: () => Navigator.of(context).pop(_controller.text.trim()),
        ),
      ],
    );
  }
}

class _AnswerResult extends StatelessWidget {
  const _AnswerResult({required this.question});
  final PracticeQuestion question;

  @override
  Widget build(BuildContext context) {
    final correct = question.hiddenFields.wasCorrect == true;
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: correct ? AppColors.successLight : AppColors.primaryLight,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(
                correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                color: correct ? AppColors.success : AppColors.error,
              ),
              const SizedBox(width: 7),
              Text(
                correct ? 'Trả lời đúng' : 'Trả lời chưa đúng',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          if (question.hiddenFields.correctAnswer?.isNotEmpty ==
              true) ...<Widget>[
            const SizedBox(height: 6),
            Text('Đáp án đúng: ${question.hiddenFields.correctAnswer}'),
          ],
          if (question.hiddenFields.explanation?.isNotEmpty ==
              true) ...<Widget>[
            const SizedBox(height: 6),
            Text('Giải thích: ${question.hiddenFields.explanation}'),
          ],
        ],
      ),
    );
  }
}

class _StatisticsDialog extends StatelessWidget {
  const _StatisticsDialog({required this.value});
  final QuestionStatistics value;

  @override
  Widget build(BuildContext context) {
    final total = value.totalAnswers;
    return AlertDialog(
      title: const _DialogTitle(
        icon: Icons.insights_rounded,
        title: 'Thống kê câu hỏi',
        color: AppColors.primary,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: _MetricTile(
                    value: '${value.totalAnswers}',
                    label: 'Lượt trả lời',
                    icon: Icons.people_alt_outlined,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    value: '${(value.correctRate * 100).toStringAsFixed(0)}%',
                    label: 'Trả lời đúng',
                    icon: Icons.task_alt_rounded,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _MetricTile(
                    value: value.averageRating.toStringAsFixed(1),
                    label: '${value.totalRatings} đánh giá',
                    icon: Icons.star_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Phân bố đáp án',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            if (value.optionDistribution.isEmpty)
              const Text(
                'Chưa có dữ liệu lựa chọn.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ...value.optionDistribution.entries.map(
              (entry) => _DistributionBar(
                option: entry.key,
                count: entry.value,
                total: total,
              ),
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}

class _RatingsDialog extends StatelessWidget {
  const _RatingsDialog({required this.page});
  final QuestionRatingPage page;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const _DialogTitle(
        icon: Icons.reviews_rounded,
        title: 'Nhận xét câu hỏi',
        color: AppColors.primary,
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: page.items.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Icon(
                      Icons.rate_review_outlined,
                      size: 44,
                      color: AppColors.textSecondary,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Chưa có nhận xét nào',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Hãy là người đầu tiên đánh giá câu hỏi này.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              )
            : ListView.separated(
                shrinkWrap: true,
                itemCount: page.items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final rating = page.items[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.primaryLight,
                          child: Icon(
                            Icons.person_outline_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: Text(
                                      rating.reviewerName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.star_rounded,
                                    color: AppColors.warning,
                                    size: 18,
                                  ),
                                  Text(
                                    '${rating.rating.toStringAsFixed(1)}/4',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              Text(
                                rating.comment.isEmpty
                                    ? 'Không có nhận xét.'
                                    : rating.comment,
                                style: TextStyle(
                                  color: rating.comment.isEmpty
                                      ? AppColors.textSecondary
                                      : AppColors.textPrimary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Đóng'),
        ),
      ],
    );
  }
}

class _DialogTitle extends StatelessWidget {
  const _DialogTitle({
    required this.icon,
    required this.title,
    required this.color,
  });

  final IconData icon;
  final String title;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 9.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _DistributionBar extends StatelessWidget {
  const _DistributionBar({
    required this.option,
    required this.count,
    required this.total,
  });

  final String option;
  final int count;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total <= 0 ? 0.0 : (count / total).clamp(0.0, 1.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: Text(
              option,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 8,
                color: AppColors.primary,
                backgroundColor: AppColors.primaryLight,
              ),
            ),
          ),
          const SizedBox(width: 9),
          SizedBox(
            width: 52,
            child: Text(
              '$count lượt',
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _SessionError extends StatelessWidget {
  const _SessionError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.cloud_off_rounded, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
