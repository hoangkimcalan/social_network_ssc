import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_toast.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/badge_cubit.dart';
import '../cubit/badge_state.dart';
import '../model/badge_models.dart';
import '../utilities/badge_dialogs.dart';

class BadgeScreen extends StatelessWidget {
  const BadgeScreen({required this.isAdmin, super.key});
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: BlocConsumer<BadgeCubit, BadgeState>(
        listenWhen: (previous, current) =>
            previous.actionStatus != current.actionStatus ||
            previous.message != current.message,
        listener: (context, state) {
          final message = state.message;
          if (message == null) return;
          if (state.actionStatus == BadgeActionStatus.success) {
            AppToast.showSuccess(context, message);
          } else if (state.actionStatus == BadgeActionStatus.failure) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(message)));
          }
          context.read<BadgeCubit>().consumeAction();
        },
        builder: (context, state) => Scaffold(
          appBar: AppBar(
            title: Text(isAdmin ? 'Quản lý huy hiệu' : 'Huy hiệu & Danh hiệu'),
            bottom: const TabBar(
              labelColor: AppColors.white,
              unselectedLabelColor: AppColors.whiteMuted,
              indicatorColor: AppColors.white,
              dividerColor: Colors.transparent,
              labelStyle: TextStyle(fontWeight: FontWeight.w700),
              unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500),
              tabs: <Widget>[
                Tab(text: 'Danh mục'),
                Tab(text: 'Của tôi'),
              ],
            ),
          ),
          floatingActionButton: isAdmin && state.status != BadgeStatus.loading
              ? FloatingActionButton.extended(
                  onPressed: () => _save(context, state),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Tạo huy hiệu'),
                )
              : null,
          body: _body(context, state),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, BadgeState state) {
    if (state.status == BadgeStatus.loading && state.catalog.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == BadgeStatus.failure && state.catalog.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
            const Icon(Icons.workspace_premium_outlined, size: 48),
            const SizedBox(height: 12),
            Text(state.message ?? 'Không thể tải huy hiệu.'),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: context.read<BadgeCubit>().load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ]),
        ),
      );
    }
    return TabBarView(
      children: <Widget>[
        RefreshIndicator(
          onRefresh: context.read<BadgeCubit>().load,
          child: state.catalog.isEmpty
              ? const _EmptyBadgeList(
                  message: 'Chưa có huy hiệu nào trong danh mục.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                  itemCount: state.catalog.length,
                  itemBuilder: (context, index) => _BadgeCard(
                    badge: state.catalog[index],
                    isAdmin: isAdmin,
                    onTap: isAdmin
                        ? () => _accounts(
                              context,
                              state.catalog[index],
                              holders: true,
                              readOnly: true,
                            )
                        : null,
                    onAction: (action) => _handleAction(
                      context,
                      state,
                      state.catalog[index],
                      action,
                    ),
                  ),
                ),
        ),
        RefreshIndicator(
          onRefresh: context.read<BadgeCubit>().load,
          child: state.mine.isEmpty
              ? const _EmptyBadgeList(
                  message: 'Bạn chưa sở hữu huy hiệu nào.',
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: state.mine.length,
                  itemBuilder: (context, index) =>
                      _EarnedBadgeCard(badge: state.mine[index]),
                ),
        ),
      ],
    );
  }

  Future<void> _handleAction(
    BuildContext context,
    BadgeState state,
    BadgeDefinition badge,
    String action,
  ) async {
    switch (action) {
      case 'edit':
        await _save(context, state, badge: badge);
      case 'grant':
        await _accounts(context, badge, holders: false);
      case 'revoke':
        await _accounts(context, badge, holders: true);
      case 'deactivate':
        await _deactivate(context, badge);
    }
  }

  Future<void> _save(
    BuildContext context,
    BadgeState state, {
    BadgeDefinition? badge,
  }) async {
    final request = await showDialog<SaveBadgeRequest>(
      context: context,
      builder: (_) => SaveBadgeDialog(
        subjects: state.subjects,
        badge: badge,
      ),
    );
    if (request != null && context.mounted) {
      await context.read<BadgeCubit>().save(
            badgeId: badge?.id,
            request: request,
          );
    }
  }

  Future<void> _accounts(
    BuildContext context,
    BadgeDefinition badge, {
    required bool holders,
    bool readOnly = false,
  }) async {
    final cubit = context.read<BadgeCubit>();
    await showDialog<void>(
      context: context,
      builder: (_) => BlocProvider<BadgeCubit>.value(
        value: cubit,
        child: BadgeAccountsDialog(
          badge: badge,
          holders: holders,
          readOnly: readOnly,
        ),
      ),
    );
  }

  Future<void> _deactivate(
    BuildContext context,
    BadgeDefinition badge,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Vô hiệu hóa huy hiệu?'),
        content: Text(
          'Huy hiệu “${badge.name}” sẽ ngừng được cấp tự động. '
          'Dữ liệu sở hữu trước đó không bị xóa.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Vô hiệu hóa'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await context.read<BadgeCubit>().deactivate(badge.id);
    }
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({
    required this.badge,
    required this.isAdmin,
    required this.onAction,
    this.onTap,
  });
  final BadgeDefinition badge;
  final bool isAdmin;
  final ValueChanged<String> onAction;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _BadgeIcon(url: badge.iconUrl, tier: badge.tier, size: 52),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(children: <Widget>[
                        Expanded(
                          child: Text(
                            badge.name,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _TierChip(tier: badge.tier),
                      ]),
                      const SizedBox(height: 5),
                      Text(
                        badge.description,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Row(children: <Widget>[
                        const Icon(
                          Icons.people_outline_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${badge.totalEarnedUsers} người đã đạt',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (!badge.active) ...<Widget>[
                          const SizedBox(width: 10),
                          const Flexible(
                            child: Text(
                              'Đã vô hiệu hóa',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                      ]),
                    ],
                  ),
                ),
                if (isAdmin)
                  PopupMenuButton<String>(
                    onSelected: onAction,
                    itemBuilder: (_) => const <PopupMenuEntry<String>>[
                      PopupMenuItem(value: 'edit', child: Text('Chỉnh sửa')),
                      PopupMenuItem(
                          value: 'grant', child: Text('Cấp huy hiệu')),
                      PopupMenuItem(value: 'revoke', child: Text('Thu hồi')),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'deactivate',
                        child: Text('Vô hiệu hóa'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
}

class _EarnedBadgeCard extends StatelessWidget {
  const _EarnedBadgeCard({required this.badge});
  final EarnedBadge badge;
  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(children: <Widget>[
            _BadgeIcon(url: badge.iconUrl, tier: badge.tier, size: 62),
            const SizedBox(height: 9),
            Text(badge.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 5),
            _TierChip(tier: badge.tier),
            const Spacer(),
            Text(
              badge.earnedAt == null
                  ? 'Đã đạt'
                  : DateTimeFormatter.short(badge.earnedAt),
              textAlign: TextAlign.center,
              style:
                  const TextStyle(color: AppColors.textSecondary, fontSize: 11),
            ),
          ]),
        ),
      );
}

class _BadgeIcon extends StatelessWidget {
  const _BadgeIcon({required this.url, required this.tier, required this.size});
  final String? url;
  final String tier;
  final double size;
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: badgeTierColor(tier).withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(Icons.workspace_premium_rounded,
          color: badgeTierColor(tier), size: size * 0.58),
    );
    if (url == null) return fallback;
    return ClipOval(
      child: Image.network(
        url!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }
}

class _TierChip extends StatelessWidget {
  const _TierChip({required this.tier});
  final String tier;
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: badgeTierColor(tier).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          switch (tier) {
            'SILVER' => 'Bạc',
            'GOLD' => 'Vàng',
            'PLATINUM' => 'Bạch kim',
            _ => 'Đồng',
          },
          style: TextStyle(
            color: badgeTierColor(tier),
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}

class _EmptyBadgeList extends StatelessWidget {
  const _EmptyBadgeList({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          const SizedBox(height: 140),
          const Icon(Icons.workspace_premium_outlined,
              size: 56, color: AppColors.textSecondary),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary)),
        ],
      );
}
