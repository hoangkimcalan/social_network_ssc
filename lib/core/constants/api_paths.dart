abstract final class ApiPaths {
  static const String apiPrefix = '/api/v1';
  static const String baseUrl = 'https://hieudv.id.vn$apiPrefix';

  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String changePassword = '/auth/change-password';
  static const String refresh = '/auth/refresh';

  static const String currentUser = '/users/me';
  static const String friendRequest = '/friendships/request';
  static const String acceptFriendRequest = '/friendships/accept';
  static const String declineFriendRequest = '/friendships/decline';
  static const String sentFriendRequests = '/friendships/requests/sent';
  static const String receivedFriendRequests = '/friendships/requests/received';
  static const String submissions = '/sessions/my-submissions';
  static const String proposeSession = '/sessions/propose';

  static String userById(int userId) => '/users/$userId';
  static String cancelFriendRequest(int receiverId) =>
      '/friendships/requests/sent/$receiverId';
  static String unfriend(int friendId) => '/friendships/$friendId';
  static String submissionById(int sessionId) => '$submissions/$sessionId';
}
