import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/archival_badge.dart';
import '../../../../shared/models/companion_model.dart';
import '../../../../shared/models/user_model.dart';
import '../controllers/companions_controller.dart';

class CompanionsScreen extends ConsumerStatefulWidget {
  const CompanionsScreen({super.key});

  @override
  ConsumerState<CompanionsScreen> createState() => _CompanionsScreenState();
}

class _CompanionsScreenState extends ConsumerState<CompanionsScreen> with SingleTickerProviderStateMixin {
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

  Future<void> _sendRequest(String username) async {
    try {
      await ref.read(companionsNotifierProvider.notifier).sendRequest(username);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Companion request sent to @$username')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final companionsAsync = ref.watch(companionsListProvider);
    final requestsAsync = ref.watch(companionRequestsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Companions', style: AppTypography.displaySmall),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppColors.accent,
          indicatorWeight: 2,
          labelColor: AppColors.textPrimary,
          unselectedLabelColor: AppColors.textTertiary,
          labelStyle: AppTypography.monoLabel,
          tabs: const [
            Tab(text: 'CIRCLE'),
            Tab(text: 'REQUESTS'),
            Tab(text: 'CONNECT'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // Tab 1: Active Companions
          RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async => ref.invalidate(companionsListProvider),
            child: companionsAsync.when(
              data: (list) {
                if (list.isEmpty) {
                  return AppEmptyState(
                    icon: LucideIcons.users,
                    title: 'No companions yet',
                    description: 'Companions are people you trust to see your selected memories.',
                    actionLabel: 'Connect with Someone',
                    onAction: () => _tabController.animateTo(2),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  itemCount: list.length,
                  itemBuilder: (ctx, i) {
                    final item = list[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: AppCard(
                        onTap: () => context.push('/companions/${item.companionId}'),
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: AppColors.surfaceRaised,
                              child: Text(
                                item.companionUser.displayName.isNotEmpty
                                    ? item.companionUser.displayName[0].toUpperCase()
                                    : '?',
                                style: AppTypography.titleMedium.copyWith(color: AppColors.accent),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.companionUser.displayName, style: AppTypography.titleSmall),
                                  Text('@${item.companionUser.username}', style: AppTypography.monoMeta),
                                ],
                              ),
                            ),
                            const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.textTertiary),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),

          // Tab 2: Requests
          RefreshIndicator(
            color: AppColors.accent,
            onRefresh: () async => ref.invalidate(companionRequestsProvider),
            child: requestsAsync.when(
              data: (requests) {
                if (requests.isEmpty) {
                  return const AppEmptyState(
                    icon: LucideIcons.inbox,
                    title: 'No pending requests',
                    description: 'Incoming and outgoing companion invites appear here.',
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  itemCount: requests.length,
                  itemBuilder: (ctx, i) {
                    final req = requests[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: AppColors.surfaceRaised,
                                  child: Text(
                                    req.sender?.displayName.isNotEmpty == true
                                        ? req.sender!.displayName[0].toUpperCase()
                                        : '?',
                                    style: AppTypography.titleSmall.copyWith(color: AppColors.accent),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(req.sender?.displayName ?? 'Companion', style: AppTypography.titleSmall),
                                      Text('@${req.sender?.username ?? ""}', style: AppTypography.monoMeta),
                                    ],
                                  ),
                                ),
                                ArchivalBadge(label: req.status.toUpperCase()),
                              ],
                            ),
                            if (req.status == 'pending') ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      text: 'Accept',
                                      height: 36,
                                      onPressed: () async {
                                        await ref
                                            .read(companionsNotifierProvider.notifier)
                                            .acceptRequest(req.id);
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: AppButton(
                                      text: 'Decline',
                                      variant: AppButtonVariant.outline,
                                      height: 36,
                                      onPressed: () async {
                                        await ref
                                            .read(companionsNotifierProvider.notifier)
                                            .rejectRequest(req.id);
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
              error: (e, _) => Center(child: Text('Error: $e')),
            ),
          ),

          // Tab 3: Connect / Search
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              children: [
                AppTextField(
                  controller: _searchController,
                  hintText: 'Search by exact username...',
                  prefixIcon: const Icon(LucideIcons.search, size: 18, color: AppColors.textTertiary),
                  onChanged: (v) => _performSearch(v),
                ),
                const SizedBox(height: 16),
                if (_isSearching)
                  const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
                else if (_searchResults.isEmpty && _searchController.text.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('No users found matching "${_searchController.text}"', style: AppTypography.bodySmall),
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: _searchResults.length,
                      itemBuilder: (ctx, i) {
                        final u = _searchResults[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.surfaceRaised,
                                  child: Text(
                                    u.displayName.isNotEmpty ? u.displayName[0].toUpperCase() : '?',
                                    style: AppTypography.titleMedium.copyWith(color: AppColors.accent),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(u.displayName, style: AppTypography.titleSmall),
                                      Text('@${u.username}', style: AppTypography.monoMeta),
                                    ],
                                  ),
                                ),
                                AppButton(
                                  text: 'Request',
                                  width: 80,
                                  height: 36,
                                  onPressed: () => _sendRequest(u.username),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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
