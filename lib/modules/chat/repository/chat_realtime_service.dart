import 'dart:async';
import 'dart:convert';

import 'package:stomp_dart_client/stomp_dart_client.dart';

import '../../../core/constants/api_paths.dart';
import '../../../core/utilities/token_storage.dart';
import '../model/chat_models.dart';

class ChatRealtimeService {
  ChatRealtimeService(this._tokenStorage);

  static const String _messageQueue = '/user/queue/messages';
  static const String _sendDestination = '/app/chat.send';
  static const String _readDestination = '/app/chat.read';
  static const String _typingDestination = '/app/chat.typing';

  final TokenStorage _tokenStorage;
  final StreamController<ChatRealtimeEvent> _eventController =
      StreamController<ChatRealtimeEvent>.broadcast();
  final StreamController<ChatConnectionStatus> _statusController =
      StreamController<ChatConnectionStatus>.broadcast();

  StompClient? _client;
  StompUnsubscribe? _unsubscribe;
  bool _connected = false;
  bool _connecting = false;

  Stream<ChatRealtimeEvent> get events => _eventController.stream;
  Stream<ChatConnectionStatus> get statuses => _statusController.stream;
  bool get isConnected => _connected;

  Future<void> connect() async {
    if (_connected || _connecting || _client != null) return;
    final token = await _tokenStorage.readAccessToken();
    if (token?.isNotEmpty != true) {
      _emitStatus(ChatConnectionStatus.disconnected);
      return;
    }
    _connecting = true;
    _emitStatus(ChatConnectionStatus.connecting);
    _client = StompClient(
      config: StompConfig.sockJS(
        url: ApiPaths.realtimeUrl,
        reconnectDelay: const Duration(seconds: 5),
        heartbeatIncoming: const Duration(seconds: 10),
        heartbeatOutgoing: const Duration(seconds: 10),
        connectionTimeout: const Duration(seconds: 15),
        stompConnectHeaders: <String, String>{
          'Authorization': 'Bearer $token',
        },
        onConnect: _onConnect,
        onDisconnect: (_) => _onDisconnected(),
        onWebSocketDone: _onDisconnected,
        onWebSocketError: (_) => _onDisconnected(),
        onStompError: (_) => _onDisconnected(),
      ),
    )..activate();
  }

  void sendText(SendChatMessageRequest request) {
    _send(_sendDestination, request.toJson());
  }

  void markRead({required int conversationId, required int messageId}) {
    _send(_readDestination, <String, dynamic>{
      'conversation_id': conversationId,
      'message_id': messageId,
    });
  }

  void setTyping({required int conversationId, required bool typing}) {
    _send(_typingDestination, <String, dynamic>{
      'conversation_id': conversationId,
      'typing': typing,
    });
  }

  void _send(String destination, Map<String, dynamic> body) {
    if (!_connected || _client == null) {
      throw StateError('Kết nối trò chuyện chưa sẵn sàng.');
    }
    _client!.send(
      destination: destination,
      body: jsonEncode(body),
      headers: const <String, String>{'content-type': 'application/json'},
    );
  }

  void _onConnect(StompFrame frame) {
    _connecting = false;
    _connected = true;
    _emitStatus(ChatConnectionStatus.connected);
    _unsubscribe?.call();
    _unsubscribe = _client?.subscribe(
      destination: _messageQueue,
      callback: _onFrame,
      headers: const <String, String>{'ack': 'auto'},
    );
  }

  void _onFrame(StompFrame frame) {
    final body = frame.body ??
        (frame.binaryBody == null ? null : utf8.decode(frame.binaryBody!));
    if (body == null || body.isEmpty) return;
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && !_eventController.isClosed) {
        _eventController.add(ChatRealtimeEvent.fromJson(
          Map<String, dynamic>.from(decoded),
        ));
      }
    } on FormatException {
      // Ignore malformed realtime frames; REST remains the source of truth.
    }
  }

  void _onDisconnected() {
    _connecting = false;
    _connected = false;
    _emitStatus(ChatConnectionStatus.disconnected);
  }

  void _emitStatus(ChatConnectionStatus status) {
    if (!_statusController.isClosed) _statusController.add(status);
  }

  Future<void> close() async {
    _unsubscribe?.call();
    _unsubscribe = null;
    _client?.deactivate();
    _client = null;
    _connected = false;
    _connecting = false;
    await Future.wait<void>(<Future<void>>[
      _eventController.close(),
      _statusController.close(),
    ]);
  }
}
