import 'package:equatable/equatable.dart';

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

String? _asNullableString(Object? value) {
  final text = value?.toString().trim();
  return text?.isNotEmpty == true ? text : null;
}

DateTime? _asDateTime(Object? value) {
  if (value is num) {
    return DateTime.fromMillisecondsSinceEpoch(value.toInt(), isUtc: true);
  }
  return DateTime.tryParse(value?.toString() ?? '');
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const <String, dynamic>{};

class ChatLastMessage extends Equatable {
  const ChatLastMessage({
    required this.messageId,
    required this.content,
    required this.messageType,
    required this.revoked,
    this.createdAt,
  });

  final int messageId;
  final String content;
  final String messageType;
  final bool revoked;
  final DateTime? createdAt;

  factory ChatLastMessage.fromJson(Map<String, dynamic> json) =>
      ChatLastMessage(
        messageId: _asInt(json['message_id']),
        content: json['content']?.toString() ?? '',
        messageType: json['message_type']?.toString() ?? 'TEXT',
        revoked: json['revoked'] == true,
        createdAt: _asDateTime(json['created_at']),
      );

  String get preview {
    if (revoked) return 'Tin nhắn đã được thu hồi';
    if (messageType == 'IMAGE') return 'Đã gửi một ảnh';
    if (messageType == 'VIDEO') return 'Đã gửi một video';
    if (messageType == 'GIF') return 'Đã gửi một ảnh động';
    return content;
  }

  @override
  List<Object?> get props =>
      <Object?>[messageId, content, messageType, revoked, createdAt];
}

class ChatConversation extends Equatable {
  const ChatConversation({
    required this.conversationId,
    required this.type,
    required this.displayName,
    required this.unreadCount,
    required this.memberCount,
    required this.muted,
    this.displayAvatarUrl,
    this.lastMessage,
    this.updatedAt,
  });

  final int conversationId;
  final String type;
  final String displayName;
  final String? displayAvatarUrl;
  final ChatLastMessage? lastMessage;
  final int unreadCount;
  final int memberCount;
  final bool muted;
  final DateTime? updatedAt;

  bool get isDirect => type.toUpperCase() == 'DIRECT';

  factory ChatConversation.fromJson(Map<String, dynamic> json) {
    final lastMessage = _asMap(json['last_message']);
    return ChatConversation(
      conversationId: _asInt(json['conversation_id']),
      type: json['type']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? 'Cuộc trò chuyện',
      displayAvatarUrl: _asNullableString(json['display_avatar_url']),
      lastMessage:
          lastMessage.isEmpty ? null : ChatLastMessage.fromJson(lastMessage),
      unreadCount: _asInt(json['unread_count']),
      memberCount: _asInt(json['member_count']),
      muted: json['muted'] == true,
      updatedAt: _asDateTime(json['updated_at']),
    );
  }

  ChatConversation copyWith({int? unreadCount}) => ChatConversation(
        conversationId: conversationId,
        type: type,
        displayName: displayName,
        displayAvatarUrl: displayAvatarUrl,
        lastMessage: lastMessage,
        unreadCount: unreadCount ?? this.unreadCount,
        memberCount: memberCount,
        muted: muted,
        updatedAt: updatedAt,
      );

  @override
  List<Object?> get props => <Object?>[
        conversationId,
        type,
        displayName,
        displayAvatarUrl,
        lastMessage,
        unreadCount,
        memberCount,
        muted,
        updatedAt,
      ];
}

class ConversationPage {
  const ConversationPage({
    required this.items,
    required this.hasNext,
    this.nextCursor,
  });

  final List<ChatConversation> items;
  final bool hasNext;
  final String? nextCursor;

  factory ConversationPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final pagination = _asMap(json['pagination']);
    final nextCursor = _asNullableString(json['next_cursor']);
    return ConversationPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => ChatConversation.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <ChatConversation>[],
      hasNext: pagination['has_next'] == true || nextCursor != null,
      nextCursor: nextCursor,
    );
  }
}

class ConversationMember extends Equatable {
  const ConversationMember({
    required this.userId,
    required this.fullName,
    this.avatarUrl,
  });

  final int userId;
  final String fullName;
  final String? avatarUrl;

