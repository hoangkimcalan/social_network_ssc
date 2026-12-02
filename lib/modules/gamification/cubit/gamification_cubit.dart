import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/constants/error_response.dart';
import '../../academic_management/model/academic_models.dart';
import '../../academic_management/repository/academic_repository.dart';
import '../../question_submission/model/submission_models.dart';
import '../../question_submission/repository/submission_repository.dart';
import '../model/gamification_models.dart';
import '../repository/gamification_repository.dart';
import 'gamification_state.dart';

class GamificationCubit extends Cubit<GamificationState> {
  GamificationCubit(
    this._repository,
    this._academicRepository,
    this._submissionRepository, {
    required this.role,
  }) : super(const GamificationState());

  final GamificationRepository _repository;
  final AcademicRepository _academicRepository;
  final SubmissionRepository _submissionRepository;
  final String role;

  Future<void> loadDashboard() async {
    emit(state.copyWith(
      status: GamificationStatus.loading,
      action: GamificationAction.refresh,
      actionStatus: GamificationActionStatus.loading,
      clearMessage: true,
      clearGame6: true,
      clearPredictionsAfter: true,
      clearLeaderboardAfter: true,
    ));
    try {
      final normalizedRole = role.toUpperCase();
      final isStudent = normalizedRole == 'STUDENT';
      final isAdmin = normalizedRole == 'ADMIN';
      final checkIn = isStudent ? await _repository.getCheckInStatus() : null;
      final predictions = isStudent
          ? await _repository.getMyPredictions()
          : const PredictionPage(items: <GamePrediction>[], hasNext: false);
      final leaderboard = await _repository.getLeaderboard();
      final subjects = isStudent || isAdmin
          ? await _academicRepository.getSubjects()
          : const <SubjectCatalogItem>[];
      final classes = isStudent
          ? await _repository.getGame1Classes()
          : const <PredictionCourseClass>[];
      final submissions = isStudent
          ? (await _submissionRepository.getMySubmissions(limit: 50)).items
          : const <SubmissionSummary>[];
      Game6Session? game6;
      if (isStudent) {
        try {
          game6 = await _repository.getActiveGame6();
        } on Object {
          game6 = null;
        }
      }
      emit(state.copyWith(
        status: GamificationStatus.success,
        actionStatus: GamificationActionStatus.success,
        checkInStatus: checkIn,
        classes: classes,
        predictions: predictions.items,
        predictionsHasNext: predictions.hasNext,
        predictionsAfter: predictions.after,
        leaderboard: leaderboard.entries,
        leaderboardHasNext: leaderboard.hasNext,
        leaderboardAfter: leaderboard.after,
        myRank: leaderboard.myRank,
        subjects: subjects,
        submissions: submissions,
        game6: game6,
      ));
    } on ApiException catch (error) {
      _failure(GamificationAction.refresh, error.message);
    } on Object {
      _failure(
        GamificationAction.refresh,
        'Không thể tải dữ liệu trò chơi. Vui lòng thử lại.',
      );
    }
  }

  Future<void> checkIn() async {
    if (role.toUpperCase() != 'STUDENT') return;
    if (state.checkInStatus?.hasCheckedInToday == true) return;
    await _runAction(GamificationAction.checkIn, () async {
      final result = await _repository.checkIn();
      emit(state.copyWith(
        action: GamificationAction.checkIn,
        actionStatus: GamificationActionStatus.success,
        checkInStatus: state.checkInStatus?.afterCheckIn(result),
        message: result.message.isEmpty
            ? 'Điểm danh thành công, nhận ${result.coinEarned} xu.'
            : result.message,
      ));
    });
  }

  Future<void> submitGame1({required int classId, required int count}) async {
    if (classId <= 0 || count < 1 || count > 1000000) {
      _validation('Vui lòng chọn lớp và nhập dự đoán từ 1 đến 1.000.000.');
      return;
    }
    await _runAction(GamificationAction.predictGame1, () async {
      final prediction = await _repository.submitGame1(
        Game1PredictionRequest(courseClassId: classId, count: count),
      );
      emit(state.copyWith(
        action: GamificationAction.predictGame1,
        actionStatus: GamificationActionStatus.success,
        predictions: <GamePrediction>[prediction, ...state.predictions],
        classes: state.classes
            .map((item) =>
                item.id == classId ? item.afterPrediction(count) : item)
            .toList(growable: false),
        message: 'Đã gửi dự đoán số người tham gia.',
      ));
    });
  }

  Future<void> submitGame2({
    required int sessionId,
    required int llmCount,
    required int humanCount,
  }) async {
    if (sessionId <= 0 || llmCount < 0 || humanCount < 0) {
      _validation('Vui lòng chọn phiên và nhập số lượng không âm.');
      return;
    }
    await _runAction(GamificationAction.predictGame2, () async {
      final prediction = await _repository.submitGame2(
        Game2PredictionRequest(
          sessionId: sessionId,
          llmCount: llmCount,
          humanCount: humanCount,
        ),
      );
      _predictionSuccess(
        GamificationAction.predictGame2,
        prediction,
        'Đã gửi dự đoán số câu được duyệt.',
      );
    });
  }

  Future<void> submitGame4(
      {required int subjectId, required int bankSize}) async {
    if (subjectId <= 0 || bankSize < 0) {
      _validation('Vui lòng chọn môn và nhập quy mô ngân hàng hợp lệ.');
      return;
    }
    await _runAction(GamificationAction.predictGame4, () async {
      final prediction = await _repository.submitGame4(
        Game4PredictionRequest(subjectId: subjectId, bankSize: bankSize),
      );
      _predictionSuccess(
        GamificationAction.predictGame4,
        prediction,
        'Đã gửi dự đoán quy mô ngân hàng câu hỏi.',
      );
    });
  }

