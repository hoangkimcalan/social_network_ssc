import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/conversation_list_cubit.dart';
import '../cubit/conversation_list_state.dart';
import '../model/chat_models.dart';
import '../utilities/chat_avatar.dart';

class ConversationsScreen extends StatefulWidget {
  const ConversationsScreen({super.key});

  @override
  State<ConversationsScreen> createState() => _ConversationsScreenState();
}

class _ConversationsScreenState extends State<ConversationsScreen> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter < 400) {
      final cubit = context.read<ConversationListCubit>();
      if (cubit.state.isSearching) {
        cubit.loadMoreSearchResults();
      } else {
        cubit.loadMore();
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tin nhắn')),
      body: BlocConsumer<ConversationListCubit, ConversationListState>(
        listenWhen: (previous, current) =>
            previous.message != current.message && current.message != null,
        listener: (context, state) {
          AppSnackbar.showError(context, state.message!);
          context.read<ConversationListCubit>().consumeMessage();
        },
        builder: (context, state) {
          return Column(
            children: <Widget>[
              _UserSearchField(
                controller: _searchController,
                onChanged:
                    context.read<ConversationListCubit>().onSearchChanged,
                onSubmitted:
                    context.read<ConversationListCubit>().searchImmediately,
                onClear: _clearSearch,
              ),
              const Divider(height: 1),
              Expanded(
                child: state.isSearching
                    ? _buildSearchResults(state)
                    : _buildConversations(state),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildConversations(ConversationListState state) {
    if (state.status == ConversationListStatus.loading &&
        state.conversations.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == ConversationListStatus.failure &&
        state.conversations.isEmpty) {
      return _ConversationError(
        message: state.message ?? 'Không thể tải danh sách cuộc trò chuyện.',
      );
    }
    if (state.conversations.isEmpty) {
      return RefreshIndicator(
        onRefresh: () =>
            context.read<ConversationListCubit>().load(refresh: true),
        child: const CustomScrollView(
          physics: AlwaysScrollableScrollPhysics(),
          slivers: <Widget>[
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyConversations(),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: () =>
          context.read<ConversationListCubit>().load(refresh: true),
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: state.conversations.length + (state.isLoadingMore ? 1 : 0),
        separatorBuilder: (_, __) => const Divider(height: 1, indent: 80),
        itemBuilder: (context, index) {
          if (index == state.conversations.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final conversation = state.conversations[index];
          return _ConversationTile(
            conversation: conversation,
            currentUserId: context.read<ConversationListCubit>().currentUserId,
            active: state.presence[conversation.conversationId] == true,
            onTap: () => _openConversation(conversation),
          );
        },
      ),
    );
  }

  Widget _buildSearchResults(ConversationListState state) {
    if (state.searchStatus == ChatUserSearchStatus.loading &&
        state.searchResults.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.searchStatus == ChatUserSearchStatus.failure &&
        state.searchResults.isEmpty) {
      return _UserSearchError(
        message: state.searchMessage ?? 'Không thể tìm kiếm người dùng.',
        onRetry: () => context
            .read<ConversationListCubit>()
            .searchImmediately(state.searchQuery),
      );
    }
    if (state.searchStatus == ChatUserSearchStatus.success &&
        state.searchResults.isEmpty) {
      return const _EmptyUserSearch();
    }
    return ListView.separated(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount:
          state.searchResults.length + (state.isLoadingMoreSearch ? 1 : 0),
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 80),
      itemBuilder: (context, index) {
        if (index == state.searchResults.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final user = state.searchResults[index];
        return _UserSearchTile(
          user: user,
          onTap: () => _openDirectConversation(user),
        );
      },
    );
  }

  void _clearSearch() {
    _searchController.clear();
    context.read<ConversationListCubit>().onSearchChanged('');
  }

  Future<void> _openConversation(ChatConversation conversation) async {
    final cubit = context.read<ConversationListCubit>();
    cubit.markOpened(conversation.conversationId);
    await context.push(
      AppRoutes.conversation(conversation.conversationId),
      extra: <String, dynamic>{
        'title': conversation.displayName,
        'avatar_url': conversation.displayAvatarUrl,
      },
    );
    if (mounted && !cubit.isClosed) {
      await cubit.load(refresh: true);
    }
  }

  Future<void> _openDirectConversation(ChatUserSearchResult user) async {
    final cubit = context.read<ConversationListCubit>();
    FocusScope.of(context).unfocus();
    await context.push(
      AppRoutes.directChat(user.userId),
      extra: <String, dynamic>{
        'title': user.fullName,
        'avatar_url': user.avatarUrl,
      },
    );
    if (mounted && !cubit.isClosed) {
      _searchController.clear();
      cubit.onSearchChanged('');
      await cubit.load(refresh: true);
    }
  }
}

class _UserSearchField extends StatelessWidget {
  const _UserSearchField({
    required this.controller,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) => TextField(
          controller: controller,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: 'Tìm người để nhắn tin',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: value.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    onPressed: onClear,
                    icon: const Icon(Icons.close_rounded),
                  ),
            filled: true,
            fillColor: AppColors.background,
            isDense: true,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(24)),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ),
    );
  }
}

class _UserSearchTile extends StatelessWidget {
  const _UserSearchTile({required this.user, required this.onTap});

  final ChatUserSearchResult user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final detail = <String>[
      if (user.studentLecturerCode?.isNotEmpty == true)
        user.studentLecturerCode!,
      user.roleLabel,
    ].join(' · ');
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      leading: ChatAvatar(imageUrl: user.avatarUrl),
      title: Text(
        user.fullName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        detail,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: AppColors.textSecondary),
      ),
      trailing: const SizedBox.square(
        dimension: 38,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child:
              Icon(Icons.chat_bubble_outline_rounded, color: AppColors.primary),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.currentUserId,
    required this.active,
    required this.onTap,
  });

  final ChatConversation conversation;
  final int currentUserId;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = conversation.unreadCount > 0;
    final lastMessage = conversation.lastMessage;
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      leading: ChatAvatar(
        imageUrl: conversation.displayAvatarUrl,
        active: active,
      ),
      title: Text(
        conversation.displayName,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontWeight: unread ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                lastMessage?.previewFor(currentUserId) ?? 'Chưa có tin nhắn',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color:
                      unread ? AppColors.textPrimary : AppColors.textSecondary,
                  fontWeight: unread ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (lastMessage?.createdAt != null) ...<Widget>[
              const SizedBox(width: 8),
              Text(
                DateTimeFormatter.short(lastMessage!.createdAt),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ],
        ),
      ),
      trailing: unread
          ? SizedBox(
              width: conversation.unreadCount > 99 ? 32 : 23,
              height: 23,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Center(
                  child: Text(
                    conversation.unreadCount > 99
                        ? '99+'
                        : '${conversation.unreadCount}',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}

class _EmptyUserSearch extends StatelessWidget {
  const _EmptyUserSearch();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.person_search_outlined,
              size: 56,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 12),
            Text(
              'Không tìm thấy người dùng',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              'Thử tìm bằng họ tên, email hoặc mã sinh viên/cán bộ.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserSearchError extends StatelessWidget {
  const _UserSearchError({required this.message, required this.onRetry});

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
            const Icon(
              Icons.search_off_rounded,
              size: 50,
              color: AppColors.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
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

class _EmptyConversations extends StatelessWidget {
  const _EmptyConversations();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.forum_outlined,
              size: 60,
              color: AppColors.textSecondary,
            ),
            SizedBox(height: 14),
            Text(
              'Chưa có cuộc trò chuyện',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              'Tìm một người dùng ở phía trên để bắt đầu trò chuyện.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConversationError extends StatelessWidget {
  const _ConversationError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.cloud_off_outlined,
              size: 50,
              color: AppColors.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: context.read<ConversationListCubit>().load,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Thử lại'),
            ),
          ],
        ),
      ),
    );
  }
}
