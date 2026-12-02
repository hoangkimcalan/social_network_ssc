import 'package:equatable/equatable.dart';

class CheckInStatus extends Equatable {
  const CheckInStatus({
    required this.currentStreak,
    required this.hasCheckedInToday,
    this.lastCheckInDate,
    this.today,
  });

  final int currentStreak;
  final bool hasCheckedInToday;
  final DateTime? lastCheckInDate;
  final DateTime? today;

  factory CheckInStatus.fromJson(Map<String, dynamic> json) => CheckInStatus(
        currentStreak: _asInt(json['current_streak']),
        hasCheckedInToday: json['has_checked_in_today'] == true,
        lastCheckInDate: _asDate(json['last_check_in_date']),
        today: _asDate(json['today']),
      );

  CheckInStatus afterCheckIn(CheckInResult result) => CheckInStatus(
        currentStreak: result.currentStreak,
        hasCheckedInToday: true,
        lastCheckInDate: result.checkInDate,
        today: today ?? result.checkInDate,
      );

  @override
  List<Object?> get props =>
      <Object?>[currentStreak, hasCheckedInToday, lastCheckInDate, today];
}

class CheckInResult extends Equatable {
  const CheckInResult({
    required this.coinEarned,
    required this.currentCoinBalance,
    required this.currentStreak,
    required this.message,
    this.checkInDate,
  });

  final double coinEarned;
  final double currentCoinBalance;
  final int currentStreak;
  final String message;
  final DateTime? checkInDate;

  factory CheckInResult.fromJson(Map<String, dynamic> json) => CheckInResult(
        coinEarned: _asDouble(json['coin_earned']),
        currentCoinBalance: _asDouble(json['current_coin_balance']),
        currentStreak: _asInt(json['current_streak']),
        message: json['message']?.toString() ?? '',
        checkInDate: _asDate(json['check_in_date']),
      );

  @override
  List<Object?> get props => <Object?>[
        coinEarned,
        currentCoinBalance,
        currentStreak,
        message,
        checkInDate,
      ];
}

class PredictionCourseClass extends Equatable {
  const PredictionCourseClass({
    required this.id,
    required this.classCode,
    required this.semester,
    required this.subjectId,
    required this.subjectName,
    required this.lecturerName,
    required this.alreadyPredicted,
    this.predictedCount,
  });

  final int id;
  final String classCode;
  final String semester;
  final int subjectId;
  final String subjectName;
  final String lecturerName;
  final bool alreadyPredicted;
  final int? predictedCount;

  factory PredictionCourseClass.fromJson(Map<String, dynamic> json) =>
      PredictionCourseClass(
        id: _asInt(json['course_class_id']),
        classCode: json['class_code']?.toString() ?? '',
        semester: json['semester']?.toString() ?? '',
        subjectId: _asInt(json['subject_id']),
        subjectName: json['subject_name']?.toString() ?? '',
        lecturerName: json['lecturer_name']?.toString() ?? '',
        alreadyPredicted: json['already_predicted'] == true,
        predictedCount: _nullableInt(json['predicted_count']),
      );

  PredictionCourseClass afterPrediction(int count) => PredictionCourseClass(
        id: id,
        classCode: classCode,
        semester: semester,
        subjectId: subjectId,
        subjectName: subjectName,
        lecturerName: lecturerName,
        alreadyPredicted: true,
        predictedCount: count,
      );

  @override
  List<Object?> get props => <Object?>[
        id,
        classCode,
        semester,
        subjectId,
        subjectName,
        lecturerName,
        alreadyPredicted,
        predictedCount,
      ];
}

class GamePrediction extends Equatable {
  const GamePrediction({
    required this.id,
    required this.gameType,
    required this.targetType,
    required this.targetId,
    required this.predictionData,
    required this.actualData,
    required this.status,
    this.isCorrect,
    this.createdAt,
    this.targetDate,
    this.resolvedAt,
  });

  final int id;
  final String gameType;
  final String targetType;
  final int targetId;
  final Map<String, dynamic> predictionData;
  final Map<String, dynamic> actualData;
  final String status;
  final bool? isCorrect;
  final DateTime? createdAt;
  final DateTime? targetDate;
  final DateTime? resolvedAt;

  factory GamePrediction.fromJson(Map<String, dynamic> json) => GamePrediction(
        id: _asInt(json['prediction_id']),
        gameType: json['game_type']?.toString() ?? '',
        targetType: json['target_type']?.toString() ?? '',
        targetId: _asInt(json['target_id']),
        predictionData: _asMap(json['prediction_data']),
        actualData: _asMap(json['actual_data']),
        status: json['status']?.toString() ?? '',
        isCorrect: json['is_correct'] as bool?,
        createdAt: _asDate(json['created_at']),
        targetDate: _asDate(json['target_date']),
        resolvedAt: _asDate(json['resolved_at']),
      );

