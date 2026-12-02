import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../../core/utilities/app_toast.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../cubit/gamification_cubit.dart';
import '../cubit/gamification_state.dart';
import '../model/gamification_models.dart';
import '../utilities/gamification_dialogs.dart';

class GamificationScreen extends StatelessWidget {
  const GamificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final role =
        (context.read<AuthCubit>().state.session?.role ?? '').toUpperCase();
    return BlocConsumer<GamificationCubit, GamificationState>(
      listenWhen: (previous, current) =>
          previous.actionStatus != current.actionStatus ||
          previous.message != current.message,
      listener: (context, state) {
        final message = state.message;
        if (message == null) return;
        if (state.actionStatus == GamificationActionStatus.success) {
          AppToast.showSuccess(context, message);
        } else if (state.actionStatus == GamificationActionStatus.failure) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(message)),
          );
        }
        context.read<GamificationCubit>().consumeAction();
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(title: const Text('Gamification & Minigames')),
          body: _body(context, state, role),
        );
      },
    );
  }

  Widget _body(BuildContext context, GamificationState state, String role) {
    if (state.status == GamificationStatus.loading &&
        state.checkInStatus == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == GamificationStatus.failure &&
        state.checkInStatus == null) {
      return _FailureView(
        message: state.message ?? 'Không thể tải dữ liệu trò chơi.',
        onRetry: context.read<GamificationCubit>().loadDashboard,
      );
    }
    final busy = state.actionStatus == GamificationActionStatus.loading;
    return RefreshIndicator(
      onRefresh: context.read<GamificationCubit>().loadDashboard,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          if (role == 'STUDENT') ...<Widget>[
            _CheckInCard(
              status: state.checkInStatus,
              busy: busy && state.action == GamificationAction.checkIn,
              onCheckIn: context.read<GamificationCubit>().checkIn,
            ),
            const _SectionTitle(
              title: 'Trò chơi dự đoán',
              subtitle: 'Mỗi dự đoán chỉ gửi theo luật của từng trò chơi',
            ),
            _GameCard(
              icon: Icons.groups_2_outlined,
              title: 'Game 1 · Đoán số người tham gia',
              description: 'Dự đoán số sinh viên nộp câu hỏi vào ngày mai.',
              enabled: state.classes.any((item) => !item.alreadyPredicted),
              disabledText: 'Đã dự đoán tất cả lớp đang mở',
              onTap: () => _openGame1(context, state),
            ),
            _GameCard(
              icon: Icons.fact_check_outlined,
              title: 'Game 2 · Đoán số câu được duyệt',
              description: 'Đoán riêng số câu do AI và do bạn tự làm.',
              enabled: state.submissions.isNotEmpty,
              disabledText: 'Chưa có phiên đề xuất',
              onTap: () => _openGame2(context, state),
            ),
            _GameCard(
              icon: Icons.account_balance_outlined,
              title: 'Game 4 · Đoán quy mô ngân hàng',
              description:
                  'Ba dự đoán chính xác và sớm nhất sẽ được cộng điểm.',
              enabled: state.subjects.isNotEmpty,
              disabledText: 'Chưa có danh mục môn học',
              onTap: () => _openGame4(context, state),
            ),
            _GameCard(
              icon: Icons.smart_toy_outlined,
              title: 'Game 6 · Tìm câu hỏi do AI tạo',
              description: state.game6 == null
                  ? 'Hiện chưa có phiên Game 6 đang mở.'
                  : 'Tuần ${state.game6!.weekNumber}/${state.game6!.year} · '
                      '${state.game6!.questions.length} câu hỏi',
              enabled: state.game6 != null,
              disabledText: 'Chưa mở phiên',
              onTap: () => _openGame6(context, state),
            ),
          ],
          if (role == 'LECTURER' || role == 'ADMIN') ...<Widget>[
            const _SectionTitle(
              title: 'Thẩm định Game 5',
              subtitle: 'Xác nhận hoặc từ chối báo lỗi câu hỏi',
            ),
            _GameCard(
              icon: Icons.gavel_outlined,
              title: 'Thẩm định báo câu lỗi',
              description: 'Xử lý báo lỗi sau khi kiểm tra nội dung câu hỏi.',
              onTap: () => _openErrorReview(context),
            ),
          ],
          if (role == 'ADMIN') ...<Widget>[
            const _SectionTitle(
              title: 'Công cụ quản trị',
              subtitle: 'Các tác vụ tổng kết có ảnh hưởng toàn hệ thống',
            ),
            Row(
              children: <Widget>[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed:
                        busy ? null : () => _rebuildLeaderboard(context, state),
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Tạo lại BXH'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy ? null : () => _finalizeSemester(context),
                    icon: const Icon(Icons.lock_clock_outlined),
                    label: const Text('Chốt học kỳ'),
                  ),
                ),
              ],
            ),
          ],
          const _SectionTitle(
            title: 'Bảng xếp hạng vinh danh',
            subtitle: 'Thành tích học thuật trong học kỳ',
          ),
          if (state.myRank != null) _MyRankCard(value: state.myRank!),
          if (state.leaderboard.isEmpty)
            const _EmptyCard(text: 'Bảng xếp hạng chưa có dữ liệu.')
          else
            ...state.leaderboard.map(_LeaderboardTile.new),
          if (state.leaderboardHasNext)
            TextButton(
              onPressed: busy
                  ? null
                  : context.read<GamificationCubit>().loadMoreLeaderboard,
              child: const Text('Xem thêm thứ hạng'),
            ),
          if (role == 'STUDENT') ...<Widget>[
            const _SectionTitle(
              title: 'Lịch sử dự đoán',
              subtitle: 'Kết quả các lượt dự đoán của bạn',
            ),
            if (state.predictions.isEmpty)
              const _EmptyCard(text: 'Bạn chưa tham gia dự đoán nào.')
            else
              ...state.predictions.map(_PredictionTile.new),
            if (state.predictionsHasNext)
              TextButton(
                onPressed: busy
                    ? null
                    : context.read<GamificationCubit>().loadMorePredictions,
                child: const Text('Tải thêm lịch sử'),
              ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _openGame1(
    BuildContext context,
    GamificationState state,
  ) async {
    final result = await showDialog<Game1FormValue>(
      context: context,
      builder: (_) => Game1Dialog(classes: state.classes),
    );
    if (result != null && context.mounted) {
      await context
          .read<GamificationCubit>()
          .submitGame1(classId: result.classId, count: result.count);
    }
  }

  Future<void> _openGame2(
    BuildContext context,
    GamificationState state,
  ) async {
    final result = await showDialog<Game2FormValue>(
      context: context,
      builder: (_) => Game2Dialog(submissions: state.submissions),
    );
    if (result != null && context.mounted) {
      await context.read<GamificationCubit>().submitGame2(
            sessionId: result.sessionId,
            llmCount: result.llmCount,
            humanCount: result.humanCount,
          );
    }
  }

  Future<void> _openGame4(
    BuildContext context,
    GamificationState state,
  ) async {
    final result = await showDialog<Game4FormValue>(
      context: context,
      builder: (_) => Game4Dialog(subjects: state.subjects),
    );
    if (result != null && context.mounted) {
      await context.read<GamificationCubit>().submitGame4(
            subjectId: result.subjectId,
            bankSize: result.bankSize,
          );
    }
  }

  Future<void> _openGame6(
    BuildContext context,
    GamificationState state,
  ) async {
    final session = state.game6;
    if (session == null) return;
    final result = await showDialog<List<int>>(
      context: context,
      builder: (_) => Game6Dialog(session: session),
    );
    if (result != null && context.mounted) {
      await context.read<GamificationCubit>().submitGame6(result);
    }
  }

  Future<void> _openErrorReview(BuildContext context) async {
    final result = await showDialog<ErrorReviewFormValue>(
      context: context,
      builder: (_) => const ErrorReviewDialog(),
    );
    if (result != null && context.mounted) {
      await context.read<GamificationCubit>().reviewError(
            questionId: result.questionId,
            ratingUserId: result.ratingUserId,
            confirmed: result.confirmed,
            notes: result.notes,
          );
    }
  }

  Future<void> _finalizeSemester(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Chốt sổ học kỳ?'),
        content: const Text(
          'Thao tác này tổng kết điểm gamification của học kỳ hiện tại. '
          'Chỉ tiếp tục khi dữ liệu đã được đối soát.',
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Chốt học kỳ',
            onCancel: () => Navigator.of(dialogContext).pop(false),
            onAction: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<GamificationCubit>().finalizeSemester();
    }
  }

  Future<void> _rebuildLeaderboard(
    BuildContext context,
    GamificationState state,
  ) async {
    var type = 'SEMESTER';
    int? subjectId;
    final result = await showDialog<({String type, int? subjectId})>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Tái tạo bảng xếp hạng'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              DropdownButtonFormField<String>(
                value: type,
                decoration: const InputDecoration(labelText: 'Phạm vi'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(
                    value: 'SEMESTER',
                    child: Text('Toàn học kỳ'),
                  ),
                  DropdownMenuItem(
                    value: 'SUBJECT',
                    child: Text('Theo môn học'),
                  ),
                ],
                onChanged: (value) => setState(() {
                  type = value ?? type;
                  if (type == 'SEMESTER') subjectId = null;
                }),
              ),
              if (type == 'SUBJECT') ...<Widget>[
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Môn học'),
                  items: state.subjects
                      .map((item) => DropdownMenuItem<int>(
                            value: item.id,
                            child: Text(
                              '${item.code} · ${item.name}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => subjectId = value),
                ),
              ],
            ],
          ),
          actions: <Widget>[
            AppDialogActionRow(
              cancelLabel: 'Hủy',
              actionLabel: 'Tái tạo',
              actionEnabled: type != 'SUBJECT' || subjectId != null,
              onCancel: () => Navigator.of(dialogContext).pop(),
              onAction: () => Navigator.of(dialogContext).pop(
                (type: type, subjectId: subjectId),
              ),
            ),
          ],
        ),
      ),
    );
    if (result != null && context.mounted) {
      await context.read<GamificationCubit>().rebuildLeaderboard(
            type: result.type,
            subjectId: result.subjectId,
          );
    }
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({
    required this.status,
    required this.busy,
    required this.onCheckIn,
  });
  final CheckInStatus? status;
  final bool busy;
  final VoidCallback onCheckIn;

  @override
  Widget build(BuildContext context) {
    final checked = status?.hasCheckedInToday == true;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.local_fire_department_rounded,
              color: AppColors.white, size: 42),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('Điểm danh hằng ngày',
                    style: TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 17)),
                const SizedBox(height: 3),
                Text(
                  '${status?.currentStreak ?? 0} ngày liên tiếp',
                  style: const TextStyle(color: AppColors.white),
                ),
              ],
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.white,
              foregroundColor: AppColors.primary,
              disabledBackgroundColor: AppColors.whiteMuted,
              disabledForegroundColor: AppColors.primaryDark,
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: checked || busy ? null : onCheckIn,
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(checked ? 'Đã điểm danh' : 'Điểm danh'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title,
                style:
                    const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(
                    color: AppColors.textSecondary, fontSize: 12)),
          ],
        ),
      );
}

