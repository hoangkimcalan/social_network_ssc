abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String changePassword = '/change-password';
  static const String editProfile = '/profile/edit';
  static const String submissions = '/submissions';
  static const String proposeSubmission = '/submissions/propose';
  static const String questionReviews = '/question-reviews';
  static const String courseClasses = '/course-classes';
  static const String createCourseClass = '/course-classes/create';
  static const String subjectCatalog = '/subjects';
  static const String practiceCatalog = '/practice';
  static const String exams = '/exams';
  static const String generateExam = '/exams/generate';
  static const String exportQuestionBank = '/exams/export-questions';
  static const String gamification = '/gamification';
  static const String badges = '/badges';

  static String publicProfile(int userId) => '/profile/$userId';
  static String submissionDetail(int sessionId) => '/submissions/$sessionId';
  static String editSubmission(int sessionId) => '/submissions/$sessionId/edit';
  static String questionReviewDetail(int sessionId) =>
      '$questionReviews/$sessionId';
  static String editReviewQuestion(int sessionId, int questionId) =>
      '${questionReviewDetail(sessionId)}/questions/$questionId/edit';
  static String questionDuplicateMatches(int sessionId, int questionId) =>
      '${questionReviewDetail(sessionId)}/questions/$questionId/duplicate-matches';
  static String courseClassDetail(int courseClassId) =>
      '$courseClasses/$courseClassId';
  static String subjectTopics(int subjectId) =>
      '$subjectCatalog/$subjectId/topics';
  static String manageSubjectTopics(int subjectId) =>
      '${subjectTopics(subjectId)}/manage';
  static String practiceSession(int sessionId) => '$practiceCatalog/$sessionId';
  static String examDetail(int examId) => '$exams/$examId';
}
