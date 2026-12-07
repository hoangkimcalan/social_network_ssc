abstract final class ApiPaths {
  static const String apiPrefix = '/api/v1';
  static const String baseUrl = 'https://hieudv.id.vn$apiPrefix';

  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String changePassword = '/auth/change-password';
  static const String refresh = '/auth/refresh';
  static const String nativeLogin = '/auth/native/login';
  static const String nativeLogout = '/auth/native/logout';
  static const String nativeRefresh = '/auth/native/refresh';

  static const String currentUser = '/users/me';
  static const String activityFeeds = '/activity-feeds';
  static const String posts = '/posts';
  static const String myPosts = '/posts/me';
  static const String videoPosts = '/video-posts';
  static const String comments = '/comments';
  static const String reactions = '/react';
  static const String friendships = '/friendships';
  static const String friendRequest = '/friendships/request';
  static const String acceptFriendRequest = '/friendships/accept';
  static const String declineFriendRequest = '/friendships/decline';
  static const String sentFriendRequests = '/friendships/requests/sent';
  static const String receivedFriendRequests = '/friendships/requests/received';
  static const String follows = '/follows';
  static const String followers = '$follows/followers';
  static const String following = '$follows/following';
  static const String blocks = '/blocks';
  static const String globalSearch = '/search';
  static const String savedSearches = '/search/saved';
  static const String reports = '/report';
  static const String reportEvidence = '/report/evidence';
  static const String conversations = '/conversations';
  static const String notifications = '/notifications';
  static const String readAllNotifications = '$notifications/read-all';
  static const String pushSettings = '/settings/push';
  static const String syncFirebaseInstallation = '/devices/fid';
  static const String unregisterFirebaseInstallation =
      '/devices/fid/unregister';
  static const String directConversation = '$conversations/direct';
  static const String conversationPresence = '$conversations/presence';
  static const String realtimeUrl = '$baseUrl/ws';
  static const String submissions = '/sessions/my-submissions';
  static const String proposeSession = '/sessions/propose';
  static const String enrolledCourseClasses =
      '/sessions/my-enrolled-course-classes';
  static const String mediaUpload = '/medias/upload';
  static const String lectureVideoUploads = '/lecturer/medias/lecture-uploads';
  static const String reviewableSessions = '/lecturer/sessions/reviewable';
  static const String approveQuestions = '/lecturer/sessions/approve';
  static const String rejectQuestions = '/lecturer/sessions/reject';
  static const String courseClasses = '/lecturer/course-classes';
  static const String myCourseClasses = '/lecturer/course-classes/my-classes';
  static const String courseClassLecturers =
      '/lecturer/course-classes/lecturers';
  static const String subjects = '/subjects';
  static const String practiceCatalog = '/sessions/practice-catalog';
  static const String lecturerExams = '/lecturer/exams';
  static const String myExams = '$lecturerExams/my-exams';
  static const String generateExam = '$lecturerExams/generate';
  static const String exportQuestions = '/lecturer/questions/export';
  static const String games = '/games';
  static const String gameCheckIn = '$games/check-in';
  static const String gameLeaderboard = '$games/leaderboard';
  static const String myPredictions = '$games/my-predictions';
  static const String game1Classes = '$games/prediction/game-1/classes';
  static const String game1Prediction = '$games/prediction/participants';
  static const String game2Prediction = '$games/prediction/approved-questions';
  static const String game4Prediction = '$games/prediction/bank-size';
  static const String game6ActiveSession = '$games/prediction/active-session';
  static const String game6Submit = '$games/prediction/submit';
  static const String badges = '/badges';
  static const String myBadges = '$badges/me';
  static const String adminBadges = '/admin/badges';
  static const String rebuildLeaderboards = '/admin/leaderboards/rebuild';
  static const String finalizeSemester = '/admin/semesters/finalize-semester';

  static String userById(int userId) => '/users/$userId';
  static String postById(int postId) => '$posts/$postId';
  static String lectureVideoUpload(String uploadId) =>
      '$lectureVideoUploads/$uploadId';
  static String lectureVideoUploadPart(String uploadId, int partNumber) =>
      '${lectureVideoUpload(uploadId)}/parts/$partNumber';
  static String completeLectureVideoUpload(String uploadId) =>
      '${lectureVideoUpload(uploadId)}/complete';
  static String userPosts(int userId) => '/users/$userId/posts';
  static String commentById(int commentId) => '$comments/$commentId';
  static String cancelFriendRequest(int receiverId) =>
      '/friendships/requests/sent/$receiverId';
  static String unfriend(int friendId) => '/friendships/$friendId';
  static String followUser(int targetUserId) => '$follows/$targetUserId';
  static String blockUser(int targetUserId) => '$blocks/$targetUserId';
  static String conversationMessages(int conversationId) =>
      '$conversations/$conversationId/messages';
  static String readNotification(int notificationId) =>
      '$notifications/$notificationId/read';
  static String conversationMembers(int conversationId) =>
      '$conversations/$conversationId/members';
  static String messageById(int messageId) => '/messages/$messageId';
  static String submissionById(int sessionId) => '$submissions/$sessionId';
  static String answerQuestion(int questionId) =>
      '/questions/$questionId/answer';
  static String questionStatistics(int questionId) =>
      '/questions/$questionId/statistics';
  static String rateQuestion(int questionId) => '/questions/$questionId/rate';
  static String questionRatings(int questionId) =>
      '/questions/$questionId/ratings';
  static String reportQuestion(int questionId) =>
      '/questions/$questionId/report';
  static String aiRefineQuestion(int questionId) =>
      '/questions/$questionId/ai-refine';
  static String aiRefineQuestionStream(int questionId) =>
      '/questions/$questionId/ai-refine/stream';
  static String aiApplyQuestion(int questionId) =>
      '/questions/$questionId/ai-apply';
  static String savedSearchById(int savedSearchId) =>
      '$savedSearches/$savedSearchId';
  static String sessionQuestions(int sessionId) =>
      '/sessions/$sessionId/questions';
  static String examById(int examId) => '$lecturerExams/$examId';
  static String exportExam(int examId) => '${examById(examId)}/export';
  static String examBankSummary(int subjectId) =>
      '$lecturerExams/question-bank/$subjectId/summary';
  static String reviewSessionById(int sessionId) =>
      '/lecturer/sessions/$sessionId';
  static String completeQuestionReview(int sessionId) =>
      '${reviewSessionById(sessionId)}/complete-review';
  static String lecturerQuestionById(int questionId) =>
      '/lecturer/questions/$questionId';
  static String retryQuestionDuplicateCheck(int questionId) =>
      '${lecturerQuestionById(questionId)}/retry-duplicate-check';
  static String questionDuplicateMatches(int sessionId, int questionId) =>
      '${reviewSessionById(sessionId)}/questions/$questionId/duplicate-matches';
  static String courseClassById(int courseClassId) =>
      '$courseClasses/$courseClassId';
  static String courseClassStudents(int courseClassId) =>
      '$courseClasses/$courseClassId/students';
  static String subjectTopics(int subjectId) => '$subjects/$subjectId/topics';
  static String managedSubjectTopics(int subjectId) =>
      '/lecturer/subjects/$subjectId/topics';
  static String managedSubjectTopicById(int subjectId, int topicId) =>
      '${managedSubjectTopics(subjectId)}/$topicId';
  static String reviewQuestionError(int questionId, int ratingUserId) =>
      '/questions/$questionId/ratings/$ratingUserId/review-error';
  static String badgeById(int badgeId) => '$badges/$badgeId';
  static String userBadges(int userId) => '$badges/users/$userId';
  static String adminBadgeById(int badgeId) => '$adminBadges/$badgeId';
  static String adminBadgeAccounts(int badgeId) =>
      '${adminBadgeById(badgeId)}/accounts';
  static String grantBadge(int badgeId) => '${adminBadgeById(badgeId)}/grant';
  static String revokeBadge(int badgeId) => '${adminBadgeById(badgeId)}/revoke';
}