  factory ConversationMember.fromJson(Map<String, dynamic> json) =>
      ConversationMember(
        userId: _asInt(json['user_id']),
        fullName: json['full_name']?.toString() ?? 'Người dùng',
        avatarUrl: _asNullableString(json['avatar_url']),
      );

  @override
  List<Object?> get props => <Object?>[userId, fullName, avatarUrl];
}

class ConversationDetail extends Equatable {
  const ConversationDetail({
    required this.conversationId,
    required this.type,
    required this.name,
    required this.members,
    this.avatarUrl,
  });

  final int conversationId;
  final String type;
  final String name;
  final String? avatarUrl;
  final List<ConversationMember> members;

  factory ConversationDetail.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'];
    return ConversationDetail(
      conversationId: _asInt(json['conversation_id']),
      type: json['type']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      avatarUrl: _asNullableString(json['avatar_url']),
      members: rawMembers is List
          ? rawMembers
              .whereType<Map>()
              .map((item) => ConversationMember.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <ConversationMember>[],
    );
  }

  ConversationMember? otherMember(int currentUserId) {
    for (final member in members) {
      if (member.userId != currentUserId) return member;
    }
    return null;
  }

  @override
  List<Object?> get props =>
      <Object?>[conversationId, type, name, avatarUrl, members];
}

class ReplyMessagePreview extends Equatable {
  const ReplyMessagePreview({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.contentPreview,
    required this.unavailable,
  });

  final int messageId;
  final int senderId;
  final String senderName;
  final String contentPreview;
  final bool unavailable;

  factory ReplyMessagePreview.fromJson(Map<String, dynamic> json) =>
      ReplyMessagePreview(
        messageId: _asInt(json['message_id']),
        senderId: _asInt(json['sender_id']),
        senderName: json['sender_name']?.toString() ?? '',
        contentPreview: json['content_preview']?.toString() ?? '',
        unavailable: json['unavailable'] == true,
      );

  @override
  List<Object> get props => <Object>[
        messageId,
        senderId,
        senderName,
        contentPreview,
        unavailable,
      ];
}

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.content,
    required this.messageType,
    required this.mediaUrls,
    required this.revoked,
    required this.edited,
    this.avatarUrl,
    this.createdAt,
    this.replyToMessage,
  });

  final int messageId;
  final int senderId;
  final String senderName;
  final String? avatarUrl;
  final String content;
  final String messageType;
  final List<String> mediaUrls;
  final DateTime? createdAt;
  final bool revoked;
  final bool edited;
  final ReplyMessagePreview? replyToMessage;

  bool get isSystem => messageType.toUpperCase() == 'SYSTEM';

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final rawMedia = json['media_urls'];
    final reply = _asMap(json['reply_to_message']);
    return ChatMessage(
      messageId: _asInt(json['message_id']),
      senderId: _asInt(json['sender_id']),
      senderName: json['sender_name']?.toString() ?? '',
      avatarUrl: _asNullableString(json['avatar_url']),
      content: json['content']?.toString() ?? '',
      messageType: json['message_type']?.toString() ?? 'TEXT',
      mediaUrls: rawMedia is List
          ? rawMedia
              .map((item) => item.toString())
              .where((url) => url.isNotEmpty)
              .toList(growable: false)
          : const <String>[],
      createdAt: _asDateTime(json['created_at']),
      revoked: json['revoked'] == true,
      edited: json['edited'] == true,
      replyToMessage:
          reply.isEmpty ? null : ReplyMessagePreview.fromJson(reply),
    );
  }

  ChatMessage copyWith({bool? revoked}) => ChatMessage(
        messageId: messageId,
        senderId: senderId,
        senderName: senderName,
        avatarUrl: avatarUrl,
        content: content,
        messageType: messageType,
        mediaUrls: mediaUrls,
        createdAt: createdAt,
        revoked: revoked ?? this.revoked,
        edited: edited,
        replyToMessage: replyToMessage,
      );

  @override
  List<Object?> get props => <Object?>[
        messageId,
        senderId,
        senderName,
        avatarUrl,
        content,
        messageType,
        mediaUrls,
        createdAt,
        revoked,
        edited,
        replyToMessage,
      ];
}

class MessagePage {
  const MessagePage({
    required this.conversationId,
    required this.conversationType,
    required this.messages,
    required this.hasNext,
    this.lastReadMessageId,
    this.nextAfter,
  });

