import 'package:equatable/equatable.dart';

class AiQuestionOption extends Equatable {
  const AiQuestionOption({
    required this.key,
    required this.text,
    required this.isCorrect,
    this.mediaUrl,
  });

  final String key;
  final String text;
  final bool isCorrect;
  final String? mediaUrl;

  factory AiQuestionOption.fromJson(Map<String, dynamic> json) {
    return AiQuestionOption(
      key: json['key']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      isCorrect: json['is_correct'] == true,
      mediaUrl: _nullableString(json['media_url']),
    );
  }

  @override
  List<Object?> get props => <Object?>[key, text, isCorrect, mediaUrl];
}

class AiViolation extends Equatable {
  const AiViolation({
    required this.type,
    required this.detail,
    required this.severity,
    this.nodeStatement,
  });

  final String type;
  final String detail;
  final String severity;
  final String? nodeStatement;

  factory AiViolation.fromJson(Map<String, dynamic> json) => AiViolation(
        type: json['type']?.toString() ?? 'UNKNOWN',
        detail: json['detail']?.toString() ?? '',
        severity: json['severity']?.toString() ?? 'UNKNOWN',
        nodeStatement: _nullableString(json['node_statement']),
      );

  @override
  List<Object?> get props => <Object?>[type, detail, severity, nodeStatement];
}

class AiRefineResult extends Equatable {
  const AiRefineResult({
    required this.editLogId,
    required this.content,
    required this.options,
    required this.isHallucinated,
    required this.confidenceScore,
    required this.violations,
    this.explanation,
    this.refusalReason,
    this.model,
  });

  final int editLogId;
  final String content;
  final List<AiQuestionOption> options;
  final String? explanation;
  final String? refusalReason;
  final bool isHallucinated;
  final double confidenceScore;
  final List<AiViolation> violations;
  final String? model;

  factory AiRefineResult.fromJson(Map<String, dynamic> json) {
    final suggested = _map(json['suggested_question']);
    final audit = _map(json['hallucination_audit']);
    final metadata = _map(json['ai_metadata']);
    return AiRefineResult(
      editLogId: _asInt(json['edit_log_id']),
      content: suggested['content']?.toString() ?? '',
      options: _listOfMaps(suggested['options'])
          .map(AiQuestionOption.fromJson)
          .toList(growable: false),
      explanation: _nullableString(suggested['explanation']),
      refusalReason: _nullableString(suggested['refusal_reason']),
      isHallucinated: audit['is_hallucinated'] == true,
      confidenceScore: _asDouble(audit['confidence_score']),
      violations: _listOfMaps(audit['violations'])
          .map(AiViolation.fromJson)
          .toList(growable: false),
      model: _nullableString(metadata['model']),
    );
  }

  bool get requiresAuditAcknowledgement =>
      isHallucinated || violations.isNotEmpty;

  @override
  List<Object?> get props => <Object?>[
        editLogId,
        content,
        options,
        explanation,
        refusalReason,
        isHallucinated,
        confidenceScore,
        violations,
        model,
      ];
}

class AiApplyResult extends Equatable {
  const AiApplyResult({
    required this.questionId,
    required this.status,
    required this.confidenceScore,
    required this.hallucination,
  });

  final int questionId;
  final String status;
  final double confidenceScore;
  final bool hallucination;

  factory AiApplyResult.fromJson(Map<String, dynamic> json) => AiApplyResult(
        questionId: _asInt(json['question_id']),
        status: json['status']?.toString() ?? '',
        confidenceScore: _asDouble(json['confidence_score']),
        hallucination: json['hallucination'] == true,
      );

  @override
  List<Object?> get props =>
      <Object?>[questionId, status, confidenceScore, hallucination];
}

class AiStreamUpdate {
  const AiStreamUpdate(
      {this.event, this.message, this.result, this.done = false});

  final String? event;
  final String? message;
  final AiRefineResult? result;
  final bool done;
}

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<Map<String, dynamic>> _listOfMaps(Object? value) => value is List
    ? value
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false)
    : const <Map<String, dynamic>>[];

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;

double _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

String? _nullableString(Object? value) {
  final parsed = value?.toString().trim() ?? '';
  return parsed.isEmpty ? null : parsed;
}
