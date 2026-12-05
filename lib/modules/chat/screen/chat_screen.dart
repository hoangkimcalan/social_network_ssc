import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/app_snackbar.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../cubit/chat_cubit.dart';
import '../cubit/chat_state.dart';
import '../model/chat_models.dart';
import '../utilities/chat_avatar.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<ChatCubit>().loadOlder();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (previous, current) =>
          previous.message != current.message && current.message != null,
      listener: (context, state) {
        final value = state.message!;
        if (value.startsWith('Đã')) {
          AppSnackbar.showSuccess(context, value);
        } else {
          AppSnackbar.showError(context, value);
        }
        if (state.status != ChatStatus.failure) {
          context.read<ChatCubit>().consumeMessage();
        }
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: Row(
              children: <Widget>[
                ChatAvatar(
                  imageUrl: state.avatarUrl,
                  radius: 18,
                  active: state.peerActive == true,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        state.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        state.peerTyping ? 'Đang nhập...' : _statusLabel(state),
                        style: const TextStyle(
                          color: AppColors.whiteMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          body: switch (state.status) {
            ChatStatus.initial ||
            ChatStatus.loading =>
              const Center(child: CircularProgressIndicator()),
            ChatStatus.failure => _ChatError(
                message: state.message ?? 'Không thể mở cuộc trò chuyện.',
                onRetry: context.read<ChatCubit>().retryOpen,
              ),
            ChatStatus.success => Column(
                children: <Widget>[
                  if (state.connectionStatus != ChatConnectionStatus.connected)
                    const _RealtimeBanner(),
                  Expanded(child: _buildMessages(state)),
                  _MessageComposer(
                    controller: _controller,
                    enabled: state.connectionStatus ==
                        ChatConnectionStatus.connected,
                    sending: state.isSending,
                    onChanged: context.read<ChatCubit>().onComposerChanged,
                    onPickImage: _pickImage,
                    onSend: _send,
                  ),
                ],
              ),
          },
        );
      },
    );
  }

  Widget _buildMessages(ChatState state) {
    if (state.messages.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Chưa có tin nhắn. Hãy bắt đầu cuộc trò chuyện.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }
    final currentUserId = context.read<ChatCubit>().currentUserId;
    return ListView.builder(
      controller: _scrollController,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
      itemCount: state.messages.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.messages.length) {
          return const Padding(
            padding: EdgeInsets.all(12),
            child: Center(
              child: SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        final message = state.messages[index];
        final own = message.senderId == currentUserId;
        final read = own &&
            state.peerLastReadMessageId != null &&
            message.messageId <= state.peerLastReadMessageId! &&
            index == 0;
        return _MessageBubble(
          message: message,
          own: own,
          read: read,
          onLongPress: message.isSystem || message.revoked
              ? null
              : () => _showMessageActions(message, own),
        );
      },
    );
  }

  Future<void> _send() async {
    final sent = await context.read<ChatCubit>().sendText(_controller.text);
    if (sent && mounted) {
      _controller.clear();
      await _scrollToLatest();
    }
  }

  Future<void> _pickImage() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Chụp ảnh'),
              onTap: () => sheetContext.pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.primary,
              ),
              title: const Text('Chọn từ thư viện'),
              onTap: () => sheetContext.pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final file = await _imagePicker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      final sent = await context.read<ChatCubit>().sendImage(bytes, file.name);
      if (sent && mounted) await _scrollToLatest();
    } on Object {
      if (mounted) {
        AppSnackbar.showError(
          context,
          'Không thể mở ảnh. Vui lòng kiểm tra quyền truy cập.',
        );
      }
    }
  }

  Future<void> _scrollToLatest() async {
    if (!_scrollController.hasClients) return;
    await _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  Future<void> _showMessageActions(ChatMessage message, bool own) async {
    final scope = await showModalBottomSheet<DeleteMessageScope>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
              leading: const Icon(Icons.delete_outline_rounded),
              title: const Text('Xóa ở phía tôi'),
              onTap: () => sheetContext.pop(DeleteMessageScope.me),
            ),
            if (own)
              ListTile(
                leading: const Icon(
                  Icons.undo_rounded,
                  color: AppColors.error,
                ),
                title: const Text(
                  'Thu hồi với mọi người',
                  style: TextStyle(color: AppColors.error),
                ),
                onTap: () => sheetContext.pop(DeleteMessageScope.everyone),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (scope != null && mounted) {
      await context.read<ChatCubit>().deleteMessage(message.messageId, scope);
    }
  }

  String _statusLabel(ChatState state) {
    if (state.peerActive == true) return 'Đang hoạt động';
    if (state.peerActive == false &&
        state.connectionStatus == ChatConnectionStatus.connected) {
      return 'Không hoạt động';
    }
    return switch (state.connectionStatus) {
      ChatConnectionStatus.connected => 'Đã kết nối',
      ChatConnectionStatus.connecting => 'Đang kết nối...',
      ChatConnectionStatus.disconnected => 'Mất kết nối',
    };
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.own,
    required this.read,
    this.onLongPress,
  });

  final ChatMessage message;
  final bool own;
  final bool read;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    if (message.isSystem) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 28),
        child: Text(
          message.content,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
      );
    }
    final textColor = own ? AppColors.white : AppColors.textPrimary;
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: onLongPress,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78,
          ),
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
          decoration: BoxDecoration(
            color: own ? AppColors.primary : AppColors.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(18),
              topRight: const Radius.circular(18),
              bottomLeft: Radius.circular(own ? 18 : 4),
              bottomRight: Radius.circular(own ? 4 : 18),
            ),
            border: own ? null : Border.all(color: AppColors.divider),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 4,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (message.replyToMessage != null)
                _ReplyPreview(
                  preview: message.replyToMessage!,
                  own: own,
                ),
              if (!message.revoked && message.mediaUrls.isNotEmpty)
                ...message.mediaUrls.take(4).map(
                      (url) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            url,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            errorBuilder: (_, __, ___) => const SizedBox(
                              height: 80,
                              child: Center(
                                child: Icon(Icons.broken_image_outlined),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
              if (message.revoked || message.content.trim().isNotEmpty)
                Text(
                  message.revoked
                      ? 'Tin nhắn đã được thu hồi'
                      : message.content,
                  style: TextStyle(
                    color: textColor,
                    fontStyle:
                        message.revoked ? FontStyle.italic : FontStyle.normal,
                  ),
                ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    DateTimeFormatter.short(message.createdAt),
                    style: TextStyle(
                      color:
                          own ? AppColors.whiteMuted : AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  if (read) ...<Widget>[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.done_all_rounded,
                      size: 14,
                      color: AppColors.white,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReplyPreview extends StatelessWidget {
  const _ReplyPreview({required this.preview, required this.own});

  final ReplyMessagePreview preview;
  final bool own;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: own ? AppColors.primaryDark : AppColors.background,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            preview.senderName,
            style: TextStyle(
              color: own ? AppColors.white : AppColors.primary,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          Text(
            preview.unavailable
                ? 'Tin nhắn không còn hiển thị'
                : preview.contentPreview,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: own ? AppColors.whiteMuted : AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.enabled,
    required this.sending,
    required this.onChanged,
    required this.onPickImage,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool sending;
  final ValueChanged<String> onChanged;
  final VoidCallback onPickImage;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              IconButton(
                tooltip: 'Gửi ảnh',
                onPressed: enabled && !sending ? onPickImage : null,
                color: AppColors.primary,
                icon: const Icon(Icons.add_photo_alternate_outlined),
              ),
              const SizedBox(width: 2),
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled && !sending,
                  minLines: 1,
                  maxLines: 5,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    hintText: enabled ? 'Aa' : 'Đang chờ kết nối trò chuyện...',
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                tooltip: 'Gửi',
                onPressed: enabled && !sending ? onSend : null,
                icon: sending
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : const Icon(Icons.send_rounded),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RealtimeBanner extends StatelessWidget {
  const _RealtimeBanner();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.warningLight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SizedBox.square(
              dimension: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Đang kết nối lại để gửi và nhận tin nhắn...',
                style: TextStyle(color: AppColors.warning, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatError extends StatelessWidget {
  const _ChatError({required this.message, required this.onRetry});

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
              Icons.forum_outlined,
              size: 52,
              color: AppColors.error,
            ),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 18),
            FilledButton.icon(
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