  Future<void> submitGame6(List<int> questionIds) async {
    final session = state.game6;
    if (session == null || questionIds.isEmpty) {
      _validation('Hãy chọn ít nhất một câu hỏi do AI tạo.');
      return;
    }
    await _runAction(GamificationAction.submitGame6, () async {
      final prediction = await _repository.submitGame6(
        Game6SubmitRequest(sessionId: session.id, questionIds: questionIds),
      );
      _predictionSuccess(
        GamificationAction.submitGame6,
        prediction,
        'Đã nộp dự đoán Game 6. Mỗi phiên chỉ được trả lời một lần.',
      );
    });
  }

  Future<void> loadMorePredictions() async {
    if (!state.predictionsHasNext || _busy) return;
    await _runAction(GamificationAction.loadMorePredictions, () async {
      final page =
          await _repository.getMyPredictions(after: state.predictionsAfter);
      emit(state.copyWith(
        action: GamificationAction.loadMorePredictions,
        actionStatus: GamificationActionStatus.success,
        predictions: <GamePrediction>[
          ...state.predictions,
          ...page.items.where((item) =>
              state.predictions.every((current) => current.id != item.id)),
        ],
        predictionsHasNext: page.hasNext,
        predictionsAfter: page.after,
      ));
    });
  }

  Future<void> loadMoreLeaderboard() async {
    if (!state.leaderboardHasNext || _busy) return;
    await _runAction(GamificationAction.loadMoreLeaderboard, () async {
      final page =
          await _repository.getLeaderboard(after: state.leaderboardAfter);
      emit(state.copyWith(
        action: GamificationAction.loadMoreLeaderboard,
        actionStatus: GamificationActionStatus.success,
        leaderboard: <LeaderboardEntry>[
          ...state.leaderboard,
          ...page.entries.where((item) => state.leaderboard
              .every((current) => current.userId != item.userId)),
        ],
        leaderboardHasNext: page.hasNext,
        leaderboardAfter: page.after,
      ));
    });
  }

  Future<void> reviewError({
    required int questionId,
    required int ratingUserId,
    required bool confirmed,
    String? notes,
  }) async {
    if (questionId <= 0 || ratingUserId <= 0) {
      _validation('ID câu hỏi hoặc người báo lỗi không hợp lệ.');
      return;
    }
    await _runAction(GamificationAction.reviewError, () async {
      await _repository.reviewQuestionError(
        questionId: questionId,
        ratingUserId: ratingUserId,
        request: ReviewQuestionErrorRequest(confirmed: confirmed, notes: notes),
      );
      _success(
        GamificationAction.reviewError,
        confirmed ? 'Đã xác nhận báo lỗi.' : 'Đã từ chối báo lỗi.',
      );
    });
  }

  Future<void> rebuildLeaderboard(
      {String type = 'SEMESTER', int? subjectId}) async {
    if (type == 'SUBJECT' && (subjectId == null || subjectId <= 0)) {
      _validation('Vui lòng chọn môn học cần tái tạo bảng xếp hạng.');
      return;
    }
    await _runAction(GamificationAction.rebuildLeaderboard, () async {
      await _repository.rebuildLeaderboard(type: type, subjectId: subjectId);
      _success(
        GamificationAction.rebuildLeaderboard,
        'Đã yêu cầu tái tạo bảng xếp hạng.',
      );
    });
  }

  Future<void> finalizeSemester() async {
    await _runAction(GamificationAction.finalizeSemester, () async {
      await _repository.finalizeSemester();
      _success(
        GamificationAction.finalizeSemester,
        'Đã chốt sổ tổng kết học kỳ.',
      );
    });
  }

  bool get _busy => state.actionStatus == GamificationActionStatus.loading;

  Future<void> _runAction(
    GamificationAction action,
    Future<void> Function() operation,
  ) async {
    if (_busy) return;
    emit(state.copyWith(
      action: action,
      actionStatus: GamificationActionStatus.loading,
      clearMessage: true,
    ));
    try {
      await operation();
    } on ApiException catch (error) {
      _failure(action, error.message, keepContent: true);
    } on Object {
      _failure(action, 'Không thể thực hiện thao tác. Vui lòng thử lại.',
          keepContent: true);
    }
  }

  void _predictionSuccess(
    GamificationAction action,
    GamePrediction prediction,
    String message,
  ) {
    emit(state.copyWith(
      action: action,
      actionStatus: GamificationActionStatus.success,
      predictions: <GamePrediction>[prediction, ...state.predictions],
      message: message,
    ));
  }

  void _success(GamificationAction action, String message) =>
      emit(state.copyWith(
        action: action,
        actionStatus: GamificationActionStatus.success,
        message: message,
      ));

  void _validation(String message) => _failure(
        GamificationAction.none,
        message,
        keepContent: true,
      );

  void _failure(
    GamificationAction action,
    String message, {
    bool keepContent = false,
  }) =>
      emit(state.copyWith(
        status: keepContent ? state.status : GamificationStatus.failure,
        action: action,
        actionStatus: GamificationActionStatus.failure,
        message: message,
      ));

  void consumeAction() => emit(state.copyWith(
        action: GamificationAction.none,
        actionStatus: GamificationActionStatus.idle,
        clearMessage: true,
      ));
}
