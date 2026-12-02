import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../cubit/conversation_list_cubit.dart';
import '../cubit/conversation_list_state.dart';

class ChatAppBarAction extends StatelessWidget {
  const ChatAppBarAction({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ConversationListCubit, ConversationListState>(
      buildWhen: (previous, current) =>
          previous.totalUnread != current.totalUnread,
      builder: (context, state) {
        final unread = state.totalUnread;
        return IconButton(
          tooltip: 'Tin nhắn',
          onPressed: () async {
            await context.push(AppRoutes.conversations);
            if (context.mounted) {
              await context.read<ConversationListCubit>().load(refresh: true);
            }
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: <Widget>[
              const Icon(Icons.messenger_outline_rounded),
              if (unread > 0)
                Positioned(
                  right: -8,
                  top: -7,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 17),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      unread > 99 ? '99+' : '$unread',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
