import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/question_review_models.dart';
import '../repository/question_review_repository.dart';
import 'question_review_state.dart';

class QuestionReviewCubit extends Cubit<QuestionReviewState> {
  QuestionReviewCubit(this._repository) : super(const QuestionReviewState());

  final QuestionReviewRepository _repository;

  Future<void> loadSessions() async {
    emit(
      state.copyWith(
        status: QuestionReviewStatus.loading,
        action: QuestionReviewAction.loadList,
        actionStatus: QuestionReviewActionStatus.loading,
        sessions: const <ReviewableSession>[],
        clearAfter: true,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getReviewableSessions();
      emit(
        state.copyWith(
          status: page.items.isEmpty
              ? QuestionReviewStatus.empty
              : QuestionReviewStatus.success,
          action: QuestionReviewAction.loadList,
          actionStatus: QuestionReviewActionStatus.success,
          sessions: page.items,
          after: page.after,
          hasNext: page.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(QuestionReviewAction.loadList, error.message);
    } on Object {
      _emitFailure(
        QuestionReviewAction.loadList,
        'Không thể tải danh sách phiên cần duyệt.',
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.actionStatus == QuestionReviewActionStatus.loading) {
      return;
    }
    emit(
      state.copyWith(
        action: QuestionReviewAction.loadMore,
        actionStatus: QuestionReviewActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getReviewableSessions(after: state.after);
      final merged = <ReviewableSession>[
        ...state.sessions,
        ...page.items.where(
          (candidate) => state.sessions.every(
            (current) => current.sessionId != candidate.sessionId,
          ),
        ),
      ];
      emit(
        state.copyWith(
          status: QuestionReviewStatus.success,
          action: QuestionReviewAction.loadMore,
          actionStatus: QuestionReviewActionStatus.success,
          sessions: merged,
          after: page.after,
          hasNext: page.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        QuestionReviewAction.loadMore,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        QuestionReviewAction.loadMore,
        'Không thể tải thêm phiên cần duyệt.',
        keepContent: true,
      );
    }
  }

  Future<void> loadDetail(int sessionId) async {
    emit(
      state.copyWith(
        status: QuestionReviewStatus.loading,
        action: QuestionReviewAction.loadDetail,
        actionStatus: QuestionReviewActionStatus.loading,
        clearDetail: true,
        clearSelection: true,
        clearMessage: true,
      ),
    );
    try {
      final detail = await _repository.getSessionDetail(sessionId);
      emit(
        state.copyWith(
          status: detail.questions.isEmpty
              ? QuestionReviewStatus.empty
              : QuestionReviewStatus.success,
          action: QuestionReviewAction.loadDetail,
          actionStatus: QuestionReviewActionStatus.success,
          detail: detail,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(QuestionReviewAction.loadDetail, error.message);
    } on Object {
      _emitFailure(
        QuestionReviewAction.loadDetail,
        'Không thể tải chi tiết phiên cần duyệt.',
      );
    }
  }

  void toggleQuestion(int questionId) {
    final selected = Set<int>.from(state.selectedQuestionIds);
    if (!selected.add(questionId)) {
      selected.remove(questionId);
    }
    emit(state.copyWith(selectedQuestionIds: selected));
  }

  void selectAll() {
    final questions = state.detail?.questions ?? const <ReviewQuestion>[];
    final allIds = questions.map((question) => question.questionId).toSet();
    emit(
      state.copyWith(
        selectedQuestionIds: state.selectedQuestionIds.length == allIds.length
            ? const <int>{}
            : allIds,
      ),
    );
  }

  Future<void> approveSelected(int sessionId) async {
    final ids = state.selectedQuestionIds.toList();
    if (ids.isEmpty) {
      _emitFailure(
        QuestionReviewAction.approve,
        'Vui lòng chọn ít nhất một câu hỏi.',
        keepContent: true,
      );
      return;
    }
    emit(
      state.copyWith(
        action: QuestionReviewAction.approve,
        actionStatus: QuestionReviewActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.approveQuestions(ids);
      final detail = await _repository.getSessionDetail(sessionId);
      emit(
        state.copyWith(
          status: QuestionReviewStatus.success,
          action: QuestionReviewAction.approve,
          actionStatus: QuestionReviewActionStatus.success,
          detail: detail,
          clearSelection: true,
          message: 'Đã ghi nhận quyết định phê duyệt.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        QuestionReviewAction.approve,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        QuestionReviewAction.approve,
        'Không thể phê duyệt câu hỏi.',
        keepContent: true,
      );
    }
  }

  Future<void> rejectSelected({
    required int sessionId,
    String? rejectionCode,
    String? reason,
  }) async {
    final ids = state.selectedQuestionIds.toList();
    if (ids.isEmpty) {
      _emitFailure(
        QuestionReviewAction.reject,
        'Vui lòng chọn ít nhất một câu hỏi.',
        keepContent: true,
      );
      return;
    }
    if ((reason?.length ?? 0) > 1000) {
      _emitFailure(
        QuestionReviewAction.reject,
        'Lý do từ chối không được vượt quá 1000 ký tự.',
        keepContent: true,
      );
      return;
    }
    emit(
      state.copyWith(
        action: QuestionReviewAction.reject,
        actionStatus: QuestionReviewActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.rejectQuestions(
        questionIds: ids,
        rejectionCode: rejectionCode,
        reason: reason,
      );
      final detail = await _repository.getSessionDetail(sessionId);
      emit(
        state.copyWith(
          status: QuestionReviewStatus.success,
          action: QuestionReviewAction.reject,
          actionStatus: QuestionReviewActionStatus.success,
          detail: detail,
          clearSelection: true,
          message: 'Đã ghi nhận quyết định từ chối.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        QuestionReviewAction.reject,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        QuestionReviewAction.reject,
        'Không thể từ chối câu hỏi.',
        keepContent: true,
      );
    }
  }

  Future<void> completeReview(int sessionId) async {
    emit(
      state.copyWith(
        action: QuestionReviewAction.complete,
        actionStatus: QuestionReviewActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.completeReview(sessionId);
      final detail = await _repository.getSessionDetail(sessionId);
      emit(
        state.copyWith(
          status: QuestionReviewStatus.success,
          action: QuestionReviewAction.complete,
          actionStatus: QuestionReviewActionStatus.success,
          detail: detail,
          clearSelection: true,
          message: 'Đã hoàn tất duyệt và chốt kết quả.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        QuestionReviewAction.complete,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        QuestionReviewAction.complete,
        'Không thể hoàn tất duyệt phiên đề xuất.',
        keepContent: true,
      );
    }
  }

  Future<void> updateQuestion({
    required int questionId,
    required EditReviewQuestionRequest request,
  }) async {
    final validationMessage = _validateEditRequest(request);
    if (validationMessage != null) {
      _emitFailure(
        QuestionReviewAction.updateQuestion,
        validationMessage,
        keepContent: true,
      );
      return;
    }
    emit(
      state.copyWith(
        action: QuestionReviewAction.updateQuestion,
        actionStatus: QuestionReviewActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.updateQuestion(questionId, request);
      emit(
        state.copyWith(
          action: QuestionReviewAction.updateQuestion,
          actionStatus: QuestionReviewActionStatus.success,
          message: 'Đã cập nhật câu hỏi.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        QuestionReviewAction.updateQuestion,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        QuestionReviewAction.updateQuestion,
        'Không thể cập nhật câu hỏi.',
        keepContent: true,
      );
    }
  }

  Future<void> retryDuplicateCheck({
    required int sessionId,
    required int questionId,
  }) async {
    emit(
      state.copyWith(
        action: QuestionReviewAction.retryDuplicateCheck,
        actionStatus: QuestionReviewActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.retryDuplicateCheck(questionId);
      final detail = await _repository.getSessionDetail(sessionId);
      emit(
        state.copyWith(
          status: QuestionReviewStatus.success,
          action: QuestionReviewAction.retryDuplicateCheck,
          actionStatus: QuestionReviewActionStatus.success,
          detail: detail,
          message: 'Đã đưa câu hỏi vào hàng chờ dò trùng lại.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        QuestionReviewAction.retryDuplicateCheck,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        QuestionReviewAction.retryDuplicateCheck,
        'Không thể yêu cầu dò trùng lại.',
        keepContent: true,
      );
    }
  }

  Future<void> loadDuplicateMatches({
    required int sessionId,
    required int questionId,
  }) async {
    emit(
      state.copyWith(
        status: QuestionReviewStatus.loading,
        action: QuestionReviewAction.loadDuplicateMatches,
        actionStatus: QuestionReviewActionStatus.loading,
        clearDuplicateMatches: true,
        clearMessage: true,
      ),
    );
    try {
      final matches = await _repository.getDuplicateMatches(
        sessionId: sessionId,
        questionId: questionId,
      );
      emit(
        state.copyWith(
          status: matches.isEmpty
              ? QuestionReviewStatus.empty
              : QuestionReviewStatus.success,
          action: QuestionReviewAction.loadDuplicateMatches,
          actionStatus: QuestionReviewActionStatus.success,
          duplicateMatches: matches,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(QuestionReviewAction.loadDuplicateMatches, error.message);
    } on Object {
      _emitFailure(
        QuestionReviewAction.loadDuplicateMatches,
        'Không thể tải kết quả dò trùng.',
      );
    }
  }

  String? _validateEditRequest(EditReviewQuestionRequest request) {
    if (request.content.trim().isEmpty) {
      return 'Nội dung câu hỏi không được để trống.';
    }
    if (request.options.length < 2) {
      return 'Câu hỏi phải có ít nhất hai phương án.';
    }
    if (request.options.any(
      (option) => option.key.trim().isEmpty || option.text.trim().isEmpty,
    )) {
      return 'Ký hiệu và nội dung phương án không được để trống.';
    }
    final keys = request.options.map((option) => option.key.trim()).toSet();
    if (keys.length != request.options.length) {
      return 'Ký hiệu các phương án không được trùng nhau.';
    }
    if (request.options.where((option) => option.isCorrect).length != 1) {
      return 'Phải chọn đúng một đáp án chính xác.';
    }
    const difficulties = <String>{
      'UNCLASSIFIED',
      'EASY',
      'MEDIUM',
      'HARD',
    };
    if (!difficulties.contains(request.difficulty)) {
      return 'Độ khó không hợp lệ.';
    }
    return null;
  }

  void consumeAction() {
    emit(
      state.copyWith(
        action: QuestionReviewAction.none,
        actionStatus: QuestionReviewActionStatus.idle,
        clearMessage: true,
      ),
    );
  }

  void _emitFailure(
    QuestionReviewAction action,
    String message, {
    bool keepContent = false,
  }) {
    emit(
      state.copyWith(
        status: keepContent ? state.status : QuestionReviewStatus.failure,
        action: action,
        actionStatus: QuestionReviewActionStatus.failure,
        message: message,
      ),
    );
  }
}
