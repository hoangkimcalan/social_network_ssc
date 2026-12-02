import 'package:equatable/equatable.dart';

import '../model/question_interaction_models.dart';

enum QuestionInteractionStatus { initial, loading, success, empty, failure }

enum QuestionInteractionAction {
  none,
  loadCatalog,
  loadMore,
  loadSession,
  answer,
  rate,
  report,
  statistics,
  ratings,
}

enum QuestionInteractionActionStatus { idle, loading, success, failure }

class QuestionInteractionState extends Equatable {
  const QuestionInteractionState({
    this.status = QuestionInteractionStatus.initial,
    this.action = QuestionInteractionAction.none,
    this.actionStatus = QuestionInteractionActionStatus.idle,
    this.catalog = const <PracticeSet>[],
    this.hasNext = false,
    this.after,
    this.query = '',
    this.session,
    this.selectedOptions = const <int, Set<String>>{},
    this.activeQuestionId,
    this.answerResult,
    this.rateResult,
    this.statistics,
    this.ratings,
    this.message,
  });

  final QuestionInteractionStatus status;
  final QuestionInteractionAction action;
  final QuestionInteractionActionStatus actionStatus;
  final List<PracticeSet> catalog;
  final bool hasNext;
  final int? after;
  final String query;
  final PracticeSession? session;
  final Map<int, Set<String>> selectedOptions;
  final int? activeQuestionId;
  final AnswerQuestionResult? answerResult;
  final RateQuestionResult? rateResult;
  final QuestionStatistics? statistics;
  final QuestionRatingPage? ratings;
  final String? message;

  QuestionInteractionState copyWith({
    QuestionInteractionStatus? status,
    QuestionInteractionAction? action,
    QuestionInteractionActionStatus? actionStatus,
    List<PracticeSet>? catalog,
    bool? hasNext,
    int? after,
    String? query,
    PracticeSession? session,
    Map<int, Set<String>>? selectedOptions,
    int? activeQuestionId,
    AnswerQuestionResult? answerResult,
    RateQuestionResult? rateResult,
    QuestionStatistics? statistics,
    QuestionRatingPage? ratings,
    String? message,
    bool clearAfter = false,
    bool clearSession = false,
    bool clearActiveQuestionId = false,
    bool clearAnswerResult = false,
    bool clearRateResult = false,
    bool clearStatistics = false,
    bool clearRatings = false,
    bool clearMessage = false,
  }) {
    return QuestionInteractionState(
      status: status ?? this.status,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      catalog: catalog ?? this.catalog,
      hasNext: hasNext ?? this.hasNext,
      after: clearAfter ? null : after ?? this.after,
      query: query ?? this.query,
      session: clearSession ? null : session ?? this.session,
      selectedOptions: selectedOptions ?? this.selectedOptions,
      activeQuestionId: clearActiveQuestionId
          ? null
          : activeQuestionId ?? this.activeQuestionId,
      answerResult:
          clearAnswerResult ? null : answerResult ?? this.answerResult,
      rateResult: clearRateResult ? null : rateResult ?? this.rateResult,
      statistics: clearStatistics ? null : statistics ?? this.statistics,
      ratings: clearRatings ? null : ratings ?? this.ratings,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        actionStatus,
        catalog,
        hasNext,
        after,
        query,
        session,
        selectedOptions,
        activeQuestionId,
        answerResult,
        rateResult,
        statistics,
        ratings,
        message,
      ];
}
