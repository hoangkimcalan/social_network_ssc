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
  static const String friendRequest = '/friendships/request';
  static const String acceptFriendRequest = '/friendships/accept';
  static const String declineFriendRequest = '/friendships/decline';
  static const String sentFriendRequests = '/friendships/requests/sent';
  static const String receivedFriendRequests = '/friendships/requests/received';
  static const String submissions = '/sessions/my-submissions';
  static const String proposeSession = '/sessions/propose';
  static const String enrolledCourseClasses =
      '/sessions/my-enrolled-course-classes';
  static const String mediaUpload = '/medias/upload';
  static const String reviewableSessions = '/lecturer/sessions/reviewable';
  static const String approveQuestions = '/lecturer/sessions/approve';
  static const String rejectQuestions = '/lecturer/sessions/reject';
  static const String courseClasses = '/lecturer/course-classes';
  static const String myCourseClasses = '/lecturer/course-classes/my-classes';
  static const String courseClassLecturers =
      '/lecturer/course-classes/lecturers';
  static const String subjects = '/subjects';

  static String userById(int userId) => '/users/$userId';
  static String cancelFriendRequest(int receiverId) =>
      '/friendships/requests/sent/$receiverId';
  static String unfriend(int friendId) => '/friendships/$friendId';
  static String submissionById(int sessionId) => '$submissions/$sessionId';
  static String answerQuestion(int questionId) =>
      '/questions/$questionId/answer';
  static String questionStatistics(int questionId) =>
      '/questions/$questionId/statistics';
  static String rateQuestion(int questionId) => '/questions/$questionId/rate';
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
}
