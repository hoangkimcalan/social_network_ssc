import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/submission_models.dart';
import '../repository/submission_repository.dart';
import 'submission_state.dart';

class SubmissionCubit extends Cubit<SubmissionState> {
  SubmissionCubit(this._repository) : super(const SubmissionState());

  final SubmissionRepository _repository;

  Future<void> loadEnrolledCourseClasses() async {
    emit(
      state.copyWith(
        courseClassStatus: CourseClassStatus.loading,
        courseClasses: const <EnrolledCourseClass>[],
        clearSelectedCourseClassId: true,
        clearCourseClassMessage: true,
      ),
    );
    try {
      final courseClasses = await _repository.getMyEnrolledCourseClasses();
      final eligibleClasses = courseClasses
          .where((courseClass) => courseClass.canPropose)
          .toList(growable: false);
      emit(
        state.copyWith(
          courseClassStatus: eligibleClasses.isEmpty
              ? CourseClassStatus.empty
              : CourseClassStatus.success,
          courseClasses: eligibleClasses,
          selectedCourseClassId: eligibleClasses.length == 1
              ? eligibleClasses.single.courseClassId
              : null,
          clearSelectedCourseClassId: eligibleClasses.length != 1,
        ),
      );
    } on ApiException catch (error) {
      emit(
        state.copyWith(
          courseClassStatus: CourseClassStatus.failure,
          courseClassMessage: error.message,
        ),
      );
    } on Object {
      emit(
        state.copyWith(
          courseClassStatus: CourseClassStatus.failure,
          courseClassMessage: 'Không thể tải danh sách lớp học phần.',
        ),
      );
    }
  }

  void selectCourseClass(int? courseClassId) {
    if (courseClassId == null ||
        state.courseClasses.every(
          (courseClass) => courseClass.courseClassId != courseClassId,
        )) {
      emit(state.copyWith(clearSelectedCourseClassId: true));
      return;
    }
    emit(state.copyWith(selectedCourseClassId: courseClassId));
  }

