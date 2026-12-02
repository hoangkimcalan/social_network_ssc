import '../../../core/constants/api_client.dart';
import '../../../core/constants/api_envelope.dart';
import '../../../core/constants/api_paths.dart';
import '../model/gamification_models.dart';

class GamificationRepository {
  const GamificationRepository(this._apiClient);

  final ApiClient _apiClient;

  Future<CheckInStatus> getCheckInStatus() async {
    final response = await _apiClient.get(ApiPaths.gameCheckIn);
    return CheckInStatus.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<CheckInResult> checkIn() async {
    final response = await _apiClient.post(ApiPaths.gameCheckIn);
    return CheckInResult.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<List<PredictionCourseClass>> getGame1Classes() async {
    final response = await _apiClient.get(ApiPaths.game1Classes);
    return ApiEnvelope.fromJson(response)
        .requireDataList()
        .whereType<Map>()
        .map((item) => PredictionCourseClass.fromJson(
              Map<String, dynamic>.from(item),
            ))
        .toList(growable: false);
  }

  Future<GamePrediction> submitGame1(Game1PredictionRequest request) async {
    final response = await _apiClient.post(
      ApiPaths.game1Prediction,
      data: request.toJson(),
    );
    return GamePrediction.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<GamePrediction> submitGame2(Game2PredictionRequest request) async {
    final response = await _apiClient.post(
      ApiPaths.game2Prediction,
      data: request.toJson(),
    );
    return GamePrediction.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<GamePrediction> submitGame4(Game4PredictionRequest request) async {
    final response = await _apiClient.post(
      ApiPaths.game4Prediction,
      data: request.toJson(),
    );
    return GamePrediction.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<Game6Session> getActiveGame6() async {
    final response = await _apiClient.get(ApiPaths.game6ActiveSession);
    return Game6Session.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<GamePrediction> submitGame6(Game6SubmitRequest request) async {
    final response = await _apiClient.post(
      ApiPaths.game6Submit,
      data: request.toJson(),
    );
    return GamePrediction.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<PredictionPage> getMyPredictions({
    int? after,
    int? before,
    int limit = 10,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.myPredictions,
      queryParameters: <String, dynamic>{
        if (after != null) 'after': after,
        if (before != null) 'before': before,
        'limit': limit,
      },
    );
    return PredictionPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<LeaderboardPage> getLeaderboard({
    String period = 'SEMESTER',
    int? subjectId,
    int? after,
    int? before,
    int limit = 20,
  }) async {
    final response = await _apiClient.get(
      ApiPaths.gameLeaderboard,
      queryParameters: <String, dynamic>{
        'period': period,
        if (subjectId != null) 'subject_id': subjectId,
        if (after != null) 'after': after,
        if (before != null) 'before': before,
        'limit': limit,
      },
    );
    return LeaderboardPage.fromJson(
      ApiEnvelope.fromJson(response).requireDataMap(),
    );
  }

  Future<void> reviewQuestionError({
    required int questionId,
    required int ratingUserId,
    required ReviewQuestionErrorRequest request,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.reviewQuestionError(questionId, ratingUserId),
      data: request.toJson(),
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> rebuildLeaderboard({
    required String type,
    int? subjectId,
  }) async {
    final response = await _apiClient.post(
      ApiPaths.rebuildLeaderboards,
      data: <String, dynamic>{
        'type': type,
        if (subjectId != null) 'subject_id': subjectId,
      },
    );
    ApiEnvelope.fromJson(response).requireSuccess();
  }

  Future<void> finalizeSemester() async {
    final response = await _apiClient.post(ApiPaths.finalizeSemester);
    ApiEnvelope.fromJson(response).requireSuccess();
  }
}
