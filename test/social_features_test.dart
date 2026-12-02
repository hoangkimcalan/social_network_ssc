import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:socialnetwork/core/utilities/content_validator.dart';
import 'package:socialnetwork/modules/friendship/model/friendship_models.dart';
import 'package:socialnetwork/modules/home/cubit/home_state.dart';
import 'package:socialnetwork/modules/post/model/post_models.dart';
import 'package:socialnetwork/modules/relationship/model/relationship_models.dart';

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

  test('system post author does not expose a user profile route', () {
    final post = SocialPost.fromFeedJson(<String, dynamic>{
      'target_type': 'POST',
      'target_id': 1155,
      'actor': <String, dynamic>{
        'user_id': 0,
        'full_name': 'Hệ thống',
        'role': 'SYSTEM',
      },
      'content': <String, dynamic>{
        'description': 'Thông báo tự động của hệ thống',
      },
      'created_at': '2026-12-02T15:25:00Z',
    });

    expect(post.author.userId, 0);
    expect(post.author.hasUserProfile, isFalse);
  });

  test('uses feed title when backend omits post description', () {
    final post = SocialPost.fromFeedJson(<String, dynamic>{
      'target_type': 'POST',
      'target_id': 1153,
      'actor': <String, dynamic>{
        'user_id': 67,
        'full_name': 'Hoàng Kim Cả',
        'role': 'STUDENT',
      },
      'content': <String, dynamic>{
        'title': 'Nội dung bài viết kèm ảnh',
        'media_urls': <Map<String, dynamic>>[
          <String, dynamic>{
            'url': 'https://media.example.edu.vn/post.jpg',
            'type': 'IMAGE',
          },
        ],
      },
      'created_at': '2026-12-02T16:38:00Z',
    });

    expect(post.content, 'Nội dung bài viết kèm ảnh');
    expect(post.media.single.url, 'https://media.example.edu.vn/post.jpg');
  });

  test('parses a profile post response with text and media', () {
    final post = SocialPost.fromJson(<String, dynamic>{
      'post_id': 1154,
      'content': 'Bài viết hiển thị trên trang cá nhân',
      'author': <String, dynamic>{
        'user_id': 67,
        'full_name': 'Hoàng Kim Cả',
        'role': 'STUDENT',
      },
      'media_urls': <Map<String, dynamic>>[
        <String, dynamic>{
          'url': 'https://media.example.edu.vn/profile-post.jpg',
          'type': 'IMAGE',
        },
      ],
      'react_count': 2,
      'comment_count': 1,
      'created_at': '2026-12-02T16:38:00Z',
    });

    expect(post.postId, 1154);
    expect(post.content, 'Bài viết hiển thị trên trang cá nhân');
    expect(post.author.userId, 67);
    expect(post.media, hasLength(1));
    expect(post.reactCount, 2);
    expect(post.commentCount, 1);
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

  test('parses follower, following and cursor response contract', () {
    final followers = RelationshipPage.fromJson(<String, dynamic>{
      'items': <Map<String, dynamic>>[
        <String, dynamic>{
          'user_id': 12,
          'full_name': 'Sinh viên theo dõi',
          'following_back': true,
          'friend': false,
          'followed_me_at': '2026-12-02T05:00:00Z',
        },
      ],
      'pagination': <String, dynamic>{'has_next': true},
      'next_cursor': '2026-12-02T05:00:00Z|12',
      'total_followers': 4,
    },
        itemParser: RelationshipUser.fromFollowerJson,
        totalKey: 'total_followers');

    expect(followers.items.single.userId, 12);
    expect(followers.items.single.isFollowing, isTrue);
    expect(followers.items.single.isFollowingMe, isTrue);
    expect(followers.hasNext, isTrue);
    expect(followers.nextCursor, '2026-12-02T05:00:00Z|12');
    expect(followers.total, 4);

    final following = RelationshipUser.fromFollowingJson(<String, dynamic>{
      'user_id': 13,
      'full_name': 'Người đang theo dõi',
      'following_me': false,
      'friend': true,
    });
    expect(following.isFollowing, isTrue);
    expect(following.isFollowingMe, isFalse);
    expect(following.isFriend, isTrue);
  });

  test('parses blocked user without exposing follow state', () {
    final blocked = RelationshipUser.fromBlockedJson(<String, dynamic>{
      'user_id': 20,
      'full_name': 'Tài khoản đã chặn',
      'blocked_at': '2026-12-02T06:00:00Z',
    });

    expect(blocked.userId, 20);
    expect(blocked.isFollowing, isFalse);
    expect(blocked.isFollowingMe, isFalse);
    expect(blocked.relatedAt, '2026-12-02T06:00:00Z');
  });
}