  Future<void> loadSubmissions() async {
    emit(
      state.copyWith(
        status: SubmissionStatus.loading,
        action: SubmissionAction.loadList,
        actionStatus: SubmissionActionStatus.loading,
        items: const <SubmissionSummary>[],
        clearAfter: true,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getMySubmissions();
      emit(
        state.copyWith(
          status: page.items.isEmpty
              ? SubmissionStatus.empty
              : SubmissionStatus.success,
          action: SubmissionAction.loadList,
          actionStatus: SubmissionActionStatus.success,
          items: page.items,
          after: page.after,
          hasNext: page.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.loadList, error.message);
    } on Object {
      _emitFailure(
        SubmissionAction.loadList,
        'Không thể tải danh sách đề xuất.',
      );
    }
  }

  Future<void> loadMore() async {
    if (!state.hasNext ||
        state.actionStatus == SubmissionActionStatus.loading) {
      return;
    }
    emit(
      state.copyWith(
        action: SubmissionAction.loadMore,
        actionStatus: SubmissionActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      final page = await _repository.getMySubmissions(after: state.after);
      final merged = <SubmissionSummary>[
        ...state.items,
        ...page.items.where(
          (candidate) => state.items.every(
            (current) => current.sessionId != candidate.sessionId,
          ),
        ),
      ];
      emit(
        state.copyWith(
          status: SubmissionStatus.success,
          action: SubmissionAction.loadMore,
          actionStatus: SubmissionActionStatus.success,
          items: merged,
          after: page.after,
          hasNext: page.hasNext,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.loadMore, error.message, keepContent: true);
    } on Object {
      _emitFailure(
        SubmissionAction.loadMore,
        'Không thể tải thêm đề xuất.',
        keepContent: true,
      );
    }
  }

  Future<void> loadDetail(int sessionId) async {
    emit(
      state.copyWith(
        status: SubmissionStatus.loading,
        action: SubmissionAction.loadDetail,
        actionStatus: SubmissionActionStatus.loading,
        clearDetail: true,
        clearMessage: true,
      ),
    );
    try {
      final detail = await _repository.getMySubmissionDetail(sessionId);
      emit(
        state.copyWith(
          status: SubmissionStatus.success,
          action: SubmissionAction.loadDetail,
          actionStatus: SubmissionActionStatus.success,
          detail: detail,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.loadDetail, error.message);
    } on Object {
      _emitFailure(
        SubmissionAction.loadDetail,
        'Không thể tải chi tiết đề xuất.',
      );
    }
  }

  Future<void> proposeSession(ProposeSessionRequest request) async {
    emit(
      state.copyWith(
        action: SubmissionAction.propose,
        actionStatus: SubmissionActionStatus.loading,
        clearProposeResult: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.proposeSession(request);
      emit(
        state.copyWith(
          action: SubmissionAction.propose,
          actionStatus: SubmissionActionStatus.success,
          proposeResult: result,
          message: 'Đã gửi phiên đề xuất câu hỏi.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.propose, error.message, keepContent: true);
    } on Object {
      _emitFailure(
        SubmissionAction.propose,
        'Không thể gửi đề xuất câu hỏi.',
        keepContent: true,
      );
    }
  }

  Future<void> updateSubmission(
    int sessionId,
    UpdateSubmissionRequest request,
  ) async {
    emit(
      state.copyWith(
        action: SubmissionAction.update,
        actionStatus: SubmissionActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.updateMySubmission(sessionId, request);
      emit(
        state.copyWith(
          action: SubmissionAction.update,
          actionStatus: SubmissionActionStatus.success,
          message: 'Đã cập nhật phiên đề xuất.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.update, error.message, keepContent: true);
    } on Object {
      _emitFailure(
        SubmissionAction.update,
        'Không thể cập nhật phiên đề xuất.',
        keepContent: true,
      );
    }
  }

  Future<void> deleteSubmission(int sessionId) async {
    emit(
      state.copyWith(
        action: SubmissionAction.delete,
        actionStatus: SubmissionActionStatus.loading,
        clearMessage: true,
      ),
    );
    try {
      await _repository.deleteMySubmission(sessionId);
      emit(
        state.copyWith(
          action: SubmissionAction.delete,
          actionStatus: SubmissionActionStatus.success,
          clearDetail: true,
          message: 'Đã xóa phiên đề xuất.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.delete, error.message, keepContent: true);
    } on Object {
      _emitFailure(
        SubmissionAction.delete,
        'Không thể xóa phiên đề xuất.',
        keepContent: true,
      );
    }
  }

  Future<void> answerQuestion(
    int questionId,
    AnswerQuestionRequest request,
  ) async {
    if (request.selectedOptions.isEmpty) {
      _emitFailure(
        SubmissionAction.answer,
        'Vui lòng chọn ít nhất một đáp án.',
        keepContent: true,
      );
      return;
    }
    emit(
      state.copyWith(
        action: SubmissionAction.answer,
        actionStatus: SubmissionActionStatus.loading,
        activeQuestionId: questionId,
        clearAnswerResult: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.answerQuestion(questionId, request);
      emit(
        state.copyWith(
          action: SubmissionAction.answer,
          actionStatus: SubmissionActionStatus.success,
          activeQuestionId: questionId,
          answerResult: result,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.answer, error.message, keepContent: true);
    } on Object {
      _emitFailure(
        SubmissionAction.answer,
        'Không thể nộp câu trả lời.',
        keepContent: true,
      );
    }
  }

  Future<void> loadQuestionStatistics(int questionId) async {
    emit(
      state.copyWith(
        action: SubmissionAction.loadStatistics,
        actionStatus: SubmissionActionStatus.loading,
        activeQuestionId: questionId,
        clearStatistics: true,
        clearMessage: true,
      ),
    );
    try {
      final statistics = await _repository.getQuestionStatistics(questionId);
      emit(
        state.copyWith(
          action: SubmissionAction.loadStatistics,
          actionStatus: SubmissionActionStatus.success,
          activeQuestionId: questionId,
          statistics: statistics,
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(
        SubmissionAction.loadStatistics,
        error.message,
        keepContent: true,
      );
    } on Object {
      _emitFailure(
        SubmissionAction.loadStatistics,
        'Không thể tải thống kê câu hỏi.',
        keepContent: true,
      );
    }
  }

  Future<void> rateQuestion(
    int questionId,
    RateQuestionRequest request,
  ) async {
    if (request.rating < 0 || request.rating > 4) {
      _emitFailure(
        SubmissionAction.rate,
        'Điểm đánh giá phải nằm trong khoảng từ 0 đến 4.',
        keepContent: true,
      );
      return;
    }
    if ((request.comment?.length ?? 0) > 500) {
      _emitFailure(
        SubmissionAction.rate,
        'Nhận xét không được vượt quá 500 ký tự.',
        keepContent: true,
      );
      return;
    }

    emit(
      state.copyWith(
        action: SubmissionAction.rate,
        actionStatus: SubmissionActionStatus.loading,
        activeQuestionId: questionId,
        clearRateResult: true,
        clearMessage: true,
      ),
    );
    try {
      final result = await _repository.rateQuestion(questionId, request);
      emit(
        state.copyWith(
          action: SubmissionAction.rate,
          actionStatus: SubmissionActionStatus.success,
          activeQuestionId: questionId,
          rateResult: result,
          message: 'Đã gửi đánh giá câu hỏi.',
        ),
      );
    } on ApiException catch (error) {
      _emitFailure(SubmissionAction.rate, error.message, keepContent: true);
    } on Object {
      _emitFailure(
        SubmissionAction.rate,
        'Không thể gửi đánh giá câu hỏi.',
        keepContent: true,
      );
    }
  }

  void _emitFailure(
    SubmissionAction action,
    String message, {
    bool keepContent = false,
  }) {
    emit(
      state.copyWith(
        status: keepContent ? state.status : SubmissionStatus.failure,
        action: action,
        actionStatus: SubmissionActionStatus.failure,
        message: message,
      ),
    );
  }

  void consumeAction() {
    emit(
      state.copyWith(
        action: SubmissionAction.none,
        actionStatus: SubmissionActionStatus.idle,
        clearMessage: true,
        clearActiveQuestionId: true,
        clearAnswerResult: true,
        clearRateResult: true,
        clearStatistics: true,
      ),
    );
  }
}
