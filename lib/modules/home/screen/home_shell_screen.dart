import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../profile/screen/profile_screen.dart';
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
        return Scaffold(
          body: IndexedStack(
            index: selectedIndex,
            children: const <Widget>[
              ProfileScreen(),
              MenuScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              context.read<HomeCubit>().selectTab(HomeTab.values[index]);
            },
            destinations: const <NavigationDestination>[
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_rounded),
                selectedIcon: Icon(Icons.menu_open_rounded),
                label: 'Menu',
              ),
            ],
          ),
        );
      },
    );
  }
}
