import 'package:equatable/equatable.dart';

import '../model/post_models.dart';

enum PostDetailStatus { initial, loading, success, failure }

enum PostDetailAction { none, comment, deleteComment, like, deletePost }

class PostDetailState extends Equatable {
  const PostDetailState({
    this.status = PostDetailStatus.initial,
    this.action = PostDetailAction.none,
    this.postsDeleted = false,
    this.comments = const <PostComment>[],
    this.isLoadingMore = false,
    this.hasNext = false,
    this.post,
    this.after,
    this.replyingTo,
    this.message,
  });

  final PostDetailStatus status;
  final PostDetailAction action;
  final bool postsDeleted;
  final SocialPost? post;
  final List<PostComment> comments;
  final bool isLoadingMore;
  final bool hasNext;
  final String? after;
  final PostComment? replyingTo;
  final String? message;

  bool get isActionLoading => action != PostDetailAction.none;

  PostDetailState copyWith({
    PostDetailStatus? status,
    PostDetailAction? action,
    bool? postsDeleted,
    SocialPost? post,
    List<PostComment>? comments,
    bool? isLoadingMore,
    bool? hasNext,
    String? after,
    PostComment? replyingTo,
    String? message,
    bool clearReply = false,
    bool clearMessage = false,
  }) {
    return PostDetailState(
      status: status ?? this.status,
      action: action ?? this.action,
      postsDeleted: postsDeleted ?? this.postsDeleted,
      post: post ?? this.post,
      comments: comments ?? this.comments,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      hasNext: hasNext ?? this.hasNext,
      after: after ?? this.after,
      replyingTo: clearReply ? null : replyingTo ?? this.replyingTo,
      message: clearMessage ? null : message ?? this.message,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        status,
        action,
        postsDeleted,
        post,
        comments,
        isLoadingMore,
        hasNext,
        after,
        replyingTo,
        message,
      ];
}
