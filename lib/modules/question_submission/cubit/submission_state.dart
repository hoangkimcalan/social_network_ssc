import 'package:equatable/equatable.dart';

import '../model/submission_models.dart';

enum SubmissionStatus { initial, loading, success, empty, failure }

enum SubmissionAction { none, loadList, loadMore, loadDetail, propose }

enum SubmissionActionStatus { idle, loading, success, failure }

class SubmissionState extends Equatable {
  const SubmissionState({
    this.status = SubmissionStatus.initial,
    this.action = SubmissionAction.none,
    this.actionStatus = SubmissionActionStatus.idle,
    this.items = const <SubmissionSummary>[],
    this.hasNext = false,
    this.after,
    this.detail,
    this.proposeResult,
    this.message,
  });

  final SubmissionStatus status;
  final SubmissionAction action;
  final SubmissionActionStatus actionStatus;
  final List<SubmissionSummary> items;
  final bool hasNext;
  final int? after;
  final SubmissionDetail? detail;
  final ProposeSessionResult? proposeResult;
  final String? message;

  SubmissionState copyWith({
    SubmissionStatus? status,
    SubmissionAction? action,
    SubmissionActionStatus? actionStatus,
    List<SubmissionSummary>? items,
    bool? hasNext,
    int? after,
    SubmissionDetail? detail,
    ProposeSessionResult? proposeResult,
    String? message,
    bool clearAfter = false,
    bool clearDetail = false,
    bool clearProposeResult = false,
    bool clearMessage = false,
  }) {
    return SubmissionState(
      status: status ?? this.status,
      action: action ?? this.action,
      actionStatus: actionStatus ?? this.actionStatus,
      items: items ?? this.items,
      hasNext: hasNext ?? this.hasNext,
      after: clearAfter ? null : after ?? this.after,
      detail: clearDetail ? null : detail ?? this.detail,
      proposeResult:
          clearProposeResult ? null : proposeResult ?? this.proposeResult,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        actionStatus,
        items,
        hasNext,
        after,
        detail,
        proposeResult,
        message,
      ];
}