  final int conversationId;
  final String conversationType;
  final List<ChatMessage> messages;
  final bool hasNext;
  final int? lastReadMessageId;
  final int? nextAfter;

  factory MessagePage.fromJson(Map<String, dynamic> json) {
    final rawMessages = json['messages'];
    final pagination = _asMap(json['pagination']);
    final after = _asInt(pagination['after']);
    final lastRead = _asInt(json['last_read_message_id']);
    return MessagePage(
      conversationId: _asInt(json['conversation_id']),
      conversationType: json['conversation_type']?.toString() ?? '',
      messages: rawMessages is List
          ? rawMessages
              .whereType<Map>()
              .map((item) => ChatMessage.fromJson(
                    Map<String, dynamic>.from(item),
                  ))
              .toList(growable: false)
          : const <ChatMessage>[],
      hasNext: pagination['has_next'] == true,
      lastReadMessageId: lastRead > 0 ? lastRead : null,
      nextAfter: after > 0 ? after : null,
    );
  }
}

class ChatPresence extends Equatable {
  const ChatPresence({
    required this.conversationId,
    required this.active,
    required this.observedAt,
  });

  final int conversationId;
  final bool active;
  final DateTime? observedAt;

  factory ChatPresence.fromJson(Map<String, dynamic> json) => ChatPresence(
        conversationId: _asInt(json['conversation_id']),
        active: json['active'] == true,
        observedAt: _asDateTime(json['observed_at']),
      );

  @override
  List<Object?> get props => <Object?>[conversationId, active, observedAt];
}

enum DeleteMessageScope { me, everyone }

extension DeleteMessageScopeJson on DeleteMessageScope {
  String get apiValue => this == DeleteMessageScope.me ? 'ME' : 'EVERYONE';
}

class SendChatMessageRequest {
  const SendChatMessageRequest({
    required this.conversationId,
    required this.content,
  });

  final int conversationId;
  final String content;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'conversation_id': conversationId,
        'content': content,
        'message_type': 'TEXT',
        'media_urls': <String>[],
        'reply_to_message_id': null,
      };
}

enum ChatRealtimeEventType {
  newMessage,
  messageRevoked,
  readReceipt,
  typing,
  unknown,
}

class ChatRealtimeEvent {
  const ChatRealtimeEvent({
    required this.type,
    required this.conversationId,
    this.messageId,
    this.userId,
    this.typing,
    this.message,
  });

  final ChatRealtimeEventType type;
  final int conversationId;
  final int? messageId;
  final int? userId;
  final bool? typing;
  final ChatMessage? message;

  factory ChatRealtimeEvent.fromJson(Map<String, dynamic> json) {
    final data = _asMap(json['data']);
    final payload = data.isEmpty ? json : data;
    final rawMessage = _asMap(payload['message']);
    final messageJson = rawMessage.isEmpty ? payload : rawMessage;
    final rawType = (json['event_type'] ??
            json['type'] ??
            payload['event_type'] ??
            payload['type'] ??
            '')
        .toString()
        .toUpperCase();
    final type = switch (rawType) {
      'NEW_MESSAGE' => ChatRealtimeEventType.newMessage,
      'MESSAGE_REVOKED' => ChatRealtimeEventType.messageRevoked,
      'READ_RECEIPT' || 'MESSAGE_READ' => ChatRealtimeEventType.readReceipt,
      'TYPING' || 'TYPING_STATUS' => ChatRealtimeEventType.typing,
      _ when messageJson.containsKey('sender_id') =>
        ChatRealtimeEventType.newMessage,
      _ => ChatRealtimeEventType.unknown,
    };
    final conversationId = _asInt(
      payload['conversation_id'] ?? json['conversation_id'],
    );
    final messageId = _asInt(
      payload['message_id'] ?? messageJson['message_id'],
    );
    final userId = _asInt(
      payload['user_id'] ?? payload['reader_id'] ?? payload['sender_id'],
    );
    return ChatRealtimeEvent(
      type: type,
      conversationId: conversationId,
      messageId: messageId > 0 ? messageId : null,
      userId: userId > 0 ? userId : null,
      typing: payload['typing'] as bool?,
      message: type == ChatRealtimeEventType.newMessage
          ? ChatMessage.fromJson(messageJson)
          : null,
    );
  }
}

enum ChatConnectionStatus { disconnected, connecting, connected }
