import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/constants/app_routes.dart';
import 'package:socialnetwork/modules/notification/model/notification_models.dart';
import 'package:socialnetwork/modules/notification/utilities/notification_navigation.dart';

void main() {
  test('maps REST notification target to an internal GoRouter route', () {
    const postTarget = NotificationTarget(type: 'POST', targetId: 1155);
    const sessionTarget = NotificationTarget(type: 'SESSION', targetId: 52);

    expect(
      NotificationNavigation.fromTarget(postTarget, isLecturer: false),
      AppRoutes.postDetail(1155),
    );
    expect(
      NotificationNavigation.fromTarget(sessionTarget, isLecturer: true),
      AppRoutes.questionReviewDetail(52),
    );
    expect(
      NotificationNavigation.fromTarget(sessionTarget, isLecturer: false),
      AppRoutes.submissionDetail(52),
    );
  });

  test('accepts common FCM target payload variants', () {
    expect(
      NotificationNavigation.fromRemoteData(
        <String, dynamic>{'post_id': '1155'},
        isLecturer: false,
      ),
      AppRoutes.postDetail(1155),
    );
    expect(
      NotificationNavigation.fromRemoteData(
        <String, dynamic>{
          'target': '{"type":"USER","target_id":67}',
        },
        isLecturer: false,
      ),
      AppRoutes.publicProfile(67),
    );
  });

  test('rejects external and malformed routes from push payload', () {
    expect(
      NotificationNavigation.fromRemoteData(
        <String, dynamic>{'url': 'https://example.com/phishing'},
        isLecturer: false,
      ),
      isNull,
    );
    expect(
      NotificationNavigation.fromRemoteData(
        <String, dynamic>{'route': '/users/delete-all'},
        isLecturer: true,
      ),
      isNull,
    );
  });
}
