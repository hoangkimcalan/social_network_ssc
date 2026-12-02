import 'package:equatable/equatable.dart';

import '../../academic_management/model/academic_models.dart';
import '../../question_submission/model/submission_models.dart';
import '../model/gamification_models.dart';

enum GamificationStatus { initial, loading, success, failure }

enum GamificationAction {
  none,
  refresh,
  checkIn,
  predictGame1,
  predictGame2,
  predictGame4,
  submitGame6,
  loadMorePredictions,
  loadMoreLeaderboard,
  reviewError,
  rebuildLeaderboard,
  finalizeSemester,
}

enum GamificationActionStatus { idle, loading, success, failure }

class GamificationState extends Equatable {
  const GamificationState({
    this.status = GamificationStatus.initial,
    this.action = GamificationAction.none,
    this.actionStatus = GamificationActionStatus.idle,
    this.checkInStatus,
    this.classes = const <PredictionCourseClass>[],
    this.submissions = const <SubmissionSummary>[],
    this.subjects = const <SubjectCatalogItem>[],
    this.predictions = const <GamePrediction>[],
    this.predictionsHasNext = false,
    this.predictionsAfter,
    this.leaderboard = const <LeaderboardEntry>[],
    this.leaderboardHasNext = false,
    this.leaderboardAfter,
    this.myRank,
    this.game6,
    this.message,
  });

  final GamificationStatus status;
  final GamificationAction action;
  final GamificationActionStatus actionStatus;
  final CheckInStatus? checkInStatus;
  final List<PredictionCourseClass> classes;
  final List<SubmissionSummary> submissions;
  final List<SubjectCatalogItem> subjects;
  final List<GamePrediction> predictions;
  final bool predictionsHasNext;
  final int? predictionsAfter;
  final List<LeaderboardEntry> leaderboard;
  final bool leaderboardHasNext;
  final int? leaderboardAfter;
  final MyRank? myRank;
  final Game6Session? game6;
  final String? message;

  GamificationState copyWith({
    GamificationStatus? status,
    GamificationAction? action,
    GamificationActionStatus? actionStatus,
    CheckInStatus? checkInStatus,
    List<PredictionCourseClass>? classes,
    List<SubmissionSummary>? submissions,
    List<SubjectCatalogItem>? subjects,
    List<GamePrediction>? predictions,
    bool? predictionsHasNext,
    int? predictionsAfter,
    List<LeaderboardEntry>? leaderboard,
    bool? leaderboardHasNext,
    int? leaderboardAfter,
    MyRank? myRank,
    Game6Session? game6,
    String? message,
    bool clearMessage = false,
    bool clearGame6 = false,
    bool clearPredictionsAfter = false,
    bool clearLeaderboardAfter = false,
  }) =>
      GamificationState(
        status: status ?? this.status,
        action: action ?? this.action,
        actionStatus: actionStatus ?? this.actionStatus,
        checkInStatus: checkInStatus ?? this.checkInStatus,
        classes: classes ?? this.classes,
        submissions: submissions ?? this.submissions,
        subjects: subjects ?? this.subjects,
        predictions: predictions ?? this.predictions,
        predictionsHasNext: predictionsHasNext ?? this.predictionsHasNext,
        predictionsAfter: clearPredictionsAfter
            ? null
            : predictionsAfter ?? this.predictionsAfter,
        leaderboard: leaderboard ?? this.leaderboard,
        leaderboardHasNext: leaderboardHasNext ?? this.leaderboardHasNext,
        leaderboardAfter: clearLeaderboardAfter
            ? null
            : leaderboardAfter ?? this.leaderboardAfter,
        myRank: myRank ?? this.myRank,
        game6: clearGame6 ? null : game6 ?? this.game6,
        message: clearMessage ? null : message ?? this.message,
      );

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        actionStatus,
        checkInStatus,
        classes,
        submissions,
        subjects,
        predictions,
        predictionsHasNext,
        predictionsAfter,
        leaderboard,
        leaderboardHasNext,
        leaderboardAfter,
        myRank,
        game6,
        message,
      ];
}
