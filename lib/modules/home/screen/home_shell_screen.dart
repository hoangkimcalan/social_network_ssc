import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../friendship/screen/friendship_screen.dart';
import '../../notification/cubit/notification_cubit.dart';
import '../../notification/cubit/notification_state.dart';
import '../../notification/screen/notifications_screen.dart';
import '../../notification/utilities/notification_widgets.dart';
import '../../post/screen/feed_screen.dart';
import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import 'menu_screen.dart';

class HomeShellScreen extends StatelessWidget {
  const HomeShellScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeCubit, HomeState>(
      builder: (context, state) {
        final selectedIndex = state.selectedTab.index;
        return BlocBuilder<NotificationCubit, NotificationState>(
          buildWhen: (previous, current) =>
              previous.unreadCount != current.unreadCount,
          builder: (context, notificationState) {
            return Scaffold(
              body: IndexedStack(
                index: selectedIndex,
                children: const <Widget>[
                  FeedScreen(),
                  FriendshipScreen(),
                  NotificationsScreen(),
                  MenuScreen(),
                ],
              ),
              bottomNavigationBar: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: (index) {
                  final tab = HomeTab.values[index];
                  if (tab == HomeTab.notifications) {
                    unawaited(context.read<NotificationCubit>().refresh());
                  }
                  context.read<HomeCubit>().selectTab(tab);
                },
                destinations: <NavigationDestination>[
                  const NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon: Icon(Icons.home_rounded),
                    label: 'Trang chủ',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.people_outline_rounded),
                    selectedIcon: Icon(Icons.people_rounded),
                    label: 'Bạn bè',
                  ),
                  NavigationDestination(
                    icon: NotificationBadgeIcon(
                      icon: Icons.notifications_outlined,
                      count: notificationState.unreadCount,
                    ),
                    selectedIcon: NotificationBadgeIcon(
                      icon: Icons.notifications_rounded,
                      count: notificationState.unreadCount,
                    ),
                    label: 'Thông báo',
                  ),
                  const NavigationDestination(
                    icon: Icon(Icons.menu_rounded),
                    selectedIcon: Icon(Icons.menu_open_rounded),
                    label: 'Menu',
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
