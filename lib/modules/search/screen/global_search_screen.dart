import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../auth/cubit/auth_cubit.dart';
import '../../post/utilities/post_widgets.dart';
import '../cubit/search_cubit.dart';
import '../cubit/search_state.dart';
import '../model/search_models.dart';

class GlobalSearchScreen extends StatefulWidget {
  const GlobalSearchScreen({super.key});

  @override
  State<GlobalSearchScreen> createState() => _GlobalSearchScreenState();
}

class _GlobalSearchScreenState extends State<GlobalSearchScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    context.read<SearchCubit>().loadSuggestions();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.extentAfter < 400) {
      context.read<SearchCubit>().loadMore();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm kiếm')),
      body: BlocBuilder<SearchCubit, SearchState>(
        builder: (context, state) => Column(
          children: <Widget>[
            Material(
              color: AppColors.surface,
              elevation: 1,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
                child: Column(
                  children: <Widget>[
                    TextField(
                      controller: _controller,
                      autofocus: true,
                      textInputAction: TextInputAction.search,
                      onChanged: _onQueryChanged,
                      onSubmitted: _submit,
                      decoration: InputDecoration(
                        hintText: 'Tìm người dùng hoặc bài viết…',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _controller.text.isEmpty
                            ? null
                            : IconButton(
                                onPressed: _clear,
                                icon: const Icon(Icons.close_rounded),
                              ),
                        filled: true,
                        fillColor: AppColors.background,
                        isDense: true,
                        border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(24)),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    if (_controller.text.trim().isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      TabBar(
                        controller: _tabController,
                        onTap: _changeTab,
                        labelColor: AppColors.primary,
                        unselectedLabelColor: AppColors.textSecondary,
                        indicatorColor: AppColors.primary,
                        indicatorSize: TabBarIndicatorSize.tab,
                        tabs: const <Widget>[
                          Tab(
                            icon: Icon(Icons.person_search_outlined),
                            text: 'Người dùng',
                          ),
                          Tab(
                            icon: Icon(Icons.article_outlined),
                            text: 'Bài viết',
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Expanded(child: _content(state)),
          ],
        ),
      ),
    );
  }

  Widget _content(SearchState state) {
    if (_controller.text.trim().isNotEmpty &&
        _controller.text.trim().length < 2) {
      return const _MessageState(
        icon: Icons.manage_search_rounded,
        message: 'Nhập ít nhất 2 ký tự để tìm kiếm.',
      );
    }
    if (state.status == SearchStatus.initial) {
      return _Suggestions(
        saved: state.saved,
        trending: state.trending,
        onSelect: _selectQuery,
        onDelete: context.read<SearchCubit>().deleteSaved,
      );
    }
    if (state.status == SearchStatus.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.status == SearchStatus.failure && state.items.isEmpty) {
      return _MessageState(
        icon: Icons.search_off_rounded,
        message: state.message ?? 'Không thể tìm kiếm lúc này.',
      );
    }
    if (state.items.isEmpty) {
      return const _MessageState(
        icon: Icons.manage_search_rounded,
        message: 'Không tìm thấy kết quả phù hợp.',
      );
    }
    return ListView.separated(
      controller: _scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: state.items.length + (state.isLoadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const Divider(height: 1, indent: 74),
      itemBuilder: (context, index) {
        if (index == state.items.length) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final item = state.items[index];
        return ListTile(
          onTap: () => _open(item),
          leading: item.imageUrl != null
              ? UserAvatar(url: item.imageUrl, radius: 23)
              : CircleAvatar(
                  backgroundColor: AppColors.primaryLight,
                  foregroundColor: AppColors.primary,
                  child: Icon(_icon(item.type)),
                ),
          title: Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: item.subtitle.isEmpty
              ? Text(item.type.label)
              : Text(
                  item.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: const Icon(Icons.chevron_right_rounded),
        );
      },
    );
  }

  void _selectQuery(String query) {
    _controller.text = query;
    _controller.selection = TextSelection.collapsed(offset: query.length);
    setState(() {});
    _submit(query);
  }

  void _onQueryChanged(String value) {
    setState(() {});
    context.read<SearchCubit>().queryChanged(value);
  }

  void _submit(String value) {
    FocusScope.of(context).unfocus();
    context.read<SearchCubit>().submit(
          value,
          type: _tabController.index == 0
              ? SearchEntityType.user
              : SearchEntityType.post,
        );
  }

  void _changeTab(int index) {
    context.read<SearchCubit>().changeType(
          index == 0 ? SearchEntityType.user : SearchEntityType.post,
        );
  }

  void _clear() {
    _controller.clear();
    _tabController.index = 0;
    setState(() {});
    context.read<SearchCubit>().queryChanged('');
  }

  void _open(GlobalSearchItem item) {
    final currentUserId = context.read<AuthCubit>().state.session?.userId ?? 0;
    final route = switch (item.type) {
      SearchEntityType.user => item.targetId == currentUserId
          ? AppRoutes.profile
          : AppRoutes.publicProfile(item.targetId),
      SearchEntityType.post => AppRoutes.postDetail(item.targetId),
      SearchEntityType.question => AppRoutes.practiceSession(item.sessionId),
      SearchEntityType.session => AppRoutes.submissionDetail(item.targetId),
      SearchEntityType.subject => AppRoutes.subjectTopics(item.targetId),
      SearchEntityType.all => null,
    };
    if (route != null && item.targetId > 0) context.push(route);
  }

  IconData _icon(SearchEntityType type) => switch (type) {
        SearchEntityType.post => Icons.article_outlined,
        SearchEntityType.user => Icons.person_outline_rounded,
        SearchEntityType.question => Icons.quiz_outlined,
        SearchEntityType.session => Icons.fact_check_outlined,
        SearchEntityType.subject => Icons.menu_book_outlined,
        SearchEntityType.all => Icons.search_rounded,
      };
}

class _Suggestions extends StatelessWidget {
  const _Suggestions({
    required this.saved,
    required this.trending,
    required this.onSelect,
    required this.onDelete,
  });

  final List<SavedSearch> saved;
  final List<String> trending;
  final ValueChanged<String> onSelect;
  final ValueChanged<int> onDelete;

  @override
  Widget build(BuildContext context) {
    if (saved.isEmpty && trending.isEmpty) {
      return const _MessageState(
        icon: Icons.travel_explore_rounded,
        message: 'Nhập ít nhất 2 ký tự để tìm kiếm toàn hệ thống.',
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        if (saved.isNotEmpty) ...<Widget>[
          const Text('Tìm kiếm gần đây',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          ...saved.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              onTap: () => onSelect(item.query),
              leading: const Icon(Icons.history_rounded),
              title: Text(item.query),
              trailing: IconButton(
                tooltip: 'Xóa khỏi lịch sử',
                onPressed: () => onDelete(item.id),
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          ),
        ],
        if (trending.isNotEmpty) ...<Widget>[
          const SizedBox(height: 12),
          const Text('Từ khóa thịnh hành',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: trending
                .map((query) => ActionChip(
                      avatar: const Icon(Icons.trending_up_rounded, size: 18),
                      label: Text(query),
                      onPressed: () => onSelect(query),
                    ))
                .toList(growable: false),
          ),
        ],
      ],
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 52, color: AppColors.textSecondary),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
}
