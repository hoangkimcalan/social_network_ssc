import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../repository/ai_repository.dart';
import 'ai_state.dart';

class AiCubit extends Cubit<AiState> {
  AiCubit(this._repository) : super(const AiState());

  final AiRepository _repository;

  Future<void> refine({
    required int questionId,
    required String prompt,
    bool stream = false,
  }) async {
    final normalized = prompt.trim();
    if (normalized.length > 1000) {
      emit(state.copyWith(
        status: AiStatus.failure,
        message: 'Yêu cầu không được vượt quá 1000 ký tự.',
      ));
      return;
    }
    final previousEditLogId = state.result?.editLogId;
    emit(AiState(status: stream ? AiStatus.streaming : AiStatus.loading));
    try {
      if (!stream) {
        final result = await _repository.refineQuestion(
          questionId: questionId,
          prompt: normalized,
          previousEditLogId: previousEditLogId,
        );
        emit(AiState(status: AiStatus.success, result: result));
        return;
      }
      var progress = '';
      await for (final update in _repository.refineQuestionStream(
        questionId: questionId,
        prompt: normalized,
        previousEditLogId: previousEditLogId,
      )) {
        if (update.result != null) {
          emit(AiState(status: AiStatus.success, result: update.result));
        } else if (update.message?.isNotEmpty == true) {
          progress = update.message!;
          emit(AiState(status: AiStatus.streaming, streamMessage: progress));
        }
      }
      if (state.status == AiStatus.streaming) {
        emit(state.copyWith(
          status: AiStatus.failure,
          message: 'Luồng AI kết thúc nhưng chưa trả về bản đề xuất.',
        ));
      }
    } on ApiException catch (error) {
      emit(state.copyWith(status: AiStatus.failure, message: error.message));
    } on Object {
      emit(state.copyWith(
        status: AiStatus.failure,
        message: 'Không thể tinh chỉnh câu hỏi bằng AI.',
      ));
    }
  }

  Future<void> apply({
    required int questionId,
    required bool approve,
    required bool auditAcknowledged,
  }) async {
    final result = state.result;
    if (result == null || result.editLogId <= 0) return;
    emit(state.copyWith(status: AiStatus.loading, clearMessage: true));
    try {
      await _repository.applyResult(
        questionId: questionId,
        editLogId: result.editLogId,
        approve: approve,
        auditAcknowledged: auditAcknowledged,
      );
      emit(state.copyWith(
        status: AiStatus.applied,
        message: approve
            ? 'Đã áp dụng bản tinh chỉnh của AI.'
            : 'Đã loại bỏ bản tinh chỉnh của AI.',
      ));
    } on ApiException catch (error) {
      emit(state.copyWith(status: AiStatus.failure, message: error.message));
    } on Object {
      emit(state.copyWith(
        status: AiStatus.failure,
        message: 'Không thể xử lý bản tinh chỉnh của AI.',
      ));
    }
  }
}
