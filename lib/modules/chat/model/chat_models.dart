import 'package:equatable/equatable.dart';

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

int _firstPositiveInt(Iterable<Object?> values) {
  for (final value in values) {
    final parsed = _asInt(value);
    if (parsed > 0) return parsed;
  }
  return 0;
}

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
    this.senderId = 0,
    this.createdAt,
  });

  final int messageId;
  final int senderId;
  final String content;
  final String messageType;
  final bool revoked;
  final DateTime? createdAt;

  factory ChatLastMessage.fromJson(Map<String, dynamic> json) =>
      ChatLastMessage(
        messageId: _asInt(json['message_id']),
        senderId: _asInt(json['sender_id'] ?? json['senderId']),
        content: json['content']?.toString() ?? '',
        messageType: json['message_type']?.toString() ?? 'TEXT',
        revoked: json['revoked'] == true,
        createdAt: _asDateTime(json['created_at']),
      );

  factory ChatLastMessage.fromMessage(ChatMessage message) => ChatLastMessage(
        messageId: message.messageId,
        senderId: message.senderId,
        content: message.content,
        messageType: message.messageType,
        revoked: message.revoked,
        createdAt: message.createdAt,
      );

  ChatLastMessage copyWith({int? senderId}) => ChatLastMessage(
        messageId: messageId,
        senderId: senderId ?? this.senderId,
        content: content,
        messageType: messageType,
        revoked: revoked,
        createdAt: createdAt,
      );

  String get preview {
    if (revoked) return 'Tin nhắn đã được thu hồi';
    if (messageType == 'IMAGE') return 'Đã gửi một ảnh';
    if (messageType == 'VIDEO') return 'Đã gửi một video';
    if (messageType == 'GIF') return 'Đã gửi một ảnh động';
    return content;
  }

  String previewFor(int currentUserId) {
    final value = preview;
    return senderId > 0 && senderId == currentUserId ? 'Bạn: $value' : value;
  }

  @override
  List<Object?> get props => <Object?>[
        messageId,
        senderId,
        content,
        messageType,
        revoked,
        createdAt,
      ];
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

  ChatConversation copyWith({
    ChatLastMessage? lastMessage,
    int? unreadCount,
    DateTime? updatedAt,
  }) =>
      ChatConversation(
        conversationId: conversationId,
        type: type,
        displayName: displayName,
        displayAvatarUrl: displayAvatarUrl,
        lastMessage: lastMessage ?? this.lastMessage,
        unreadCount: unreadCount ?? this.unreadCount,
        memberCount: memberCount,
        muted: muted,
        updatedAt: updatedAt ?? this.updatedAt,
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

class ChatUserSearchResult extends Equatable {
  const ChatUserSearchResult({
    required this.userId,
    required this.fullName,
    required this.role,
    this.email,
    this.studentLecturerCode,
    this.avatarUrl,
  });

  final int userId;
  final String fullName;
  final String role;
  final String? email;
  final String? studentLecturerCode;
  final String? avatarUrl;

  factory ChatUserSearchResult.fromJson(Map<String, dynamic> json) =>
      ChatUserSearchResult(
        userId: _asInt(json['user_id']),
        fullName: json['full_name']?.toString().trim().isNotEmpty == true
            ? json['full_name'].toString().trim()
            : 'Người dùng',
        role: json['role']?.toString().toUpperCase() ?? '',
        email: _asNullableString(json['email']),
        studentLecturerCode: _asNullableString(json['student_lecturer_code']),
        avatarUrl: _asNullableString(json['avatar_url']),
      );

  String get roleLabel => switch (role) {
        'STUDENT' => 'Sinh viên',
        'LECTURER' => 'Giảng viên',
        'ADMIN' => 'Quản trị viên',
        _ => 'Người dùng',
      };

  @override
  List<Object?> get props => <Object?>[
        userId,
        fullName,
        role,
        email,
        studentLecturerCode,
        avatarUrl,
      ];
}

class ChatUserSearchPage {
  const ChatUserSearchPage({
    required this.items,
    required this.hasNext,
    this.nextAfter,
  });

  final List<ChatUserSearchResult> items;
  final bool hasNext;
  final int? nextAfter;

  factory ChatUserSearchPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final pagination = _asMap(json['pagination']);
    final after = _asInt(pagination['after']);
    return ChatUserSearchPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where((item) => item['type']?.toString().toUpperCase() == 'USER')
              .map((item) => _asMap(item['user']))
              .where((user) => user.isNotEmpty)
              .map(ChatUserSearchResult.fromJson)
              .where((user) => user.userId > 0)
              .toList(growable: false)
          : const <ChatUserSearchResult>[],
      hasNext: pagination['has_next'] == true,
      nextAfter: after > 0 ? after : null,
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

  ConversationMember? memberById(int userId) {
    for (final member in members) {
      if (member.userId == userId) return member;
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
    final sender = _asMap(json['sender']);
    return ChatMessage(
      messageId: _asInt(json['message_id'] ?? json['messageId'] ?? json['id']),
      senderId: _asInt(
        json['sender_id'] ??
            json['senderId'] ??
            json['user_id'] ??
            sender['user_id'] ??
            sender['id'],
      ),
      senderName: (json['sender_name'] ??
                  json['senderName'] ??
                  sender['full_name'] ??
                  sender['name'])
              ?.toString() ??
          '',
      avatarUrl: _asNullableString(
        json['avatar_url'] ?? json['avatarUrl'] ?? sender['avatar_url'],
      ),
      content: json['content']?.toString() ?? '',
      messageType:
          (json['message_type'] ?? json['messageType'])?.toString() ?? 'TEXT',
      mediaUrls: rawMedia is List
          ? rawMedia
              .map((item) => item.toString())
              .where((url) => url.isNotEmpty)
              .toList(growable: false)
          : const <String>[],
      createdAt: _asDateTime(json['created_at'] ?? json['createdAt']),
      revoked: json['revoked'] == true,
      edited: json['edited'] == true,
      replyToMessage:
          reply.isEmpty ? null : ReplyMessagePreview.fromJson(reply),
    );
  }

  ChatMessage copyWith({int? senderId, bool? revoked}) => ChatMessage(
        messageId: messageId,
        senderId: senderId ?? this.senderId,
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
    this.messageType = 'TEXT',
    this.mediaUrls = const <String>[],
  });

  final int conversationId;
  final String content;
  final String messageType;
  final List<String> mediaUrls;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'conversation_id': conversationId,
        'content': content,
        'message_type': messageType,
        'media_urls': mediaUrls,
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
    final messageSender = _asMap(messageJson['sender']);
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
      _
          when messageJson.containsKey('sender_id') ||
              messageJson.containsKey('senderId') ||
              messageSender.isNotEmpty =>
        ChatRealtimeEventType.newMessage,
      _ => ChatRealtimeEventType.unknown,
    };
    final conversationId = _firstPositiveInt(<Object?>[
      messageJson['conversation_id'],
      messageJson['conversationId'],
      payload['conversation_id'],
      payload['conversationId'],
      json['conversation_id'],
      json['conversationId'],
    ]);
    final messageId = _firstPositiveInt(<Object?>[
      messageJson['message_id'],
      messageJson['messageId'],
      messageJson['id'],
      payload['message_id'],
      payload['messageId'],
    ]);
    final messageSenderId = _firstPositiveInt(<Object?>[
      messageJson['sender_id'],
      messageJson['senderId'],
      messageJson['user_id'],
      messageSender['user_id'],
      messageSender['userId'],
      messageSender['id'],
    ]);
    final broadcastSenderId = _firstPositiveInt(<Object?>[
      payload['sender_id'],
      payload['senderId'],
      json['sender_id'],
      json['senderId'],
    ]);
    final userId = switch (type) {
      ChatRealtimeEventType.newMessage => _firstPositiveInt(<Object?>[
          messageSenderId,
          broadcastSenderId,
          payload['user_id'],
          payload['userId'],
          json['user_id'],
          json['userId'],
        ]),
      ChatRealtimeEventType.readReceipt => _firstPositiveInt(<Object?>[
          payload['reader_id'],
          payload['readerId'],
          payload['user_id'],
          payload['userId'],
          json['reader_id'],
          json['readerId'],
        ]),
      _ => _firstPositiveInt(<Object?>[
          payload['user_id'],
          payload['userId'],
          broadcastSenderId,
          json['user_id'],
          json['userId'],
        ]),
    };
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
