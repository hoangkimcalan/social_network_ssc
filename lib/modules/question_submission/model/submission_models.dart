import 'package:equatable/equatable.dart';

class QuestionOptionInput extends Equatable {
  const QuestionOptionInput({
    required this.key,
    required this.text,
    required this.isCorrect,
  });

  final String key;
  final String text;
  final bool isCorrect;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'key': key,
        'text': text,
        'is_correct': isCorrect,
      };

  @override
  List<Object> get props => <Object>[key, text, isCorrect];
}

class ProposedQuestionInput extends Equatable {
  const ProposedQuestionInput({
    required this.content,
    required this.options,
    required this.llmGenerated,
    required this.confidence,
    this.explanation,
    this.difficulty = 'UNCLASSIFIED',
  });

  final String content;
  final List<QuestionOptionInput> options;
  final String? explanation;
  final String difficulty;
  final bool llmGenerated;
  final double confidence;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'content': content,
        'options': options.map((option) => option.toJson()).toList(),
        if (explanation?.isNotEmpty == true) 'explanation': explanation,
        'difficulty': difficulty,
        'llm_generated': llmGenerated,
        'confidence': confidence,
      };

  @override
  List<Object?> get props => <Object?>[
        content,
        options,
        explanation,
        difficulty,
        llmGenerated,
        confidence,
      ];
}

class ProposeSessionRequest extends Equatable {
  const ProposeSessionRequest({
    required this.title,
    required this.courseClassId,
    required this.questions,
    this.content,
    this.sourceUrl,
  });

  final String title;
  final int courseClassId;
  final String? content;
  final String? sourceUrl;
  final List<ProposedQuestionInput> questions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title,
        if (content?.isNotEmpty == true) 'content': content,
        if (sourceUrl?.isNotEmpty == true) 'source_url': sourceUrl,
        'course_class_id': courseClassId,
        'questions': questions.map((question) => question.toJson()).toList(),
      };

  @override
  List<Object?> get props => <Object?>[
        title,
        courseClassId,
        content,
        sourceUrl,
        questions,
      ];
}

class ProposeSessionResult extends Equatable {
  const ProposeSessionResult({
    required this.sessionId,
    required this.sessionCode,
    required this.questionCount,
    required this.status,
  });

  final int sessionId;
  final String sessionCode;
  final int questionCount;
  final String status;

  factory ProposeSessionResult.fromJson(Map<String, dynamic> json) {
    return ProposeSessionResult(
      sessionId: _asInt(json['session_id']),
      sessionCode: json['session_code']?.toString() ?? '',
      questionCount: _asInt(json['question_count']),
      status: json['status']?.toString() ?? 'PENDING',
    );
  }

  @override
  List<Object> get props => <Object>[
        sessionId,
        sessionCode,
        questionCount,
        status,
      ];
}

class SubmissionSummary extends Equatable {
  const SubmissionSummary({
    required this.sessionId,
    required this.title,
    required this.subjectName,
    required this.subjectCode,
    required this.status,
    required this.questionCount,
    required this.commentCount,
    required this.reactCount,
    this.sessionCode,
    this.createdAt,
  });

  final int sessionId;
  final String? sessionCode;
  final String title;
  final String subjectName;
  final String subjectCode;
  final String status;
  final int questionCount;
  final int commentCount;
  final int reactCount;
  final DateTime? createdAt;

  factory SubmissionSummary.fromJson(Map<String, dynamic> json) {
    return SubmissionSummary(
      sessionId: _asInt(json['session_id']),
      sessionCode: _asNullableString(json['session_code']),
      title: json['title']?.toString() ?? 'Phiên đề xuất',
      subjectName: json['subject_name']?.toString() ?? '',
      subjectCode: json['subject_code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      questionCount: _asInt(json['question_counts']),
      commentCount: _asInt(json['comment_count']),
      reactCount: _asInt(json['react_count']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionId,
        sessionCode,
        title,
        subjectName,
        subjectCode,
        status,
        questionCount,
        commentCount,
        reactCount,
        createdAt,
      ];
}

class SubmissionPage extends Equatable {
  const SubmissionPage({
    required this.items,
    required this.hasNext,
    this.after,
  });

  final List<SubmissionSummary> items;
  final int? after;
  final bool hasNext;

  factory SubmissionPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['contents'];
    final pagination = json['pagination'];
    return SubmissionPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map(
                (item) => SubmissionSummary.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const <SubmissionSummary>[],
      after: pagination is Map ? _asNullableInt(pagination['after']) : null,
      hasNext: pagination is Map && pagination['has_next'] == true,
    );
  }

  @override
  List<Object?> get props => <Object?>[items, after, hasNext];
}

class SubmissionQuestion extends Equatable {
  const SubmissionQuestion({
    required this.questionId,
    required this.content,
    required this.options,
    required this.status,
    required this.source,
    required this.confidence,
    this.explanation,
    this.rejectionReason,
  });

  final int questionId;
  final String content;
  final List<QuestionOptionInput> options;
  final String? explanation;
  final String status;
  final String source;
  final double confidence;
  final String? rejectionReason;

  factory SubmissionQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    return SubmissionQuestion(
      questionId: _asInt(json['question_id']),
      content: json['content']?.toString() ?? '',
      options: rawOptions is List
          ? rawOptions.whereType<Map>().map((raw) {
              final option = Map<String, dynamic>.from(raw);
              return QuestionOptionInput(
                key: option['key']?.toString() ?? '',
                text: option['text']?.toString() ?? '',
                isCorrect: option['is_correct'] == true,
              );
            }).toList()
          : const <QuestionOptionInput>[],
      explanation: _asNullableString(json['explanation']),
      status: json['status']?.toString() ?? 'PENDING',
      source: json['source']?.toString() ?? '',
      confidence: _asDouble(json['confidence_score']),
      rejectionReason: _asNullableString(json['rejection_reason']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        questionId,
        content,
        options,
        explanation,
        status,
        source,
        confidence,
        rejectionReason,
      ];
}

class SubmissionDetail extends Equatable {
  const SubmissionDetail({
    required this.sessionId,
    required this.title,
    required this.subjectName,
    required this.subjectCode,
    required this.status,
    required this.questions,
    required this.commentCount,
    required this.reactCount,
    this.content,
    this.createdAt,
  });

  final int sessionId;
  final String title;
  final String? content;
  final String subjectName;
  final String subjectCode;
  final String status;
  final int commentCount;
  final int reactCount;
  final DateTime? createdAt;
  final List<SubmissionQuestion> questions;

  factory SubmissionDetail.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['questions'];
    return SubmissionDetail(
      sessionId: _asInt(json['session_id']),
      title: json['title']?.toString() ?? 'Phiên đề xuất',
      content: _asNullableString(json['content']),
      subjectName: json['subject_name']?.toString() ?? '',
      subjectCode: json['subject_code']?.toString() ?? '',
      status: json['status']?.toString() ?? 'PENDING',
      commentCount: _asInt(json['comment_count']),
      reactCount: _asInt(json['react_count']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      questions: rawQuestions is List
          ? rawQuestions
              .whereType<Map>()
              .map(
                (item) => SubmissionQuestion.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const <SubmissionQuestion>[],
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionId,
        title,
        content,
        subjectName,
        subjectCode,
        status,
        commentCount,
        reactCount,
        createdAt,
        questions,
      ];
}

int _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _asNullableInt(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString());
}

double _asDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

String? _asNullableString(Object? value) {
  final parsed = value?.toString();
  return parsed?.isNotEmpty == true ? parsed : null;
}
