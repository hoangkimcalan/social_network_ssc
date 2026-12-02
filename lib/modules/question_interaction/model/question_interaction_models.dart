import 'package:equatable/equatable.dart';

class CursorPageInfo extends Equatable {
  const CursorPageInfo({
    this.before,
    this.after,
    this.hasPrevious = false,
    this.hasNext = false,
  });

  final int? before;
  final int? after;
  final bool hasPrevious;
  final bool hasNext;

  factory CursorPageInfo.fromJson(Map<String, dynamic> json) {
    return CursorPageInfo(
      before: _nullableInt(json['before']),
      after: _nullableInt(json['after']),
      hasPrevious: json['has_prev'] == true,
      hasNext: json['has_next'] == true,
    );
  }

  @override
  List<Object?> get props => <Object?>[before, after, hasPrevious, hasNext];
}

class PracticeCatalogPage extends Equatable {
  const PracticeCatalogPage({
    required this.items,
    required this.pagination,
  });

  final List<PracticeSet> items;
  final CursorPageInfo pagination;

  factory PracticeCatalogPage.fromJson(Map<String, dynamic> json) {
    return PracticeCatalogPage(
      items: _mapList(json['contents'], PracticeSet.fromJson),
      pagination: CursorPageInfo.fromJson(_asMap(json['pagination'])),
    );
  }

  @override
  List<Object> get props => <Object>[items, pagination];
}

class PracticeSet extends Equatable {
  const PracticeSet({
    required this.sessionId,
    required this.sessionCode,
    required this.title,
    required this.content,
    required this.subjectName,
    required this.subjectCode,
    required this.questionCount,
    required this.reactCount,
    required this.commentCount,
    this.createdAt,
    this.myReaction,
  });

  final int sessionId;
  final String sessionCode;
  final String title;
  final String content;
  final String subjectName;
  final String subjectCode;
  final int questionCount;
  final int reactCount;
  final int commentCount;
  final DateTime? createdAt;
  final String? myReaction;

