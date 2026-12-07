import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utilities/date_time_formatter.dart';
import '../../../core/utilities/network_image_url.dart';
import '../model/post_models.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    required this.url,
    this.radius = 22,
    this.onTap,
    super.key,
  });

  final String? url;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final validImageUrl = isValidNetworkImageUrl(url);
    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primaryLight,
      foregroundImage: validImageUrl ? CachedNetworkImageProvider(url!) : null,
      child: validImageUrl
          ? null
          : Icon(Icons.person_rounded, color: AppColors.primary, size: radius),
    );
    if (onTap == null) return avatar;
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: avatar,
    );
  }
}

class ExpandablePostText extends StatefulWidget {
  const ExpandablePostText(this.text, {super.key});

  final String text;

  @override
  State<ExpandablePostText> createState() => _ExpandablePostTextState();
}

class _ExpandablePostTextState extends State<ExpandablePostText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (widget.text.trim().isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
              text: widget.text, style: DefaultTextStyle.of(context).style),
          maxLines: 4,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: constraints.maxWidth);
        final overflow = painter.didExceedMaxLines;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(widget.text,
                maxLines: _expanded ? null : 4,
                overflow: _expanded ? null : TextOverflow.ellipsis),
            if (overflow && !_expanded)
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.only(top: 3),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: () => setState(() => _expanded = true),
                child: const Text('Xem thêm'),
              ),
          ],
        );
      },
    );
  }
}

class PostMediaGrid extends StatelessWidget {
  const PostMediaGrid({required this.media, this.onImageTap, super.key});

  final List<PostMedia> media;
  final ValueChanged<int>? onImageTap;

  @override
  Widget build(BuildContext context) {
    if (media.isEmpty) return const SizedBox.shrink();
    final visible = media.take(4).toList(growable: false);
    if (visible.length == 1) {
      return AspectRatio(
        aspectRatio: 4 / 3,
        child:
            _PostImage(media: visible.first, onTap: () => onImageTap?.call(0)),
      );
    }
    return AspectRatio(
      aspectRatio: 1,
      child: GridView.builder(
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        itemCount: visible.length,
        itemBuilder: (context, index) => _PostImage(
          media: visible[index],
          onTap: () => onImageTap?.call(index),
        ),
      ),
    );
  }
}

class _PostImage extends StatelessWidget {
  const _PostImage({required this.media, required this.onTap});

  final PostMedia media;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (media.isVideo) {
      return _PostVideoPreview(media: media);
    }
    return InkWell(
      onTap: onTap,
      child: CachedNetworkImage(
        imageUrl: media.url,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        errorWidget: (_, __, ___) => const ColoredBox(
          color: AppColors.background,
          child: Center(child: Icon(Icons.broken_image_outlined)),
        ),
        placeholder: (_, __) => const ColoredBox(
          color: AppColors.background,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

class _PostVideoPreview extends StatelessWidget {
  const _PostVideoPreview({required this.media});

  final PostMedia media;

  @override
  Widget build(BuildContext context) {
    final thumbnail = media.thumbnailUrl;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (thumbnail?.isNotEmpty == true)
          CachedNetworkImage(
            imageUrl: thumbnail!,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorWidget: (_, __, ___) => const ColoredBox(
              color: AppColors.textPrimary,
            ),
          )
        else
          const ColoredBox(color: AppColors.textPrimary),
        const Center(
          child: CircleAvatar(
            radius: 29,
            backgroundColor: AppColors.whiteMuted,
            child: Icon(
              Icons.play_arrow_rounded,
              size: 42,
              color: AppColors.primary,
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 10,
          child: Text(
            media.name ?? 'Video bài giảng',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.white,
              fontWeight: FontWeight.w700,
              shadows: <Shadow>[
                Shadow(color: AppColors.textPrimary, blurRadius: 5),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class PostCard extends StatelessWidget {
  const PostCard({
    required this.post,
    required this.currentUserId,
    required this.onOpen,
    required this.onLike,
    required this.onComment,
    required this.onProfile,
    required this.onImageTap,
    this.onEdit,
    this.onDelete,
    this.onReport,
    super.key,
  });

  final SocialPost post;
  final int currentUserId;
  final VoidCallback onOpen;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback? onProfile;
  final ValueChanged<int> onImageTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final isOwner =
        post.author.hasUserProfile && post.author.userId == currentUserId;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
              child: Row(
                children: <Widget>[
                  UserAvatar(url: post.author.avatarUrl, onTap: onProfile),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: onProfile,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(post.author.fullName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 2),
                          Row(
                            children: <Widget>[
                              Text(DateTimeFormatter.short(post.createdAt),
                                  style: const TextStyle(
                                      color: AppColors.textSecondary,
                                      fontSize: 12)),
                              const SizedBox(width: 4),
                              const Icon(Icons.public,
                                  size: 13, color: AppColors.textSecondary),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (isOwner || onReport != null)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') onEdit?.call();
                        if (value == 'delete') onDelete?.call();
                        if (value == 'report') onReport?.call();
                      },
                      itemBuilder: (_) => <PopupMenuEntry<String>>[
                        if (isOwner)
                          const PopupMenuItem(
                              value: 'edit',
                              child: ListTile(
                                  leading: Icon(Icons.edit_outlined),
                                  title: Text('Chỉnh sửa'))),
                        if (isOwner)
                          const PopupMenuItem(
                              value: 'delete',
                              child: ListTile(
                                  leading: Icon(Icons.delete_outline),
                                  title: Text('Xóa bài viết'))),
                        if (!isOwner && onReport != null)
                          const PopupMenuItem(
                            value: 'report',
                            child: ListTile(
                              leading: Icon(Icons.flag_outlined),
                              title: Text('Báo cáo bài viết'),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            if (post.content.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 12),
                child: ExpandablePostText(post.content),
              ),
            PostMediaGrid(media: post.media, onImageTap: onImageTap),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 9, 14, 4),
              child: Row(
                children: <Widget>[
                  if (post.reactCount > 0) ...<Widget>[
                    const Icon(Icons.thumb_up_rounded,
                        size: 17, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text('${post.reactCount}',
                        style: const TextStyle(color: AppColors.textSecondary)),
                  ],
                  const Spacer(),
                  if (post.commentCount > 0)
                    Text('${post.commentCount} bình luận',
                        style: const TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Divider(height: 1),
            Row(
              children: <Widget>[
                Expanded(
                  child: TextButton.icon(
                    onPressed: onLike,
                    icon: Icon(post.reactedByMe
                        ? Icons.thumb_up_rounded
                        : Icons.thumb_up_outlined),
                    label: const Text('Thích'),
                    style: TextButton.styleFrom(
                        foregroundColor: post.reactedByMe
                            ? AppColors.primary
                            : AppColors.textSecondary),
                  ),
                ),
                Expanded(
                  child: TextButton.icon(
                    onPressed: onComment,
                    icon: const Icon(Icons.chat_bubble_outline_rounded),
                    label: const Text('Bình luận'),
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
