import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_dialog_action_row.dart';
import '../../academic_management/model/academic_models.dart';
import '../cubit/badge_cubit.dart';
import '../cubit/badge_state.dart';
import '../model/badge_models.dart';

class SaveBadgeDialog extends StatefulWidget {
  const SaveBadgeDialog({
    required this.subjects,
    this.badge,
    super.key,
  });

  final List<SubjectCatalogItem> subjects;
  final BadgeDefinition? badge;

  @override
  State<SaveBadgeDialog> createState() => _SaveBadgeDialogState();
}

class _SaveBadgeDialogState extends State<SaveBadgeDialog> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _value;
  String _tier = 'BRONZE';
  String _criteriaType = 'COUNTER_THRESHOLD';
  String _counterEvent = 'APPROVED_QUESTIONS';
  String _targetRole = 'ALL';
  int? _subjectId;
  bool _active = true;

  @override
  void initState() {
    super.initState();
    final badge = widget.badge;
    _name = TextEditingController(text: badge?.name ?? '');
    _description = TextEditingController(text: badge?.description ?? '');
    _tier = badge?.tier.isNotEmpty == true ? badge!.tier : 'BRONZE';
    _criteriaType = badge?.criteria['type']?.toString() ?? 'COUNTER_THRESHOLD';
    _counterEvent = _counterEvents.contains(badge?.triggerEvent)
        ? badge!.triggerEvent
        : 'APPROVED_QUESTIONS';
    _targetRole = badge?.criteria['target_role']?.toString() ?? 'ALL';
    _subjectId = _nullableInt(badge?.criteria['subject_id']);
    _active = badge?.active ?? true;
    _value = TextEditingController(text: _criteriaValue(badge));
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.badge == null ? 'Tạo huy hiệu' : 'Sửa huy hiệu'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: _name,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Tên huy hiệu'),
              ),
              TextField(
                controller: _description,
                maxLength: 500,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Mô tả'),
              ),
              DropdownButtonFormField<String>(
                value: _tier,
                decoration: const InputDecoration(labelText: 'Cấp bậc'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'BRONZE', child: Text('Đồng')),
                  DropdownMenuItem(value: 'SILVER', child: Text('Bạc')),
                  DropdownMenuItem(value: 'GOLD', child: Text('Vàng')),
                  DropdownMenuItem(value: 'PLATINUM', child: Text('Bạch kim')),
                ],
                onChanged: (value) => setState(() => _tier = value ?? _tier),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _criteriaType,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Loại tiêu chí'),
                items: const <DropdownMenuItem<String>>[
                  DropdownMenuItem(
                    value: 'COUNTER_THRESHOLD',
                    child: Text('Đạt ngưỡng bộ đếm'),
                  ),
                  DropdownMenuItem(
                    value: 'STREAK',
                    child: Text('Chuỗi ngày liên tiếp'),
                  ),
                  DropdownMenuItem(
                    value: 'SUBJECT_MASTERY',
                    child: Text('Thành thạo môn học'),
                  ),
                  DropdownMenuItem(
                    value: 'LEADERBOARD_RANK',
                    child: Text('Thứ hạng bảng xếp hạng'),
                  ),
                  DropdownMenuItem(
                    value: 'MANUAL_GRANT',
                    child: Text('Trao thủ công'),
                  ),
                ],
                onChanged: (value) => setState(() {
                  _criteriaType = value ?? _criteriaType;
                  _value.clear();
                }),
              ),
              const SizedBox(height: 12),
              if (_criteriaType == 'COUNTER_THRESHOLD') ...<Widget>[
                DropdownButtonFormField<String>(
                  value: _counterEvent,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Sự kiện'),
                  items: _counterEvents
                      .map((value) => DropdownMenuItem<String>(
                            value: value,
                            child: Text(_eventLabel(value)),
                          ))
                      .toList(),
                  onChanged: (value) =>
                      setState(() => _counterEvent = value ?? _counterEvent),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _targetRole,
                  decoration:
                      const InputDecoration(labelText: 'Vai trò áp dụng'),
                  items: const <DropdownMenuItem<String>>[
                    DropdownMenuItem(value: 'ALL', child: Text('Tất cả')),
                    DropdownMenuItem(
                        value: 'STUDENT', child: Text('Sinh viên')),
                    DropdownMenuItem(
                        value: 'LECTURER', child: Text('Giảng viên')),
                    DropdownMenuItem(
                        value: 'ADMIN', child: Text('Quản trị viên')),
                  ],
                  onChanged: (value) =>
                      setState(() => _targetRole = value ?? _targetRole),
                ),
              ],
              if (_criteriaType == 'SUBJECT_MASTERY')
                DropdownButtonFormField<int>(
                  value: _subjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Môn học'),
                  items: widget.subjects
                      .map((item) => DropdownMenuItem<int>(
                            value: item.id,
                            child: Text('${item.code} · ${item.name}',
                                overflow: TextOverflow.ellipsis),
                          ))
                      .toList(),
                  onChanged: (value) => setState(() => _subjectId = value),
                ),
              if (_criteriaType != 'MANUAL_GRANT') ...<Widget>[
                const SizedBox(height: 12),
                TextField(
                  controller: _value,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: _valueLabel),
                ),
              ],
              if (widget.badge != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Đang hoạt động'),
                  value: _active,
                  onChanged: (value) => setState(() => _active = value),
                ),
            ],
          ),
        ),
        actions: <Widget>[
          AppDialogActionRow(
            cancelLabel: 'Hủy',
            actionLabel: 'Lưu',
            onCancel: () => Navigator.of(context).pop(),
            onAction: _submit,
          ),
        ],
      );

  String get _valueLabel => switch (_criteriaType) {
        'STREAK' => 'Số ngày liên tiếp',
        'SUBJECT_MASTERY' => 'Số câu được duyệt',
        'LEADERBOARD_RANK' => 'Thứ hạng cần đạt (1–10)',
        _ => 'Ngưỡng cần đạt',
      };

  void _submit() {
    final value = int.tryParse(_value.text.trim());
    Map<String, dynamic> criteria;
    String trigger;
    switch (_criteriaType) {
      case 'STREAK':
        if (value == null || value < 1) return;
        criteria = BadgeCriteriaFactory.streak(value);
        trigger = 'STUDY_STREAK';
      case 'SUBJECT_MASTERY':
        if (value == null || value < 1 || _subjectId == null) return;
        criteria = BadgeCriteriaFactory.subjectMastery(
          subjectId: _subjectId!,
          approvedQuestions: value,
        );
        trigger = 'APPROVED_QUESTIONS';
      case 'LEADERBOARD_RANK':
        if (value == null || value < 1 || value > 10) return;
        criteria = BadgeCriteriaFactory.leaderboard(rank: value);
        trigger = 'LEADERBOARD_RANK';
      case 'MANUAL_GRANT':
        criteria = BadgeCriteriaFactory.manual(_description.text);
        trigger = 'MANUAL_GRANT';
      default:
        if (value == null || value < 1) return;
        criteria = BadgeCriteriaFactory.counter(
          threshold: value,
          targetRole: _targetRole,
        );
        trigger = _counterEvent;
    }
    Navigator.of(context).pop<SaveBadgeRequest>(SaveBadgeRequest(
      name: _name.text,
      description: _description.text,
      tier: _tier,
      triggerEvent: trigger,
      criteria: criteria,
      active: widget.badge == null ? null : _active,
    ));
  }

  static const List<String> _counterEvents = <String>[
    'APPROVED_QUESTIONS',
    'PROPOSED_QUESTIONS',
    'REVIEWED_SESSIONS',
    'ACCEPTED_FRIENDS',
    'PUBLIC_POINTS',
  ];

  static String _eventLabel(String value) => switch (value) {
        'APPROVED_QUESTIONS' => 'Câu hỏi được duyệt',
        'PROPOSED_QUESTIONS' => 'Câu hỏi đã đề xuất',
        'REVIEWED_SESSIONS' => 'Phiên đã duyệt',
        'ACCEPTED_FRIENDS' => 'Bạn bè đã kết nối',
        _ => 'Điểm công khai',
      };

  static String _criteriaValue(BadgeDefinition? badge) {
    final criteria = badge?.criteria ?? const <String, dynamic>{};
    final value = criteria['threshold'] ??
        criteria['streak_days'] ??
        criteria['approved_questions_count'] ??
        criteria['target_rank'];
    return value?.toString() ?? '';
  }

  static int? _nullableInt(Object? value) =>
      value is num ? value.toInt() : int.tryParse(value?.toString() ?? '');
}

