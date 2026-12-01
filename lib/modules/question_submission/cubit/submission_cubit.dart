import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../model/submission_models.dart';
import '../repository/submission_repository.dart';
import 'submission_state.dart';

class SubmissionCubit extends Cubit<SubmissionState> {
  SubmissionCubit(this._repository) : super(const SubmissionState());

  final SubmissionRepository _repository;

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
      ),
    );
  }
}
