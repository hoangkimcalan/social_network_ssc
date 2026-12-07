import 'package:equatable/equatable.dart';

enum ReportTargetType { post, comment, user }

extension ReportTargetTypeX on ReportTargetType {
  String get apiValue => name.toUpperCase();

  static ReportTargetType? tryParse(String value) {
    final normalized = value.toUpperCase();
    for (final item in ReportTargetType.values) {
      if (item.apiValue == normalized) return item;
    }
    return null;
  }
}

enum ReportViolationType { harassment, hateStatement, spam, other }

extension ReportViolationTypeX on ReportViolationType {
  String get apiValue => switch (this) {
        ReportViolationType.harassment => 'HARASSMENT',
        ReportViolationType.hateStatement => 'HATE_STATEMENT',
        ReportViolationType.spam => 'SPAM',
        ReportViolationType.other => 'OTHER',
      };

  String get label => switch (this) {
        ReportViolationType.harassment => 'Quấy rối',
        ReportViolationType.hateStatement => 'Phát ngôn thù ghét',
        ReportViolationType.spam => 'Spam / nội dung rác',
        ReportViolationType.other => 'Lý do khác',
      };
}

class ReportResult extends Equatable {
  const ReportResult({
    required this.reportId,
    required this.status,
    required this.targetType,
    required this.targetId,
  });

  final int reportId;
  final String status;
  final String targetType;
  final int targetId;

  factory ReportResult.fromJson(Map<String, dynamic> json) => ReportResult(
        reportId: _asInt(json['report_id']),
        status: json['status']?.toString() ?? '',
        targetType: json['target_type']?.toString() ?? '',
        targetId: _asInt(json['target_id']),
      );

  @override
  List<Object?> get props => <Object?>[reportId, status, targetType, targetId];
}

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;
