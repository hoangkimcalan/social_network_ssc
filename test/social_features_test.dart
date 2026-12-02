import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/utilities/content_validator.dart';
import 'package:socialnetwork/modules/friendship/model/friendship_models.dart';
import 'package:socialnetwork/modules/home/cubit/home_state.dart';
import 'package:socialnetwork/modules/post/model/post_models.dart';

void main() {
  test('home navigation follows social app order', () {
    expect(
      HomeTab.values,
      <HomeTab>[
        HomeTab.home,
        HomeTab.friends,
        HomeTab.notifications,
        HomeTab.menu,
      ],
    );
  });

  test('parses a post from activity feed metadata', () {
    final post = SocialPost.fromFeedJson(<String, dynamic>{
      'target_type': 'POST',
      'target_id': 42,
      'actor': <String, dynamic>{
        'user_id': 7,
        'full_name': 'Sinh viên A',
        'role': 'STUDENT',
      },
      'content': <String, dynamic>{
        'description': 'Nội dung bài viết',
        'react_count': 3,
        'comment_count': 2,
        'my_reaction': 'LIKE',
      },
      'created_at': '2026-12-02T05:00:00Z',
    });

    expect(post.postId, 42);
    expect(post.author.userId, 7);
    expect(post.content, 'Nội dung bài viết');
    expect(post.reactedByMe, isTrue);
    expect(post.reactCount, 3);
  });

  test('enforces post and image client limits before a request', () {
    final tooLong = List<String>.filled(501, 'từ').join(' ');
    expect(
      ContentValidator.text(
        value: tooLong,
        maxWords: 500,
        label: 'Bài viết',
      ),
      isNotNull,
    );
    expect(
      ContentValidator.image(
        Uint8List.fromList('GIF89a'.codeUnits),
        'animated.gif',
      ),
      'Ứng dụng không hỗ trợ ảnh động.',
    );
  });

  test('parses incoming and sent friendship parties correctly', () {
    final incoming = FriendRequestItem.fromJson(<String, dynamic>{
      'requester': <String, dynamic>{
        'user_id': 10,
        'full_name': 'Người gửi',
      },
      'mutual_friends_count': 2,
    }, incoming: true);
    final sent = FriendRequestItem.fromJson(<String, dynamic>{
      'receiver': <String, dynamic>{
        'user_id': 11,
        'full_name': 'Người nhận',
      },
    }, incoming: false);

    expect(incoming.user.userId, 10);
    expect(incoming.user.mutualFriends, 2);
    expect(incoming.isIncoming, isTrue);
    expect(sent.user.userId, 11);
    expect(sent.isIncoming, isFalse);
  });
}
