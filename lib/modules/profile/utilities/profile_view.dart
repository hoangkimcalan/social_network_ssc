import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../model/user_profile.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({
    required this.profile,
    this.actions = const <Widget>[],
    this.onFriendsTap,
    this.onFollowsTap,
    this.onQuestionsTap,
    this.postsSection,
    this.onLoadMore,
    super.key,
  });

  final UserProfile profile;
  final List<Widget> actions;
  final VoidCallback? onFriendsTap;
  final VoidCallback? onFollowsTap;
  final VoidCallback? onQuestionsTap;
  final Widget? postsSection;
  final VoidCallback? onLoadMore;

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 && notification.metrics.extentAfter < 500) {
          onLoadMore?.call();
        }
        return false;
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: <Widget>[
          _ProfileHeader(profile: profile),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              20,
              16,
              postsSection == null ? 32 : 18,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (actions.isNotEmpty) ...<Widget>[
                  Wrap(spacing: 8, runSpacing: 8, children: actions),
                  const SizedBox(height: 20),
                ],
                _StatsCard(
                  profile: profile,
                  onFriendsTap: onFriendsTap,
                  onFollowsTap: onFollowsTap,
                  onQuestionsTap: onQuestionsTap,
                ),
                const SizedBox(height: 16),
                _InfoCard(profile: profile),
              ],
            ),
          ),
          if (postsSection != null) postsSection!,
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        SizedBox(
          height: 240,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: <Widget>[
              Positioned.fill(
                bottom: 44,
                child: _NetworkImageOrPlaceholder(
                  imageUrl: profile.coverUrl,
                  icon: Icons.school_outlined,
                ),
              ),
              Positioned(
                bottom: 0,
                child: CircleAvatar(
                  radius: 66,
                  backgroundColor: AppColors.white,
                  child: CircleAvatar(
                    radius: 61,
                    backgroundColor: AppColors.primaryLight,
                    backgroundImage: profile.avatarUrl != null
                        ? NetworkImage(profile.avatarUrl!)
                        : null,
                    child: profile.avatarUrl == null
                        ? const Icon(
                            Icons.person,
                            size: 64,
                            color: AppColors.primary,
                          )
                        : null,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            profile.fullName.isEmpty ? 'Người dùng SQB' : profile.fullName,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${profile.role} · ID ${profile.userId}',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _NetworkImageOrPlaceholder extends StatelessWidget {
  const _NetworkImageOrPlaceholder({
    required this.imageUrl,
    required this.icon,
  });

  final String? imageUrl;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url == null) {
      return const ColoredBox(
        color: AppColors.primaryLight,
        child: Center(
          child:
              Icon(Icons.school_outlined, size: 64, color: AppColors.primary),
        ),
      );
    }
    return Image.network(
      url,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) {
        return ColoredBox(
          color: AppColors.primaryLight,
          child: Center(child: Icon(icon, size: 64, color: AppColors.primary)),
        );
      },
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({
    required this.profile,
    this.onFriendsTap,
    this.onFollowsTap,
    this.onQuestionsTap,
  });

  final UserProfile profile;
  final VoidCallback? onFriendsTap;
  final VoidCallback? onFollowsTap;
  final VoidCallback? onQuestionsTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
        child: Row(
          children: <Widget>[
            _Stat(
              label: 'Bạn bè',
              value: profile.friendsCount,
              onTap: onFriendsTap,
            ),
            _Stat(
              label: 'Theo dõi',
              value: profile.followersCount,
              onTap: onFollowsTap,
            ),
            _Stat(
              label: 'Câu hỏi',
              value: profile.totalProposedQuestions,
              onTap: onQuestionsTap,
            ),
            _Stat(label: 'Huy hiệu', value: profile.badgesCount),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.onTap});

  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              children: <Widget>[
                Text(
                  '$value',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: onTap == null
                            ? AppColors.textSecondary
                            : AppColors.primary,
                        fontSize: 12,
                        fontWeight:
                            onTap == null ? FontWeight.w400 : FontWeight.w600,
                      ),
                    ),
                    if (onTap != null) ...<Widget>[
                      const SizedBox(width: 1),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 15,
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.profile});

  final UserProfile profile;

  @override
  Widget build(BuildContext context) {
    final entries = <(IconData, String, String?)>[
      (Icons.email_outlined, 'Email', profile.email),
      (Icons.badge_outlined, 'Mã SV/CB', profile.studentLecturerCode),
      (Icons.apartment_outlined, 'Khoa/Viện', profile.schoolFaculty),
      (Icons.school_outlined, 'Chuyên ngành', profile.major),
      (Icons.groups_outlined, 'Lớp', profile.className),
      (Icons.info_outline, 'Giới thiệu', profile.bio),
      (
        Icons.workspace_premium_outlined,
        'Điểm gamification',
        profile.gamificationPoints.toString(),
      ),
    ].where((entry) => entry.$3?.isNotEmpty == true).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Thông tin',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            ...entries.map((entry) => _InfoRow(entry: entry)),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.entry});

  final (IconData, String, String?) entry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(entry.$1, size: 21, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: entry.$2 == 'Giới thiệu'
                ? _BioText(bio: entry.$3!)
                : Text.rich(
                    TextSpan(
                      text: '${entry.$2}: ',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      children: <InlineSpan>[
                        TextSpan(
                          text: entry.$3,
                          style: const TextStyle(fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _BioText extends StatelessWidget {
  const _BioText({required this.bio});

  final String bio;

  @override
  Widget build(BuildContext context) {
    final match = RegExp(
      r'Hướng nghiên cứu\s*:',
      caseSensitive: false,
    ).firstMatch(bio);
    final introduction =
        match == null ? bio.trim() : bio.substring(0, match.start).trimRight();
    final research = match == null ? null : bio.substring(match.end).trimLeft();

    return Text.rich(
      TextSpan(
        children: <InlineSpan>[
          const TextSpan(
            text: 'Giới thiệu: ',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: introduction),
          if (research?.isNotEmpty == true) ...<InlineSpan>[
            const TextSpan(
              text: '\nHướng nghiên cứu: ',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            TextSpan(text: research),
          ],
        ],
      ),
    );
  }
}
