import 'package:equatable/equatable.dart';

class EnrolledCourseClass extends Equatable {
  const EnrolledCourseClass({
    required this.courseClassId,
    required this.classCode,
    required this.subjectId,
    required this.subjectCode,
    required this.subjectName,
    required this.semesterId,
    required this.semesterName,
    required this.activeSemester,
    required this.canPropose,
  });

  final int courseClassId;
  final String classCode;
  final int subjectId;
  final String subjectCode;
  final String subjectName;
  final int semesterId;
  final String semesterName;
  final bool activeSemester;
  final bool canPropose;

  factory EnrolledCourseClass.fromJson(Map<String, dynamic> json) {
    return EnrolledCourseClass(
      courseClassId: _asInt(json['course_class_id']),
      classCode: json['class_code']?.toString() ?? '',
      subjectId: _asInt(json['subject_id']),
      subjectCode: json['subject_code']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      semesterId: _asInt(json['semester_id']),
      semesterName: json['semester_name']?.toString() ?? '',
      activeSemester: json['active_semester'] == true,
      canPropose: json['can_propose'] == true,
    );
  }

  @override
  List<Object> get props => <Object>[
        courseClassId,
        classCode,
        subjectId,
        subjectCode,
        subjectName,
        semesterId,
        semesterName,
        activeSemester,
        canPropose,
      ];
}

class QuestionOptionInput extends Equatable {
  const QuestionOptionInput({
    required this.key,
    required this.text,
    required this.isCorrect,
    this.mediaUrl,
    this.mediaId,
  });

  final String key;
  final String text;
  final bool isCorrect;
  final String? mediaUrl;
  final int? mediaId;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'key': key,
        'text': text,
        'is_correct': isCorrect,
        if (mediaUrl?.isNotEmpty == true) 'media_url': mediaUrl,
        if (mediaId != null) 'media_id': mediaId,
      };

  @override
  List<Object?> get props => <Object?>[
        key,
        text,
        isCorrect,
        mediaUrl,
        mediaId,
      ];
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
    this.imageUrls = const <String>[],
    this.difficulty = 'UNCLASSIFIED',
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
  final List<String> imageUrls;
  final String difficulty;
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
                mediaUrl: _asNullableString(option['media_url']),
                mediaId: _asNullableInt(option['media_id']),
              );
            }).toList()
          : const <QuestionOptionInput>[],
      explanation: _asNullableString(json['explanation']),
      status: json['status']?.toString() ?? 'PENDING',
      source: json['source']?.toString() ?? '',
      confidence: _asDouble(json['confidence_score']),
      imageUrls: _asStringList(json['image_urls']),
      difficulty: json['difficulty']?.toString() ?? 'UNCLASSIFIED',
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
        imageUrls,
        difficulty,
        rejectionReason,
      ];
}

class UpdateSubmissionRequest extends Equatable {
  const UpdateSubmissionRequest({
    required this.title,
    required this.questions,
    this.content,
    this.sourceUrl,
    this.courseClassId,
  });

  final String title;
  final String? content;
  final String? sourceUrl;
  final int? courseClassId;
  final List<UpdateSubmissionQuestionInput> questions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'title': title,
        if (content != null) 'content': content,
        if (sourceUrl?.isNotEmpty == true) 'source_url': sourceUrl,
        if (courseClassId != null) 'course_class_id': courseClassId,
        'questions': questions.map((question) => question.toJson()).toList(),
      };

  @override
  List<Object?> get props => <Object?>[
        title,
        content,
        sourceUrl,
        courseClassId,
        questions,
      ];
}

class UpdateSubmissionQuestionInput extends Equatable {
  const UpdateSubmissionQuestionInput({
    required this.questionId,
    required this.content,
    required this.options,
    required this.difficulty,
    required this.source,
    required this.confidence,
    this.mediaUrls = const <String>[],
    this.explanation,
  });