  @override
  List<Object?> get props => <Object?>[
        id,
        gameType,
        targetType,
        targetId,
        predictionData,
        actualData,
        status,
        isCorrect,
        createdAt,
        targetDate,
        resolvedAt,
      ];
}

class PredictionPage extends Equatable {
  const PredictionPage({
    required this.items,
    required this.hasNext,
    this.after,
  });

  final List<GamePrediction> items;
  final bool hasNext;
  final int? after;

  factory PredictionPage.fromJson(Map<String, dynamic> json) {
    final pagination = _asMap(json['pagination']);
    return PredictionPage(
      items: _mapList(json['contents'], GamePrediction.fromJson),
      hasNext: pagination['has_next'] == true,
      after: _nullableInt(pagination['after']),
    );
  }

  @override
  List<Object?> get props => <Object?>[items, hasNext, after];
}

class Game6Session extends Equatable {
  const Game6Session({
    required this.id,
    required this.weekNumber,
    required this.year,
    required this.questions,
    this.startTime,
    this.endTime,
  });

  final int id;
  final int weekNumber;
  final int year;
  final List<Game6Question> questions;
  final DateTime? startTime;
  final DateTime? endTime;

  factory Game6Session.fromJson(Map<String, dynamic> json) => Game6Session(
        id: _asInt(json['session_id']),
        weekNumber: _asInt(json['week_number']),
        year: _asInt(json['year']),
        questions: _mapList(json['questions'], Game6Question.fromJson),
        startTime: _asDate(json['start_time']),
        endTime: _asDate(json['end_time']),
      );

  @override
  List<Object?> get props =>
      <Object?>[id, weekNumber, year, questions, startTime, endTime];
}

class Game6Question extends Equatable {
  const Game6Question({
    required this.id,
    required this.content,
    required this.options,
    required this.imageUrls,
    required this.explanation,
  });

  final int id;
  final String content;
  final List<GameQuestionOption> options;
  final List<String> imageUrls;
  final String explanation;

  factory Game6Question.fromJson(Map<String, dynamic> json) => Game6Question(
        id: _asInt(json['question_id']),
        content: json['content']?.toString() ?? '',
        options: _mapList(json['options'], GameQuestionOption.fromJson),
        imageUrls: _stringList(json['image_urls']),
        explanation: json['explanation']?.toString() ?? '',
      );

  @override
  List<Object> get props =>
      <Object>[id, content, options, imageUrls, explanation];
}

class GameQuestionOption extends Equatable {
  const GameQuestionOption({required this.key, required this.text});

  final String key;
  final String text;

  factory GameQuestionOption.fromJson(Map<String, dynamic> json) =>
      GameQuestionOption(
        key: json['key']?.toString() ?? '',
        text: json['text']?.toString() ?? '',
      );

  @override
  List<Object> get props => <Object>[key, text];
}

class LeaderboardEntry extends Equatable {
  const LeaderboardEntry({
    required this.rank,
    required this.userId,
    required this.userCode,
    required this.fullName,
    required this.totalPoints,
    required this.isCurrentUser,
    this.avatarUrl,
    this.frameUrl,
  });

  final int rank;
  final int userId;
  final String userCode;
  final String fullName;
  final double totalPoints;
  final bool isCurrentUser;
  final String? avatarUrl;
  final String? frameUrl;

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      LeaderboardEntry(
        rank: _asInt(json['rank']),
        userId: _asInt(json['user_id']),
        userCode: json['user_code']?.toString() ?? '',
        fullName: json['full_name']?.toString() ?? '',
        totalPoints: _asDouble(json['total_points']),
        isCurrentUser: json['is_current_user'] == true,
        avatarUrl: _nullableString(json['avatar_url']),
        frameUrl: _nullableString(json['frame_url']),
      );

  @override
  List<Object?> get props => <Object?>[
        rank,
        userId,
        userCode,
        fullName,
        totalPoints,
        isCurrentUser,
        avatarUrl,
        frameUrl,
      ];
}

class MyRank extends Equatable {
  const MyRank({
    required this.rank,
    required this.totalPoints,
    required this.topPercent,
    required this.totalParticipants,
    required this.fullName,
    this.avatarUrl,
    this.frameUrl,
  });

  final int rank;
  final double totalPoints;
  final double topPercent;
  final int totalParticipants;
  final String fullName;
  final String? avatarUrl;
  final String? frameUrl;

