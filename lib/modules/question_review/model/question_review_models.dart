import 'package:equatable/equatable.dart';

class ReviewableSessionAuthor extends Equatable {
  const ReviewableSessionAuthor({
    required this.displayName,
    this.avatarUrl,
    this.frameUrl,
  });

  final String displayName;
  final String? avatarUrl;
  final String? frameUrl;

  factory ReviewableSessionAuthor.fromJson(Map<String, dynamic> json) {
    return ReviewableSessionAuthor(
      displayName: json['full_name']?.toString() ?? 'Sinh viên ẩn danh',
      avatarUrl: _nullableString(json['avatar_url']),
      frameUrl: _nullableString(json['frame_url']),
    );
  }

  @override
  List<Object?> get props => <Object?>[displayName, avatarUrl, frameUrl];
}

class ReviewableSession extends Equatable {
  const ReviewableSession({
    required this.sessionId,
    required this.topic,
    required this.subjectCode,
    required this.classCode,
    required this.semesterName,
    required this.title,
    required this.status,
    required this.author,
    this.content,
    this.createdAt,
  });

  final int sessionId;
  final String topic;
  final String subjectCode;
  final String classCode;
  final String semesterName;
  final String title;
  final String? content;
  final String status;
  final ReviewableSessionAuthor author;
  final DateTime? createdAt;

  factory ReviewableSession.fromJson(Map<String, dynamic> json) {
    final rawAuthor = json['author'];
    return ReviewableSession(
      sessionId: _asInt(json['session_id']),
      topic: json['topic']?.toString() ?? '',
      subjectCode: json['subject_code']?.toString() ?? '',
      classCode: json['class_code']?.toString() ?? '',
      semesterName: json['semester_name']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Phiên đề xuất',
      content: _nullableString(json['content']),
      status: json['status']?.toString() ?? 'PENDING',
      author: rawAuthor is Map
          ? ReviewableSessionAuthor.fromJson(
              Map<String, dynamic>.from(rawAuthor),
            )
          : const ReviewableSessionAuthor(displayName: 'Sinh viên ẩn danh'),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionId,
        topic,
        subjectCode,
        classCode,
        semesterName,
        title,
        content,
        status,
        author,
        createdAt,
      ];
}

class ReviewableSessionPage extends Equatable {
  const ReviewableSessionPage({
    required this.items,
    required this.hasNext,
    this.after,
  });

  final List<ReviewableSession> items;
  final int? after;
  final bool hasNext;

  factory ReviewableSessionPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final rawPagination = json['pagination'];
    final pagination = rawPagination is Map
        ? Map<String, dynamic>.from(rawPagination)
        : const <String, dynamic>{};
    return ReviewableSessionPage(
      items: rawItems is List
          ? rawItems
              .whereType<Map>()
              .map(
                (item) => ReviewableSession.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const <ReviewableSession>[],
      after: _nullableInt(pagination['after']),
      hasNext: pagination['has_next'] == true,
    );
  }