class _GameCard extends StatelessWidget {
  const _GameCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
    this.enabled = true,
    this.disabledText = '',
  });
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;
  final bool enabled;
  final String disabledText;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          leading: CircleAvatar(
            backgroundColor: AppColors.primaryLight,
            child: Icon(icon, color: AppColors.primary),
          ),
          title:
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(enabled ? description : disabledText),
          trailing:
              Icon(enabled ? Icons.chevron_right_rounded : Icons.lock_outline),
          onTap: enabled ? onTap : null,
        ),
      );
}

class _MyRankCard extends StatelessWidget {
  const _MyRankCard({required this.value});
  final MyRank value;
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primaryLight,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: <Widget>[
          const Icon(Icons.emoji_events_rounded,
              color: AppColors.warning, size: 34),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Hạng #${value.rank} · Top ${value.topPercent.toStringAsFixed(1)}%',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Text('${value.totalPoints.toStringAsFixed(1)} điểm'),
        ]),
      );
}

class _LeaderboardTile extends StatelessWidget {
  const _LeaderboardTile(this.entry);
  final LeaderboardEntry entry;
  @override
  Widget build(BuildContext context) => Card(
        color: entry.isCurrentUser ? AppColors.primaryLight : null,
        margin: const EdgeInsets.only(bottom: 7),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor:
                entry.rank <= 3 ? AppColors.warningLight : AppColors.background,
            child: Text('#${entry.rank}',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          title: Text(entry.fullName,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(entry.userCode),
          trailing: Text('${entry.totalPoints.toStringAsFixed(1)} đ'),
        ),
      );
}

class _PredictionTile extends StatelessWidget {
  const _PredictionTile(this.item);
  final GamePrediction item;
  @override
  Widget build(BuildContext context) {
    final resolved = item.status == 'RESOLVED';
    final result = item.isCorrect;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(
          !resolved
              ? Icons.schedule_rounded
              : result == true
                  ? Icons.check_circle_rounded
                  : Icons.cancel_rounded,
          color: !resolved
              ? AppColors.warning
              : result == true
                  ? AppColors.success
                  : AppColors.error,
        ),
        title: Text(_gameLabel(item.gameType),
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(DateTimeFormatter.short(item.createdAt)),
        trailing: Text(!resolved
            ? 'Chờ kết quả'
            : result == true
                ? 'Chính xác'
                : 'Chưa đúng'),
      ),
    );
  }

  static String _gameLabel(String value) => switch (value) {
        'GAME_1_PARTICIPANTS' => 'Game 1 · Số người tham gia',
        'GAME_2_APPROVED_QUESTIONS' => 'Game 2 · Câu được duyệt',
        'GAME_4_SUBJECT_BANK_SIZE' => 'Game 4 · Quy mô ngân hàng',
        'GAME_5_REPORT_ERROR' => 'Game 5 · Báo câu lỗi',
        'GAME_6_LLM_IDENTIFICATION' => 'Game 6 · Nhận diện AI',
        _ => 'Dự đoán học thuật',
      };
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text});
  final String text;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Text(text,
                style: const TextStyle(color: AppColors.textSecondary)),
          ),
        ),
      );
}

class _FailureView extends StatelessWidget {
  const _FailureView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            const Icon(Icons.cloud_off_rounded, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ]),
        ),
      );
}