  factory PracticeSet.fromJson(Map<String, dynamic> json) {
    return PracticeSet(
      sessionId: _asInt(json['session_id']),
      sessionCode: json['session_code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      subjectCode: json['subject_code']?.toString() ?? '',
      questionCount: _asInt(json['question_counts']),
      reactCount: _asInt(json['react_count']),
      commentCount: _asInt(json['comment_count']),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      myReaction: json['my_reaction']?.toString(),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionId,
        sessionCode,
        title,
        content,
        subjectName,
        subjectCode,
        questionCount,
        reactCount,
        commentCount,
        createdAt,
        myReaction,
      ];
}

class PracticeSession extends Equatable {
  const PracticeSession({
    required this.sessionId,
    required this.sessionCode,
    required this.title,
    required this.content,
    required this.subjectId,
    required this.subjectName,
    required this.subjectCode,
    required this.totalQuestions,
    required this.reactCount,
    required this.questions,
    this.createdAt,
    this.myReaction,
  });

  final int sessionId;
  final String sessionCode;
  final String title;
  final String content;
  final int subjectId;
  final String subjectName;
  final String subjectCode;
  final int totalQuestions;
  final int reactCount;
  final List<PracticeQuestion> questions;
  final DateTime? createdAt;
  final String? myReaction;

  factory PracticeSession.fromJson(Map<String, dynamic> json) {
    return PracticeSession(
      sessionId: _asInt(json['session_id']),
      sessionCode: json['session_code']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      subjectId: _asInt(json['subject_id']),
      subjectName: json['subject_name']?.toString() ?? '',
      subjectCode: json['subject_code']?.toString() ?? '',
      totalQuestions: _asInt(json['total_questions']),
      reactCount: _asInt(json['react_count']),
      questions: _mapList(json['questions'], PracticeQuestion.fromJson),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      myReaction: json['my_reaction']?.toString(),
    );
  }

  PracticeSession copyWith({List<PracticeQuestion>? questions}) {
    return PracticeSession(
      sessionId: sessionId,
      sessionCode: sessionCode,
      title: title,
      content: content,
      subjectId: subjectId,
      subjectName: subjectName,
      subjectCode: subjectCode,
      totalQuestions: totalQuestions,
      reactCount: reactCount,
      questions: questions ?? this.questions,
      createdAt: createdAt,
      myReaction: myReaction,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        sessionId,
        sessionCode,
        title,
        content,
        subjectId,
        subjectName,
        subjectCode,
        totalQuestions,
        reactCount,
        questions,
        createdAt,
        myReaction,
      ];
}

class PracticeQuestion extends Equatable {
  const PracticeQuestion({
    required this.id,
    required this.code,
    required this.content,
    required this.imageUrls,
    required this.options,
    required this.interaction,
    required this.hiddenFields,
    required this.reactCount,
    required this.commentCount,
    required this.ratingCount,
    this.updatedAt,
  });

  final int id;
  final String code;
  final String content;
  final List<String> imageUrls;
  final List<PracticeOption> options;
  final QuestionInteraction interaction;
  final HiddenQuestionFields hiddenFields;
  final int reactCount;
  final int commentCount;
  final int ratingCount;
  final DateTime? updatedAt;

  factory PracticeQuestion.fromJson(Map<String, dynamic> json) {
    return PracticeQuestion(
      id: _asInt(json['question_id']),
      code: json['question_code']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      imageUrls: _stringList(json['image_urls']),
      options: _mapList(json['options'], PracticeOption.fromJson),
      interaction: QuestionInteraction.fromJson(_asMap(json['my_interaction'])),
      hiddenFields:
          HiddenQuestionFields.fromJson(_asMap(json['hidden_fields'])),
      reactCount: _asInt(json['react_count']),
      commentCount: _asInt(json['comment_count']),
      ratingCount: _asInt(json['rating_count']),
      updatedAt: DateTime.tryParse(json['updated_at']?.toString() ?? ''),
    );
  }

  PracticeQuestion afterAnswer(
      AnswerQuestionResult result, List<String> selected) {
    return PracticeQuestion(
      id: id,
      code: code,
      content: content,
      imageUrls: imageUrls,
      options: options,
      interaction: interaction.copyWith(answered: true),
      hiddenFields: HiddenQuestionFields(
        correctAnswer: result.correctAnswer,
        explanation: result.explanation,
        selectedOptions: selected,
        wasCorrect: result.isCorrect,
      ),
      reactCount: reactCount,
      commentCount: commentCount,
      ratingCount: ratingCount,
      updatedAt: updatedAt,
    );
  }

  PracticeQuestion afterRating(
    RateQuestionResult result,
    int rating,
    String comment,
  ) {
    return _copyWith(
      interaction: interaction.copyWith(
        rated: true,
        myRating: rating.toDouble(),
        ratingComment: comment,
      ),
      ratingCount: result.count,
    );
  }

  PracticeQuestion afterReport() {
    return _copyWith(interaction: interaction.copyWith(reported: true));
  }

  PracticeQuestion _copyWith({
    QuestionInteraction? interaction,
    int? ratingCount,
  }) {
    return PracticeQuestion(
      id: id,
      code: code,
      content: content,
      imageUrls: imageUrls,
      options: options,
      interaction: interaction ?? this.interaction,
      hiddenFields: hiddenFields,
      reactCount: reactCount,
      commentCount: commentCount,
      ratingCount: ratingCount ?? this.ratingCount,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        code,
        content,
        imageUrls,
        options,
        interaction,
        hiddenFields,
        reactCount,
        commentCount,
        ratingCount,
        updatedAt,
      ];
}

class PracticeOption extends Equatable {
  const PracticeOption({
    required this.key,
    required this.text,
    this.isCorrect,
    this.mediaUrl,
  });

  final String key;
  final String text;
  final bool? isCorrect;
  final String? mediaUrl;

  factory PracticeOption.fromJson(Map<String, dynamic> json) {
    return PracticeOption(
      key: json['key']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      isCorrect: json['is_correct'] as bool?,
      mediaUrl: json['media_url']?.toString(),
    );
  }

  @override
  List<Object?> get props => <Object?>[key, text, isCorrect, mediaUrl];
}

class QuestionInteraction extends Equatable {
  const QuestionInteraction({
    this.answered = false,
    this.rated = false,
    this.reported = false,
    this.myRating,
    this.ratingComment,
  });

  final bool answered;
  final bool rated;
  final bool reported;
  final double? myRating;
  final String? ratingComment;

  factory QuestionInteraction.fromJson(Map<String, dynamic> json) {
    return QuestionInteraction(
      answered: json['answered'] == true,
      rated: json['rated'] == true,
      reported: json['reported'] == true,
      myRating: _nullableDouble(json['my_rating']),
      ratingComment: json['rating_comment']?.toString(),
    );
  }

  QuestionInteraction copyWith({
    bool? answered,
    bool? rated,
    bool? reported,
    double? myRating,
    String? ratingComment,
  }) {
    return QuestionInteraction(
      answered: answered ?? this.answered,
      rated: rated ?? this.rated,
      reported: reported ?? this.reported,
      myRating: myRating ?? this.myRating,
      ratingComment: ratingComment ?? this.ratingComment,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[answered, rated, reported, myRating, ratingComment];
}

class HiddenQuestionFields extends Equatable {
  const HiddenQuestionFields({
    this.correctAnswer,
    this.explanation,
    this.selectedOptions = const <String>[],
    this.wasCorrect,
  });

  final String? correctAnswer;
  final String? explanation;
  final List<String> selectedOptions;
  final bool? wasCorrect;

  factory HiddenQuestionFields.fromJson(Map<String, dynamic> json) {
    return HiddenQuestionFields(
      correctAnswer: json['correct_answer']?.toString(),
      explanation: json['explanation']?.toString(),
      selectedOptions: _submittedOptionKeys(json['selected_options']),
      wasCorrect: json['was_correct'] as bool?,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[correctAnswer, explanation, selectedOptions, wasCorrect];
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
    required this.explanation,
  });

  final bool isCorrect;
  final String correctAnswer;
  final String explanation;

  factory AnswerQuestionResult.fromJson(Map<String, dynamic> json) {
    return AnswerQuestionResult(
      isCorrect: json['is_correct'] == true,
      correctAnswer: json['correct_answer']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
    );
  }

  @override
  List<Object> get props => <Object>[isCorrect, correctAnswer, explanation];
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
  const RateQuestionResult({required this.average, required this.count});

  final double average;
  final int count;

  factory RateQuestionResult.fromJson(Map<String, dynamic> json) {
    return RateQuestionResult(
      average: _asDouble(json['new_avg_rating']),
      count: _asInt(json['new_rating_count']),
    );
  }

  @override
  List<Object> get props => <Object>[average, count];
}

class QuestionRatingPage extends Equatable {
  const QuestionRatingPage({required this.items, required this.pagination});

  final List<QuestionRating> items;
  final CursorPageInfo pagination;

  factory QuestionRatingPage.fromJson(Map<String, dynamic> json) {
    return QuestionRatingPage(
      items: _mapList(json['items'], QuestionRating.fromJson),
      pagination: CursorPageInfo.fromJson(_asMap(json['pagination'])),
    );
  }

  @override
  List<Object> get props => <Object>[items, pagination];
}

class QuestionRating extends Equatable {
  const QuestionRating({
    required this.userId,
    required this.reviewerName,
    required this.rating,
    required this.comment,
    this.createdAt,
  });

  final int userId;
  final String reviewerName;
  final double rating;
  final String comment;
  final DateTime? createdAt;

  factory QuestionRating.fromJson(Map<String, dynamic> json) {
    return QuestionRating(
      userId: _asInt(json['user_id']),
      reviewerName: json['reviewer_name']?.toString() ?? 'Người dùng',
      rating: _asDouble(json['rating']),
      comment: json['comment']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[userId, reviewerName, rating, comment, createdAt];
}

class QuestionStatistics extends Equatable {
  const QuestionStatistics({
    required this.totalAnswers,
    required this.correctRate,
    required this.optionDistribution,
    required this.averageRating,
    required this.totalRatings,
  });

  final int totalAnswers;
  final double correctRate;
  final Map<String, int> optionDistribution;
  final double averageRating;
  final int totalRatings;

  factory QuestionStatistics.fromJson(Map<String, dynamic> json) {
    final summary = _asMap(json['rating_summary']);
    return QuestionStatistics(
      totalAnswers: _asInt(json['total_answer']),
      correctRate: _asDouble(json['correct_rate']),
      optionDistribution: _intMap(json['option_distribution']),
      averageRating: _asDouble(summary['avg_rating']),
      totalRatings: _asInt(summary['total_ratings']),
    );
  }

  @override
  List<Object> get props => <Object>[
        totalAnswers,
        correctRate,
        optionDistribution,
        averageRating,
        totalRatings,
      ];
}

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;
int? _nullableInt(Object? value) => value == null ? null : _asInt(value);
double _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
double? _nullableDouble(Object? value) =>
    value == null ? null : _asDouble(value);
Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<String> _stringList(Object? value) =>
    value is List ? value.map((item) => item.toString()).toList() : <String>[];
Map<String, int> _intMap(Object? value) => _asMap(value).map(
      (key, item) => MapEntry<String, int>(key, _asInt(item)),
    );
List<T> _mapList<T>(Object? value, T Function(Map<String, dynamic>) parser) =>
    value is List
        ? value
            .whereType<Map>()
            .map((item) => parser(Map<String, dynamic>.from(item)))
            .toList()
        : <T>[];
List<String> _submittedOptionKeys(Object? value) {
  if (value is! List) return <String>[];
  return value
      .map((item) {
        if (item is Map) return item['key']?.toString() ?? '';
        return item.toString();
      })
      .where((item) => item.isNotEmpty)
      .toList();
}
