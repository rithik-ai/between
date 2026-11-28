import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../shared/models/companion_model.dart';
import '../../../../shared/models/user_model.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../companions/presentation/controllers/companions_controller.dart';

class FriendsScreen extends ConsumerStatefulWidget {
  const FriendsScreen({super.key});

  @override
  ConsumerState<FriendsScreen> createState() => _FriendsScreenState();
}

class _FriendsScreenState extends ConsumerState<FriendsScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  List<UserModel> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() => _isSearching = true);
    try {
      final results = await ref.read(companionsNotifierProvider.notifier).searchUsers(query.trim());
      if (mounted) {
        setState(() {
          _searchResults = results;
          _isSearching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _showAddFriendDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceSecondary,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final usernameController = TextEditingController();
        bool isSubmitting = false;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Send Friend Request', style: AppTypography.titleLarge),
                      IconButton(
                        icon: const Icon(LucideIcons.x, size: 20),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Enter the exact username of the person you want to connect with.',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    controller: usernameController,
                    label: 'Username',
                    hintText: 'e.g. elena',
                    prefixIcon: const Icon(LucideIcons.atSign, size: 18, color: AppColors.textTertiary),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: AppButton(
                      text: 'Send Request',
                      isLoading: isSubmitting,
                      onPressed: () async {
                        final username = usernameController.text.trim();
                        if (username.isEmpty) return;

                        setSheetState(() => isSubmitting = true);
                        try {
                          await ref.read(companionsNotifierProvider.notifier).sendRequest(username);
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Friend request sent successfully'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          }
                        } catch (e) {
                          setSheetState(() => isSubmitting = false);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(e.toString().replaceAll('Exception: ', '')),
                                backgroundColor: AppColors.error,
                              ),
                            );
                          }
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final friendsAsync = ref.watch(companionsListProvider);
    final requestsAsync = ref.watch(companionRequestsProvider);
    final currentUserId = ref.watch(authStateProvider).value?.id ?? 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'BETWEEN CIRCLE',
              style: AppTypography.monoMeta.copyWith(
                fontSize: 9,
                letterSpacing: 1.8,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 2),
            Text('Friends & Requests', style: AppTypography.displaySmall.copyWith(fontSize: 22)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.userPlus, size: 20, color: AppColors.accent),
            tooltip: 'Add Friend',
            onPressed: _showAddFriendDialog,
          ),
          const SizedBox(width: 8),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          indicatorWeight: 2,
          labelColor: AppColors.accent,
          unselectedLabelColor: AppColors.textTertiary,
          labelStyle: AppTypography.titleSmall.copyWith(fontSize: 13),
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Friends'),
                  friendsAsync.when(
                    data: (f) => f.isEmpty ? const SizedBox.shrink() : Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('${f.length}', style: AppTypography.monoMeta.copyWith(fontSize: 10)),
                    ),
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Received'),
                  requestsAsync.when(
                    data: (reqs) {
                      final incoming = reqs.where((r) => r.receiverId == currentUserId && r.status == 'pending').length;
                      if (incoming == 0) return const SizedBox.shrink();
                      return Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.accent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$incoming', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.textInverse, fontWeight: FontWeight.bold)),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Sent'),
                  requestsAsync.when(
                    data: (reqs) {
                      final sent = reqs.where((r) => r.senderId == currentUserId && r.status == 'pending').length;
                      if (sent == 0) return const SizedBox.shrink();
                      return Container(
                        margin: const EdgeInsets.only(left: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRaised,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text('$sent', style: AppTypography.monoMeta.copyWith(fontSize: 10)),
                      );
                    },
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Global Search bar
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _performSearch,
              style: AppTypography.bodyMedium,
              decoration: InputDecoration(
                hintText: 'Search people by name or @username...',
                hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.textTertiary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(LucideIcons.x, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          _performSearch('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: AppColors.surfaceSecondary,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),

          // Show search results if searching, otherwise tabs
          if (_searchController.text.isNotEmpty)
            Expanded(
              child: _isSearching
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent))
                  : _searchResults.isEmpty
                      ? const AppEmptyState(
                          icon: LucideIcons.searchX,
                          title: 'No users found',
                          description: 'Try searching with a different name or username',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          itemCount: _searchResults.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final user = _searchResults[index];
                            final isMe = user.id == currentUserId;

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: AppColors.surfaceRaised,
                                    backgroundImage: user.avatarUrl != null
                                        ? NetworkImage('${AppConfig.mediaBaseUrl}${user.avatarUrl}')
                                        : null,
                                    child: user.avatarUrl == null
                                        ? Text(
                                            user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
                                            style: AppTypography.titleSmall.copyWith(color: AppColors.accent),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(user.displayName, style: AppTypography.titleSmall),
                                        Text('@${user.username}', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
                                        if (user.bio != null && user.bio!.isNotEmpty)
                                          Text(
                                            user.bio!,
                                            style: AppTypography.bodySmall.copyWith(fontSize: 12, color: AppColors.textSecondary),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (!isMe)
                                    IconButton(
                                      icon: const Icon(LucideIcons.userPlus, size: 20, color: AppColors.accent),
                                      onPressed: () async {
                                        try {
                                          await ref.read(companionsNotifierProvider.notifier).sendRequest(user.username);
                                          if (mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text('Request sent to @${user.username}'), backgroundColor: AppColors.success),
                                            );
                                          }
                                        } catch (e) {
                                          if (mounted) {
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: AppColors.error),
                                            );
                                          }
                                        }
                                      },
                                    ),
                                ],
                              ),
                            );
                          },
                        ),
            )
          else
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  // Tab 1: Friends
                  RefreshIndicator(
                    color: AppColors.accent,
                    onRefresh: () async => ref.invalidate(companionsListProvider),
                    child: friendsAsync.when(
                      data: (friends) {
                        if (friends.isEmpty) {
                          return const AppEmptyState(
                            icon: LucideIcons.users,
                            title: 'No friends yet',
                            description: 'Connect with people by searching their username or tapping + above.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: friends.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final friend = friends[index];
                            final u = friend.companionUser;
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: AppColors.surfaceRaised,
                                    backgroundImage: u.avatarUrl != null
                                        ? NetworkImage('${AppConfig.mediaBaseUrl}${u.avatarUrl}')
                                        : null,
                                    child: u.avatarUrl == null
                                        ? Text(
                                            u.displayName.isNotEmpty ? u.displayName[0].toUpperCase() : '?',
                                            style: AppTypography.titleSmall.copyWith(color: AppColors.accent),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(u.displayName, style: AppTypography.titleSmall),
                                        Text('@${u.username}', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    icon: const Icon(LucideIcons.moreVertical, size: 18, color: AppColors.textTertiary),
                                    color: AppColors.surfaceRaised,
                                    onSelected: (val) async {
                                      if (val == 'remove') {
                                        final confirm = await showDialog<bool>(
                                          context: context,
                                          builder: (_) => AlertDialog(
                                            backgroundColor: AppColors.surfaceRaised,
                                            title: const Text('Remove Friend', style: TextStyle(color: AppColors.textPrimary)),
                                            content: Text('Remove @${u.username} from your circle? They will no longer see your private posts.',
                                                style: const TextStyle(color: AppColors.textSecondary)),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, false),
                                                child: const Text('Cancel', style: TextStyle(color: AppColors.textTertiary)),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(context, true),
                                                child: const Text('Remove', style: TextStyle(color: AppColors.error)),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (confirm == true) {
                                          await ref.read(companionsNotifierProvider.notifier).removeCompanion(friend.companionId);
                                        }
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      const PopupMenuItem(
                                        value: 'remove',
                                        child: Row(
                                          children: [
                                            Icon(LucideIcons.userMinus, size: 16, color: AppColors.error),
                                            SizedBox(width: 8),
                                            Text('Remove Friend', style: TextStyle(color: AppColors.error, fontSize: 13)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                      error: (e, _) => Center(child: Text('Error: $e')),
                    ),
                  ),

                  // Tab 2: Received Requests
                  RefreshIndicator(
                    color: AppColors.accent,
                    onRefresh: () async => ref.invalidate(companionRequestsProvider),
                    child: requestsAsync.when(
                      data: (reqs) {
                        final received = reqs.where((r) => r.receiverId == currentUserId && r.status == 'pending' && r.sender != null).toList();
                        if (received.isEmpty) {
                          return const AppEmptyState(
                            icon: LucideIcons.userCheck,
                            title: 'No pending requests',
                            description: 'When people send you friend requests, they will appear here.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: received.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final req = received[index];
                            final sender = req.sender!;
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: AppColors.surfaceRaised,
                                    backgroundImage: sender.avatarUrl != null
                                        ? NetworkImage('${AppConfig.mediaBaseUrl}${sender.avatarUrl}')
                                        : null,
                                    child: sender.avatarUrl == null
                                        ? Text(
                                            sender.displayName.isNotEmpty ? sender.displayName[0].toUpperCase() : '?',
                                            style: AppTypography.titleSmall.copyWith(color: AppColors.accent),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(sender.displayName, style: AppTypography.titleSmall),
                                        Text('@${sender.username}', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(LucideIcons.check, size: 20, color: AppColors.success),
                                    onPressed: () async {
                                      await ref.read(companionsNotifierProvider.notifier).acceptRequest(req.id);
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Accepted @${sender.username}'), backgroundColor: AppColors.success),
                                        );
                                      }
                                    },
                                  ),
                                  IconButton(
                                    icon: const Icon(LucideIcons.x, size: 20, color: AppColors.error),
                                    onPressed: () async {
                                      await ref.read(companionsNotifierProvider.notifier).rejectRequest(req.id);
                                    },
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                      error: (e, _) => Center(child: Text('Error: $e')),
                    ),
                  ),

                  // Tab 3: Sent Requests
                  RefreshIndicator(
                    color: AppColors.accent,
                    onRefresh: () async => ref.invalidate(companionRequestsProvider),
                    child: requestsAsync.when(
                      data: (reqs) {
                        final sent = reqs.where((r) => r.senderId == currentUserId && r.status == 'pending' && r.receiver != null).toList();
                        if (sent.isEmpty) {
                          return const AppEmptyState(
                            icon: LucideIcons.send,
                            title: 'No sent requests',
                            description: 'Requests you send to other users will be listed here until they respond.',
                          );
                        }
                        return ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          itemCount: sent.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 8),
                          itemBuilder: (context, index) {
                            final req = sent[index];
                            final receiver = req.receiver!;
                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: Row(
                                children: [
                                  CircleAvatar(
                                    radius: 22,
                                    backgroundColor: AppColors.surfaceRaised,
                                    backgroundImage: receiver.avatarUrl != null
                                        ? NetworkImage('${AppConfig.mediaBaseUrl}${receiver.avatarUrl}')
                                        : null,
                                    child: receiver.avatarUrl == null
                                        ? Text(
                                            receiver.displayName.isNotEmpty ? receiver.displayName[0].toUpperCase() : '?',
                                            style: AppTypography.titleSmall.copyWith(color: AppColors.accent),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(receiver.displayName, style: AppTypography.titleSmall),
                                        Text('@${receiver.username} • Pending', style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.accent)),
                                      ],
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () async {
                                      await ref.read(companionsNotifierProvider.notifier).cancelRequest(req.id);
                                      if (mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Request cancelled'), backgroundColor: AppColors.surfaceRaised),
                                        );
                                      }
                                    },
                                    child: Text('Cancel', style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary)),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
                      error: (e, _) => Center(child: Text('Error: $e')),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
