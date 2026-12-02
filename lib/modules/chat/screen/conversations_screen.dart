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

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 400) {
      context.read<ConversationListCubit>().loadMore();
    }
  }

  @override
  void dispose() {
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
          if (state.status == ConversationListStatus.loading &&
              state.conversations.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == ConversationListStatus.failure &&
              state.conversations.isEmpty) {
            return _ConversationError(
              message:
                  state.message ?? 'Không thể tải danh sách cuộc trò chuyện.',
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
              itemCount:
                  state.conversations.length + (state.isLoadingMore ? 1 : 0),
              separatorBuilder: (_, __) => const Divider(
                height: 1,
                indent: 80,
              ),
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
                  active: state.presence[conversation.conversationId] == true,
                  onTap: () => _openConversation(conversation),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _openConversation(ChatConversation conversation) async {
    context
        .read<ConversationListCubit>()
        .markOpened(conversation.conversationId);
    await context.push(
      AppRoutes.conversation(conversation.conversationId),
      extra: <String, dynamic>{
        'title': conversation.displayName,
        'avatar_url': conversation.displayAvatarUrl,
      },
    );
    if (mounted) {
      await context.read<ConversationListCubit>().load(refresh: true);
    }
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.conversation,
    required this.active,
    required this.onTap,
  });

  final ChatConversation conversation;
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
                lastMessage?.preview ?? 'Chưa có tin nhắn',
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
          ? Container(
              constraints: const BoxConstraints(minWidth: 23, minHeight: 23),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.all(Radius.circular(12)),
              ),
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
            )
          : null,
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
              'Mở hồ sơ một người dùng và chọn Nhắn tin để bắt đầu.',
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
