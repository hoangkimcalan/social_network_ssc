import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';

class NotificationsPlaceholderScreen extends StatelessWidget {
  const NotificationsPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Thông báo')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.notifications_none_rounded,
                  size: 64, color: AppColors.primary),
              SizedBox(height: 12),
              Text('Thông báo sẽ được phát triển ở bước tiếp theo.',
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
