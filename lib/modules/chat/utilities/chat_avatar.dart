import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class ChatAvatar extends StatelessWidget {
  const ChatAvatar({
    required this.imageUrl,
    this.radius = 24,
    this.active = false,
    super.key,
  });

  final String? imageUrl;
  final double radius;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: radius * 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.primaryLight,
            foregroundImage:
                imageUrl?.isNotEmpty == true ? NetworkImage(imageUrl!) : null,
            child: imageUrl?.isNotEmpty == true
                ? null
                : Icon(
                    Icons.person_rounded,
                    color: AppColors.primary,
                    size: radius,
                  ),
          ),
          if (active)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: AppColors.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.white, width: 2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