  @override
  List<Object?> get props => <Object?>[items, after, hasNext];
}

class ReviewQuestionOption extends Equatable {
  const ReviewQuestionOption({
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

  factory ReviewQuestionOption.fromJson(Map<String, dynamic> json) {
    return ReviewQuestionOption(
      key: json['key']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      isCorrect: json['is_correct'] == true,
      mediaUrl: _nullableString(json['media_url']),
      mediaId: _nullableInt(json['media_id']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        key,
        text,
        isCorrect,
        mediaUrl,
        mediaId,
      ];
}

class ReviewQuestion extends Equatable {
  const ReviewQuestion({
    required this.questionId,
    required this.content,
    required this.options,
    required this.correctAnswer,
    required this.difficulty,
    required this.status,
    required this.duplicateCheckStatus,
    this.topicId,
    this.topicName,
    this.imageUrls = const <String>[],
    this.canRetryDuplicateCheck = false,
    this.explanation,
    this.qualityWarning,
    this.rejectionCode,
    this.rejectionReason,
  });

  final int questionId;
  final String content;
  final List<ReviewQuestionOption> options;
  final String correctAnswer;
  final String difficulty;
  final String status;
  final String duplicateCheckStatus;
  final int? topicId;
  final String? topicName;
  final List<String> imageUrls;
  final bool canRetryDuplicateCheck;
  final String? explanation;
  final String? qualityWarning;
  final String? rejectionCode;
  final String? rejectionReason;

  factory ReviewQuestion.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    return ReviewQuestion(
      questionId: _asInt(json['question_id']),
      content: json['content']?.toString() ?? '',
      options: rawOptions is List
          ? rawOptions
              .whereType<Map>()
              .map(
                (item) => ReviewQuestionOption.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const <ReviewQuestionOption>[],
      correctAnswer: json['correct_answer']?.toString() ?? '',
      difficulty: json['difficulty']?.toString() ?? 'UNCLASSIFIED',
      status: json['status']?.toString() ?? 'PENDING',
      duplicateCheckStatus:
          json['duplicate_check_status']?.toString() ?? 'PENDING',
      topicId: _nullableInt(json['topic_id']),
      topicName: _nullableString(json['topic_name']),
      imageUrls: _stringList(json['image_urls']),
      canRetryDuplicateCheck: json['can_retry_duplicate_check'] == true,
      explanation: _nullableString(json['explanation']),
      qualityWarning: _nullableString(json['quality_warning']),
      rejectionCode: _nullableString(json['rejection_code']),
      rejectionReason: _nullableString(json['rejection_reason']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        questionId,
        content,
        options,
        correctAnswer,
        difficulty,
        status,
        duplicateCheckStatus,
        topicId,
        topicName,
        imageUrls,
        canRetryDuplicateCheck,
        explanation,
        qualityWarning,
        rejectionCode,
        rejectionReason,
      ];
}

class DuplicateWarning extends Equatable {
  const DuplicateWarning({
    required this.questionId,
    required this.similarQuestionId,
    required this.kind,
    required this.tier,
    this.scope,
    this.similarityScore,
    this.hammingDistance,
    this.matchedSnippet,
    this.mediaUrl,
  });

  final int questionId;
  final int similarQuestionId;
  final String kind;
  final String tier;
  final String? scope;
  final double? similarityScore;
  final int? hammingDistance;
  final String? matchedSnippet;
  final String? mediaUrl;

  factory DuplicateWarning.fromJson(Map<String, dynamic> json) {
    return DuplicateWarning(
      questionId: _asInt(json['question_id']),
      similarQuestionId: _asInt(json['similar_question_id']),
      kind: json['kind']?.toString() ?? '',
      tier: json['tier']?.toString() ?? '',
      scope: _nullableString(json['scope']),
      similarityScore: _nullableDouble(json['similarity_score']),
      hammingDistance: _nullableInt(json['hamming_distance']),
      matchedSnippet: _nullableString(json['matched_snippet']),
      mediaUrl: _nullableString(json['media_url']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        questionId,
        similarQuestionId,
        kind,
        tier,
        scope,
        similarityScore,
        hammingDistance,
        matchedSnippet,
        mediaUrl,
      ];
}

class EditQuestionOption extends Equatable {
  const EditQuestionOption({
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
        'key': key.trim(),
        'text': text.trim(),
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

class EditReviewQuestionRequest extends Equatable {
  const EditReviewQuestionRequest({
    required this.content,
    required this.options,
    required this.explanation,
    required this.difficulty,
    this.topicId,
    this.clearTopic,
    this.autoApprove,
  });

  final int? topicId;
  final bool? clearTopic;
  final String content;
  final List<EditQuestionOption> options;
  final String explanation;
  final String difficulty;
  final bool? autoApprove;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (topicId != null) 'topic_id': topicId,
        if (clearTopic != null) 'clear_topic': clearTopic,
        'content': content.trim(),
        'options': options.map((option) => option.toJson()).toList(),
        'explanation': explanation.trim(),
        'difficulty': difficulty,
        if (autoApprove != null) 'auto_approve': autoApprove,
      };

  @override
  List<Object?> get props => <Object?>[
        topicId,
        clearTopic,
        content,
        options,
        explanation,
        difficulty,
        autoApprove,
      ];
}

class EditReviewQuestionResult extends Equatable {
  const EditReviewQuestionResult({
    required this.questionId,
    required this.status,
    this.reviewedBy,
    this.reviewedAt,
  });

  final int questionId;
  final String status;
  final int? reviewedBy;
  final DateTime? reviewedAt;

  factory EditReviewQuestionResult.fromJson(Map<String, dynamic> json) {
    return EditReviewQuestionResult(
      questionId: _asInt(json['question_id']),
      status: json['status']?.toString() ?? 'PENDING',
      reviewedBy: _nullableInt(json['reviewed_by']),
      reviewedAt: DateTime.tryParse(json['reviewed_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        questionId,
        status,
        reviewedBy,
        reviewedAt,
      ];
}

class DuplicateMatch extends Equatable {
  const DuplicateMatch({
    required this.questionId,
    required this.content,
    required this.options,
    required this.imageUrls,
    this.explanation,
  });

  final int questionId;
  final String content;
  final List<ReviewQuestionOption> options;
  final List<String> imageUrls;
  final String? explanation;

  factory DuplicateMatch.fromJson(Map<String, dynamic> json) {
    final rawOptions = json['options'];
    return DuplicateMatch(
      questionId: _asInt(json['question_id']),
      content: json['content']?.toString() ?? '',
      options: rawOptions is List
          ? rawOptions
              .whereType<Map>()
              .map(
                (item) => ReviewQuestionOption.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const <ReviewQuestionOption>[],
      imageUrls: _stringList(json['image_urls']),
      explanation: _nullableString(json['explanation']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        questionId,
        content,
        options,
        imageUrls,
        explanation,
      ];
}

class ReviewSessionDetail extends Equatable {
  const ReviewSessionDetail({
    required this.subjectId,
    required this.status,
    required this.questions,
    required this.duplicateWarnings,
    this.qualityWarning,
  });

  final int subjectId;
  final String status;
  final List<ReviewQuestion> questions;
  final List<DuplicateWarning> duplicateWarnings;
  final String? qualityWarning;

  bool get isReadOnly => status.toUpperCase() == 'RESOLVED';

  factory ReviewSessionDetail.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['items'];
    final rawWarnings = json['duplicate_warnings'];
    return ReviewSessionDetail(
      subjectId: _asInt(json['subject_id']),
      status: json['session_status']?.toString() ?? 'PENDING',
      questions: rawQuestions is List
          ? rawQuestions
              .whereType<Map>()
              .map(
                (item) => ReviewQuestion.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const <ReviewQuestion>[],
      duplicateWarnings: rawWarnings is List
          ? rawWarnings
              .whereType<Map>()
              .map(
                (item) => DuplicateWarning.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
          : const <DuplicateWarning>[],
      qualityWarning: _nullableString(json['quality_warning']),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        subjectId,
        status,
        questions,
        duplicateWarnings,
        qualityWarning,
      ];
}

class ApproveQuestionsResult extends Equatable {
  const ApproveQuestionsResult({required this.pointsEarned});

  final double pointsEarned;

  factory ApproveQuestionsResult.fromJson(Map<String, dynamic> json) {
    return ApproveQuestionsResult(
      pointsEarned: _asDouble(json['points_earned']),
    );
  }

  @override
  List<Object> get props => <Object>[pointsEarned];
}

int _asInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

int? _nullableInt(Object? value) {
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

double? _nullableDouble(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value.toString());
}

String? _nullableString(Object? value) {
  final parsed = value?.toString();
  return parsed?.isNotEmpty == true ? parsed : null;
}

List<String> _stringList(Object? value) {
  if (value is! List) {
    return const <String>[];
  }
  return value
      .map((item) => item.toString())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}
