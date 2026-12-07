import 'package:equatable/equatable.dart';

enum ReportStatus { initial, submitting, success, failure }

class ReportState extends Equatable {
  const ReportState({
    this.status = ReportStatus.initial,
    this.evidenceName,
    this.message,
  });

  final ReportStatus status;
  final String? evidenceName;
  final String? message;

  ReportState copyWith({
    ReportStatus? status,
    String? evidenceName,
    bool clearEvidence = false,
    String? message,
    bool clearMessage = false,
  }) =>
      ReportState(
        status: status ?? this.status,
        evidenceName: clearEvidence ? null : evidenceName ?? this.evidenceName,
        message: clearMessage ? null : message ?? this.message,
      );

  @override
  List<Object?> get props => <Object?>[status, evidenceName, message];
}
