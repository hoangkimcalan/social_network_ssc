import 'package:equatable/equatable.dart';

class ExamPage extends Equatable {
  const ExamPage({
    required this.items,
    this.after,
    this.before,
    this.hasNext = false,
    this.hasPrevious = false,
  });

  final List<ExamSummary> items;
  final int? after;
  final int? before;
  final bool hasNext;
  final bool hasPrevious;

  factory ExamPage.fromJson(Map<String, dynamic> json) {
    final pagination = _asMap(json['pagination']);
    return ExamPage(
      items: _mapList(json['items'], ExamSummary.fromJson),
      after: _nullableInt(pagination['after']),
      before: _nullableInt(pagination['before']),
      hasNext: pagination['has_next'] == true,
      hasPrevious: pagination['has_prev'] == true,
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[items, after, before, hasNext, hasPrevious];
}

class ExamSummary extends Equatable {
  const ExamSummary({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.questionCount,
    required this.statistic,
    this.createdAt,
    this.downloadUrl,
  });

  final int id;
  final String title;
  final String subjectName;
  final int questionCount;
  final QuestionCountStatistic statistic;
  final DateTime? createdAt;
  final String? downloadUrl;

  factory ExamSummary.fromJson(Map<String, dynamic> json) {
    return ExamSummary(
      id: _asInt(json['exam_id']),
      title: json['title']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      questionCount: _asInt(json['question_count']),
      statistic: QuestionCountStatistic.fromJson(_asMap(json['statistic'])),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
      downloadUrl: json['download_url']?.toString(),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        title,
        subjectName,
        questionCount,
        statistic,
        createdAt,
        downloadUrl,
      ];
}

class ExamDetail extends Equatable {
  const ExamDetail({
    required this.id,
    required this.title,
    required this.subjectName,
    required this.questionCount,
    required this.questions,
    required this.statistic,
    this.createdAt,
  });

  final int id;
  final String title;
  final String subjectName;
  final int questionCount;
  final List<ExamQuestion> questions;
  final QuestionCountStatistic statistic;
  final DateTime? createdAt;

  factory ExamDetail.fromJson(Map<String, dynamic> json) {
    return ExamDetail(
      id: _asInt(json['exam_id']),
      title: json['title']?.toString() ?? '',
      subjectName: json['subject_name']?.toString() ?? '',
      questionCount: _asInt(json['question_count']),
      questions: _mapList(json['questions'], ExamQuestion.fromJson),
      statistic: QuestionCountStatistic.fromJson(_asMap(json['statistic'])),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        id,
        title,
        subjectName,
        questionCount,
        questions,
        statistic,
        createdAt,
      ];
}

class ExamQuestion extends Equatable {
  const ExamQuestion({
    required this.order,
    required this.id,
    required this.content,
    required this.imageUrls,
    required this.options,
    required this.difficulty,
    required this.topic,
  });

  final int order;
  final int id;
  final String content;
  final List<String> imageUrls;
  final List<ExamOption> options;
  final String difficulty;
  final String topic;

  factory ExamQuestion.fromJson(Map<String, dynamic> json) {
    return ExamQuestion(
      order: _asInt(json['order']),
      id: _asInt(json['question_id']),
      content: json['content']?.toString() ?? '',
      imageUrls: _stringList(json['image_urls']),
      options: _mapList(json['options'], ExamOption.fromJson),
      difficulty: json['difficulty']?.toString() ?? 'UNCLASSIFIED',
      topic: json['topic']?.toString() ?? 'Chưa phân loại',
    );
  }

  @override
  List<Object> get props =>
      <Object>[order, id, content, imageUrls, options, difficulty, topic];
}

class ExamOption extends Equatable {
  const ExamOption({
    required this.key,
    required this.text,
    this.isCorrect = false,
    this.mediaUrl,
  });

  final String key;
  final String text;
  final bool isCorrect;
  final String? mediaUrl;

  factory ExamOption.fromJson(Map<String, dynamic> json) {
    return ExamOption(
      key: json['key']?.toString() ?? '',
      text: json['text']?.toString() ?? '',
      isCorrect: json['is_correct'] == true,
      mediaUrl: json['media_url']?.toString(),
    );
  }

  @override
  List<Object?> get props => <Object?>[key, text, isCorrect, mediaUrl];
}

class QuestionCountStatistic extends Equatable {
  const QuestionCountStatistic({
    this.easy = 0,
    this.medium = 0,
    this.hard = 0,
    this.unclassified = 0,
  });

  final int easy;
  final int medium;
  final int hard;
  final int unclassified;

  factory QuestionCountStatistic.fromJson(Map<String, dynamic> json) {
    return QuestionCountStatistic(
      easy: _asInt(json['easy_count']),
      medium: _asInt(json['medium_count']),
      hard: _asInt(json['hard_count']),
      unclassified: _asInt(json['unclassified_count']),
    );
  }

  @override
  List<Object> get props => <Object>[easy, medium, hard, unclassified];
}

class ExamBankSummary extends Equatable {
  const ExamBankSummary({
    required this.subjectId,
    required this.totalQuestions,
    required this.statistic,
    required this.topics,
  });

  final int subjectId;
  final int totalQuestions;
  final QuestionCountStatistic statistic;
  final List<ExamTopicStock> topics;

  factory ExamBankSummary.fromJson(Map<String, dynamic> json) {
    return ExamBankSummary(
      subjectId: _asInt(json['subject_id']),
      totalQuestions: _asInt(json['total_questions']),
      statistic: QuestionCountStatistic.fromJson(_asMap(json['statistic'])),
      topics: _mapList(json['topics'], ExamTopicStock.fromJson),
    );
  }

  @override
  List<Object> get props =>
      <Object>[subjectId, totalQuestions, statistic, topics];
}

class ExamTopicStock extends Equatable {
  const ExamTopicStock({
    required this.name,
    required this.totalQuestions,
    required this.statistic,
    this.id,
  });

  final int? id;
  final String name;
  final int totalQuestions;
  final QuestionCountStatistic statistic;

  factory ExamTopicStock.fromJson(Map<String, dynamic> json) {
    return ExamTopicStock(
      id: _nullableInt(json['topic_id']),
      name: json['topic_name']?.toString() ?? 'Chưa phân loại',
      totalQuestions: _asInt(json['total_questions']),
      statistic: QuestionCountStatistic.fromJson(_asMap(json['statistic'])),
    );
  }

  @override
  List<Object?> get props => <Object?>[id, name, totalQuestions, statistic];
}

class DifficultyDistribution extends Equatable {
  const DifficultyDistribution({
    required this.easy,
    required this.medium,
    required this.hard,
    this.unclassified = 0,
  });

  final double easy;
  final double medium;
  final double hard;
  final double unclassified;

  double get total => easy + medium + hard + unclassified;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'easy': easy,
        'medium': medium,
        'hard': hard,
        'unclassified': unclassified,
      };

  @override
  List<Object> get props => <Object>[easy, medium, hard, unclassified];
}

class GenerateExamRequest extends Equatable {
  const GenerateExamRequest({
    required this.subjectId,
    required this.questionCount,
    required this.difficultyDistribution,
    required this.classIds,
    this.title,
    this.topicWeights = const <String, double>{},
    this.shuffleOptions = true,
    this.includeAnswerKey = false,
  });

  final int subjectId;
  final String? title;
  final int questionCount;
  final DifficultyDistribution difficultyDistribution;
  final Map<String, double> topicWeights;
  final bool shuffleOptions;
  final bool includeAnswerKey;
  final List<int> classIds;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'subject_id': subjectId,
        if (title?.trim().isNotEmpty == true) 'title': title!.trim(),
        'question_count': questionCount,
        'difficulty_distribution': difficultyDistribution.toJson(),
        if (topicWeights.isNotEmpty) 'topic_weights': topicWeights,
        'shuffle_options': shuffleOptions,
        'include_answer_key': includeAnswerKey,
        'class_ids': classIds,
      };

  @override
  List<Object?> get props => <Object?>[
        subjectId,
        title,
        questionCount,
        difficultyDistribution,
        topicWeights,
        shuffleOptions,
        includeAnswerKey,
        classIds,
      ];
}

class ExportResult extends Equatable {
  const ExportResult({
    required this.downloadUrl,
    required this.fileSizeMb,
    required this.questionCount,
    this.expiresAt,
  });

  final String downloadUrl;
  final double fileSizeMb;
  final int questionCount;
  final DateTime? expiresAt;

  factory ExportResult.fromJson(Map<String, dynamic> json) {
    return ExportResult(
      downloadUrl: json['download_url']?.toString() ?? '',
      fileSizeMb: _asDouble(json['file_size_mb']),
      questionCount: _asInt(json['questions_count']),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[downloadUrl, fileSizeMb, questionCount, expiresAt];
}

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse('$value') ?? 0;
int? _nullableInt(Object? value) => value == null ? null : _asInt(value);
double _asDouble(Object? value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;
Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
List<String> _stringList(Object? value) =>
    value is List ? value.map((item) => item.toString()).toList() : <String>[];
List<T> _mapList<T>(Object? value, T Function(Map<String, dynamic>) parser) =>
    value is List
        ? value
            .whereType<Map>()
            .map((item) => parser(Map<String, dynamic>.from(item)))
            .toList()
        : <T>[];
