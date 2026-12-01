abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String home = '/home';
  static const String profile = '/profile';
  static const String changePassword = '/change-password';
  static const String editProfile = '/profile/edit';
  static const String submissions = '/submissions';
  static const String proposeSubmission = '/submissions/propose';

  static String publicProfile(int userId) => '/profile/$userId';
  static String submissionDetail(int sessionId) => '/submissions/$sessionId';
}
