import 'package:equatable/equatable.dart';

import '../model/ai_models.dart';

enum AiStatus { initial, loading, streaming, success, failure, applied }

class AiState extends Equatable {
  const AiState({
    this.status = AiStatus.initial,
    this.result,
    this.streamMessage = '',
    this.message,
  });

  final AiStatus status;
  final AiRefineResult? result;
  final String streamMessage;
  final String? message;

  AiState copyWith({
    AiStatus? status,
    AiRefineResult? result,
    String? streamMessage,
    String? message,
    bool clearMessage = false,
  }) =>
      AiState(
        status: status ?? this.status,
        result: result ?? this.result,
        streamMessage: streamMessage ?? this.streamMessage,
        message: clearMessage ? null : message ?? this.message,
      );

  @override
  List<Object?> get props => <Object?>[status, result, streamMessage, message];
}
