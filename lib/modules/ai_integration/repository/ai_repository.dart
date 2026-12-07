import 'dart:convert';

import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/ai_models.dart';

class AiRepository {
  const AiRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<AiRefineResult> refineQuestion({
    required int questionId,
    required String prompt,
    int? previousEditLogId,
    String? chatSessionId,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.aiRefineQuestion(questionId),
      data: _refineBody(prompt, previousEditLogId, chatSessionId),
    );
    return AiRefineResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Stream<AiStreamUpdate> refineQuestionStream({
    required int questionId,
    required String prompt,
    int? previousEditLogId,
    String? chatSessionId,
  }) async* {
    String? event;
    await for (final rawLine in _apiClient.postEventStream(
      ApiPaths.aiRefineQuestionStream(questionId),
      data: _refineBody(prompt, previousEditLogId, chatSessionId),
    )) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('event:')) {
        event = line.substring(6).trim();
        continue;
      }
      if (!line.startsWith('data:')) continue;
      final payload = line.substring(5).trim();
      if (payload == '[DONE]') {
        yield AiStreamUpdate(event: event, done: true);
        continue;
      }
      try {
        final decoded = jsonDecode(payload);
        if (decoded is! Map) {
          yield AiStreamUpdate(event: event, message: payload);
          continue;
        }
        final map = Map<String, dynamic>.from(decoded);
        final rawData = map['data'];
        final data = rawData is Map ? Map<String, dynamic>.from(rawData) : map;
        if (data.containsKey('edit_log_id')) {
          yield AiStreamUpdate(
            event: event,
            result: AiRefineResult.fromJson(data),
          );
        } else {
          yield AiStreamUpdate(
            event: event,
            message: data['message']?.toString() ??
                data['content']?.toString() ??
                payload,
          );
        }
      } on FormatException {
        yield AiStreamUpdate(event: event, message: payload);
      }
    }
  }

  Future<AiApplyResult> applyResult({
    required int questionId,
    required int editLogId,
    required bool approve,
    bool auditAcknowledged = false,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.aiApplyQuestion(questionId),
      data: <String, dynamic>{
        'edit_log_id': editLogId,
        'approve': approve,
        'audit_acknowledged': auditAcknowledged,
      },
    );
    return AiApplyResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Map<String, dynamic> _refineBody(
    String prompt,
    int? previousEditLogId,
    String? chatSessionId,
  ) =>
      <String, dynamic>{
        'prompt': prompt.trim(),
        if (previousEditLogId != null)
          'previous_edit_log_id': previousEditLogId,
        if (chatSessionId?.trim().isNotEmpty == true)
          'chat_session_id': chatSessionId!.trim(),
      };
}