class BadgeAccountsDialog extends StatefulWidget {
  const BadgeAccountsDialog({
    required this.badge,
    required this.holders,
    this.readOnly = false,
    super.key,
  });

  final BadgeDefinition badge;
  final bool holders;
  final bool readOnly;

  @override
  State<BadgeAccountsDialog> createState() => _BadgeAccountsDialogState();
}

class _BadgeAccountsDialogState extends State<BadgeAccountsDialog> {
  final _query = TextEditingController();
  final _reason = TextEditingController();
  final Set<int> _selected = <int>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BadgeCubit>().searchAccounts(
            badgeId: widget.badge.id,
            holders: widget.holders,
          );
    });
  }

  @override
  void dispose() {
    _query.dispose();
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(
          widget.readOnly
              ? 'Người đã đạt huy hiệu'
              : widget.holders
                  ? 'Thu hồi huy hiệu'
                  : 'Cấp huy hiệu',
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: _query,
                decoration: InputDecoration(
                  labelText: 'Tìm theo tên hoặc email',
                  suffixIcon: IconButton(
                    onPressed: () => context.read<BadgeCubit>().searchAccounts(
                          badgeId: widget.badge.id,
                          holders: widget.holders,
                          query: _query.text,
                        ),
                    icon: const Icon(Icons.search_rounded),
                  ),
                ),
                onSubmitted: (value) =>
                    context.read<BadgeCubit>().searchAccounts(
                          badgeId: widget.badge.id,
                          holders: widget.holders,
                          query: value,
                        ),
              ),
              const SizedBox(height: 8),
              Flexible(
                child: BlocBuilder<BadgeCubit, BadgeState>(
                  builder: (context, state) {
                    if (state.action == BadgeAction.searchAccounts &&
                        state.actionStatus == BadgeActionStatus.loading &&
                        state.accounts.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.accounts.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(20),
                        child: Text('Không tìm thấy tài khoản phù hợp.'),
                      );
                    }
                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: state.accounts.length,
                      itemBuilder: (context, index) {
                        final account = state.accounts[index];
                        if (widget.readOnly) {
                          return ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.person_outline_rounded),
                            ),
                            title: Text(account.fullName),
                            subtitle: Text(account.email),
                          );
                        }
                        return CheckboxListTile(
                          value: _selected.contains(account.userId),
                          title: Text(account.fullName),
                          subtitle: Text(account.email),
                          onChanged: (value) => setState(() {
                            value == true
                                ? _selected.add(account.userId)
                                : _selected.remove(account.userId);
                          }),
                        );
                      },
                    );
                  },
                ),
              ),
              if (!widget.readOnly && !widget.holders) ...<Widget>[
                const SizedBox(height: 8),
                TextField(
                  controller: _reason,
                  maxLength: 255,
                  decoration: const InputDecoration(labelText: 'Lý do trao'),
                ),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          if (widget.readOnly)
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Đóng'),
            )
          else
            AppDialogActionRow(
              cancelLabel: 'Hủy',
              actionLabel: widget.holders ? 'Thu hồi' : 'Cấp huy hiệu',
              onCancel: () => Navigator.of(context).pop(),
              onAction: _submit,
            ),
        ],
      );

  Future<void> _submit() async {
    if (_selected.isEmpty) return;
    final cubit = context.read<BadgeCubit>();
    if (widget.holders) {
      await cubit.revoke(badgeId: widget.badge.id, userIds: _selected.toList());
    } else {
      await cubit.grant(
        badgeId: widget.badge.id,
        userIds: _selected.toList(),
        reason: _reason.text,
      );
    }
    if (mounted && cubit.state.actionStatus == BadgeActionStatus.success) {
      Navigator.of(context).pop();
    }
  }
}

Color badgeTierColor(String tier) => switch (tier) {
      'GOLD' => AppColors.warning,
      'SILVER' => AppColors.textSecondary,
      'PLATINUM' => AppColors.primaryDark,
      _ => AppColors.primary,
    };