  final int questionId;
  final String content;
  final List<String> mediaUrls;
  final List<QuestionOptionInput> options;
  final String? explanation;
  final String difficulty;
  final String source;
  final double confidence;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'question_id': questionId,
        'content': content,
        'media_urls': mediaUrls,
        'options': options.map((option) => option.toJson()).toList(),
        if (explanation != null) 'explanation': explanation,
        'difficulty': difficulty,
        'source': source,
        'confidence': confidence,
      };

  @override
  List<Object?> get props => <Object?>[
        questionId,
        content,
        mediaUrls,
        options,
        explanation,
        difficulty,
        source,
        confidence,
      ];
}

class AnswerQuestionRequest extends Equatable {
  const AnswerQuestionRequest({
    required this.selectedOptions,
    this.questionUpdatedAt,
  });

  final List<String> selectedOptions;
  final DateTime? questionUpdatedAt;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'selected_options': selectedOptions,
        if (questionUpdatedAt != null)
          'question_updated_at': questionUpdatedAt!.toUtc().toIso8601String(),
      };

  @override
  List<Object?> get props => <Object?>[selectedOptions, questionUpdatedAt];
}

class AnswerQuestionResult extends Equatable {
  const AnswerQuestionResult({
    required this.isCorrect,
    required this.correctAnswer,
    this.explanation,
  });

  final bool isCorrect;
  final String correctAnswer;
  final String? explanation;

  factory AnswerQuestionResult.fromJson(Map<String, dynamic> json) {
    return AnswerQuestionResult(
      isCorrect: json['is_correct'] == true,
      correctAnswer: json['correct_answer']?.toString() ?? '',
      explanation: _asNullableString(json['explanation']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isCorrect,
        correctAnswer,
        explanation,
      ];
}

class RateQuestionRequest extends Equatable {
  const RateQuestionRequest({required this.rating, this.comment});

  final int rating;
  final String? comment;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'rating': rating,
        if (comment?.trim().isNotEmpty == true) 'comment': comment!.trim(),
      };

  @override
  List<Object?> get props => <Object?>[rating, comment];
}

class RateQuestionResult extends Equatable {
  const RateQuestionResult({
    required this.averageRating,
    required this.ratingCount,
  });

  final double averageRating;
  final int ratingCount;

  factory RateQuestionResult.fromJson(Map<String, dynamic> json) {
    return RateQuestionResult(
      averageRating: _asDouble(json['new_avg_rating']),
      ratingCount: _asInt(json['new_rating_count']),
    );
  }

  @override
  List<Object> get props => <Object>[averageRating, ratingCount];
}

class QuestionStatistics extends Equatable {
  const QuestionStatistics({
    required this.totalAnswers,
    required this.correctRate,
    required this.optionDistribution,
    required this.averageRating,
    required this.totalRatings,
    required this.ratingDistribution,
  });

  final int totalAnswers;
  final double correctRate;
  final Map<String, int> optionDistribution;
  final double averageRating;
  final int totalRatings;
  final Map<String, int> ratingDistribution;

  factory QuestionStatistics.fromJson(Map<String, dynamic> json) {
    final rating = json['rating_summary'];
    final ratingMap = rating is Map
        ? Map<String, dynamic>.from(rating)
        : const <String, dynamic>{};
    return QuestionStatistics(
      totalAnswers: _asInt(json['total_answer']),
      correctRate: _asDouble(json['correct_rate']),
      optionDistribution: _asIntMap(json['option_distribution']),
      averageRating: _asDouble(ratingMap['avg_rating']),
      totalRatings: _asInt(ratingMap['total_ratings']),
      ratingDistribution: _asIntMap(ratingMap['distribution']),
    );
  }

  @override
  List<Object> get props => <Object>[
        totalAnswers,
        correctRate,
        optionDistribution,
        averageRating,
        totalRatings,
        ratingDistribution,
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

List<String> _asStringList(Object? value) {
  if (value is! List) {
    return const <String>[];
  }
  return value
      .map((item) => item?.toString() ?? '')
      .where((item) => item.isNotEmpty)
      .toList();
}

Map<String, int> _asIntMap(Object? value) {
  if (value is! Map) {
    return const <String, int>{};
  }
  return Map<String, dynamic>.from(value).map(
    (key, item) => MapEntry<String, int>(key, _asInt(item)),
  );
}