  factory MyRank.fromJson(Map<String, dynamic> json) => MyRank(
        rank: _asInt(json['rank']),
        totalPoints: _asDouble(json['total_points']),
        topPercent: _asDouble(json['top_percent']),
        totalParticipants: _asInt(json['total_participants']),
        fullName: json['full_name']?.toString() ?? '',
        avatarUrl: _nullableString(json['avatar_url']),
        frameUrl: _nullableString(json['frame_url']),
      );

  @override
  List<Object?> get props => <Object?>[
        rank,
        totalPoints,
        topPercent,
        totalParticipants,
        fullName,
        avatarUrl,
        frameUrl,
      ];
}

class LeaderboardPage extends Equatable {
  const LeaderboardPage({
    required this.entries,
    required this.hasNext,
    this.after,
    this.myRank,
  });

  final List<LeaderboardEntry> entries;
  final bool hasNext;
  final int? after;
  final MyRank? myRank;

  factory LeaderboardPage.fromJson(Map<String, dynamic> json) {
    final pagination = _asMap(json['pagination']);
    final rank = _asMap(json['my_rank']);
    return LeaderboardPage(
      entries: _mapList(json['entries'], LeaderboardEntry.fromJson),
      hasNext: pagination['has_next'] == true,
      after: _nullableInt(pagination['after']),
      myRank: rank.isEmpty ? null : MyRank.fromJson(rank),
    );
  }

  @override
  List<Object?> get props => <Object?>[entries, hasNext, after, myRank];
}

class Game1PredictionRequest extends Equatable {
  const Game1PredictionRequest(
      {required this.courseClassId, required this.count});
  final int courseClassId;
  final int count;
  Map<String, dynamic> toJson() => <String, dynamic>{
        'course_class_id': courseClassId,
        'predicted_count': count
      };
  @override
  List<Object> get props => <Object>[courseClassId, count];
}

class Game2PredictionRequest extends Equatable {
  const Game2PredictionRequest({
    required this.sessionId,
    this.llmCount,
    this.humanCount,
  });
  final int sessionId;
  final int? llmCount;
  final int? humanCount;
  Map<String, dynamic> toJson() => <String, dynamic>{
        'session_id': sessionId,
        if (llmCount != null) 'predicted_llm_count': llmCount,
        if (humanCount != null) 'predicted_human_count': humanCount,
      };
  @override
  List<Object?> get props => <Object?>[sessionId, llmCount, humanCount];
}

class Game4PredictionRequest extends Equatable {
  const Game4PredictionRequest(
      {required this.subjectId, required this.bankSize});
  final int subjectId;
  final int bankSize;
  Map<String, dynamic> toJson() => <String, dynamic>{
        'subject_id': subjectId,
        'predicted_bank_size': bankSize
      };
  @override
  List<Object> get props => <Object>[subjectId, bankSize];
}

class Game6SubmitRequest extends Equatable {
  const Game6SubmitRequest(
      {required this.sessionId, required this.questionIds});
  final int sessionId;
  final List<int> questionIds;
  Map<String, dynamic> toJson() => <String, dynamic>{
        'minigame_session_id': sessionId,
        'selected_llm_question_ids': questionIds,
      };
  @override
  List<Object> get props => <Object>[sessionId, questionIds];
}

class ReviewQuestionErrorRequest extends Equatable {
  const ReviewQuestionErrorRequest({required this.confirmed, this.notes});

  final bool confirmed;
  final String? notes;

  Map<String, dynamic> toJson() => <String, dynamic>{
        // The OpenAPI contract currently contains this exact typo.
        'is_comfirmed': confirmed,
        if (notes?.trim().isNotEmpty == true) 'notes': notes!.trim(),
      };

  @override
  List<Object?> get props => <Object?>[confirmed, notes];
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

List<T> _mapList<T>(Object? value, T Function(Map<String, dynamic>) parser) {
  if (value is! List) return <T>[];
  return value
      .whereType<Map>()
      .map((item) => parser(Map<String, dynamic>.from(item)))
      .toList(growable: false);
}

List<String> _stringList(Object? value) => value is List
    ? value
        .map((item) => item?.toString() ?? '')
        .where((item) => item.isNotEmpty)
        .toList()
    : <String>[];

int _asInt(Object? value) =>
    value is num ? value.toInt() : int.tryParse(value?.toString() ?? '') ?? 0;

int? _nullableInt(Object? value) {
  if (value == null) return null;
  return value is num ? value.toInt() : int.tryParse(value.toString());
}

double _asDouble(Object? value) => value is num
    ? value.toDouble()
    : double.tryParse(value?.toString() ?? '') ?? 0;

DateTime? _asDate(Object? value) => DateTime.tryParse(value?.toString() ?? '');

String? _nullableString(Object? value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}
