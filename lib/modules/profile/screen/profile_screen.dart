import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/input_validators.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../post/cubit/profile_posts_cubit.dart';
import '../../post/utilities/profile_posts_section.dart';
import '../cubit/profile_cubit.dart';
import '../cubit/profile_state.dart';
import '../utilities/profile_view.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final GlobalKey<FormState> _searchFormKey = GlobalKey<FormState>();
  final TextEditingController _userIdController = TextEditingController();

  @override
  void dispose() {
    _userIdController.dispose();
    super.dispose();
  }

  void _openPublicProfile() {
    if (_searchFormKey.currentState?.validate() != true) {
      return;
    }
    final userId = int.parse(_userIdController.text.trim());
    context.push(AppRoutes.publicProfile(userId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hồ sơ của tôi'),
      ),
      body: Column(
        children: <Widget>[
          Material(
            color: AppColors.surface,
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Form(
                key: _searchFormKey,
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: TextFormField(
                        controller: _userIdController,
                        keyboardType: TextInputType.number,
                        textInputAction: TextInputAction.search,
                        validator: InputValidators.positiveUserId,
                        onFieldSubmitted: (_) => _openPublicProfile(),
                        decoration: const InputDecoration(
                          isDense: true,
                          labelText: 'Xem hồ sơ theo user ID',
                          prefixIcon: Icon(Icons.person_search_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      tooltip: 'Tìm người dùng',
                      onPressed: _openPublicProfile,
                      icon: const Icon(Icons.search),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<ProfileCubit, ProfileState>(
              builder: (context, state) {
                return switch (state.status) {
                  ProfileStatus.initial ||
                  ProfileStatus.loading =>
                    const Center(child: CircularProgressIndicator()),
                  ProfileStatus.failure => _ProfileError(
                      message: state.message ?? 'Không thể tải hồ sơ.',
                      onRetry: context.read<ProfileCubit>().loadCurrentUser,
                    ),
                  ProfileStatus.empty => const Center(
                      child: Text('Không có thông tin hồ sơ.'),
                    ),
                  ProfileStatus.success => RefreshIndicator(
                      onRefresh: () => Future.wait<void>(<Future<void>>[
                        context.read<ProfileCubit>().loadCurrentUser(),
                        context.read<ProfilePostsCubit>().load(refresh: true),
                      ]),
                      child: ProfileView(
                        profile: state.profile!,
                        onFriendsTap: () => context.push(AppRoutes.friendships),
                        onFollowsTap: () => context.push(AppRoutes.follows),
                        onQuestionsTap:
                            state.profile!.role.toUpperCase() == 'STUDENT'
                                ? () => context.push(AppRoutes.submissions)
                                : null,
                        onLoadMore: context.read<ProfilePostsCubit>().loadMore,
                        postsSection: ProfilePostsSection(
                          currentUserId: context
                                  .watch<AuthCubit>()
                                  .state
                                  .session
                                  ?.userId ??
                              state.profile!.userId,
                          isOwnProfile: true,
                        ),
                        actionSection: SizedBox(
                          height: 48,
                          child: FilledButton.tonalIcon(
                            onPressed: () async {
                              await context.push(AppRoutes.editProfile);
                              if (context.mounted) {
                                await context
                                    .read<ProfileCubit>()
                                    .loadCurrentUser();
                              }
                            },
                            icon: const Icon(Icons.edit_rounded, size: 20),
                            label: const Text('Chỉnh sửa hồ sơ'),
                          ),
                        ),
                      ),
                    ),
                };
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileError extends StatelessWidget {
  const _ProfileError({required this.message, required this.onRetry});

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
