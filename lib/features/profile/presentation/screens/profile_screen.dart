import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../authentication/presentation/controllers/auth_controller.dart';
import '../../../companions/presentation/controllers/companions_controller.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../../../memories/presentation/controllers/memories_controller.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authStateProvider);
    final user = userAsync.value;
    final friendsAsync = ref.watch(companionsListProvider);
    final friendsCount = friendsAsync.value?.length ?? user?.companionCount ?? 0;
    final memoriesAsync = ref.watch(memoriesListProvider);
    final memoriesCount = memoriesAsync.value
            ?.where((m) => user != null && m.userId == user.id)
            .length ??
        user?.memoryCount ??
        0;
    final journalAsync = ref.watch(journalListProvider);
    final journalCount = journalAsync.value?.length ?? 0;

    final joinDateStr = user != null
        ? DateFormat('MMMM yyyy').format(user.createdAt)
        : '—';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'SANCTUARY VOLUME',
              style: AppTypography.monoMeta.copyWith(
                fontSize: 9,
                letterSpacing: 1.5,
                color: AppColors.accentSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text('Personal Profile', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.settings, size: 20),
            tooltip: 'Settings & Privacy',
            onPressed: () => context.push('/settings'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.card,
        onRefresh: () async {
          ref.invalidate(authStateProvider);
          ref.invalidate(companionsListProvider);
          ref.invalidate(memoriesListProvider);
          ref.invalidate(journalListProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Profile Hero Card ──────────────────────────────────────────
              AppCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Avatar with soft organic border
                        Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.borderStrong, width: 2),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Container(
                              decoration: BoxDecoration(
                                color: AppColors.surfaceSecondary,
                                shape: BoxShape.circle,
                                image: user?.avatarUrl != null
                                    ? DecorationImage(
                                        image: NetworkImage('${AppConfig.mediaBaseUrl}${user!.avatarUrl}'),
                                        fit: BoxFit.cover,
                                      )
                                    : null,
                              ),
                              child: user?.avatarUrl == null
                                  ? Center(
                                      child: Text(
                                        user != null && user.displayName.isNotEmpty
                                            ? user.displayName[0].toUpperCase()
                                            : 'U',
                                        style: AppTypography.displaySmall.copyWith(
                                          fontSize: 28,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName ?? 'Keeper',
                                style: AppTypography.titleLarge.copyWith(fontSize: 18),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@${user?.username ?? "user"}',
                                style: AppTypography.monoMeta.copyWith(color: AppColors.accentSecondary),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Keeper since $joinDateStr',
                                style: AppTypography.bodySmall.copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => context.push('/profile-setup'),
                          icon: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSecondary,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: const Center(
                              child: Icon(LucideIcons.pencil, size: 15, color: AppColors.textSecondary),
                            ),
                          ),
                        ),
                      ],
                    ),

                    if (user?.bio != null && user!.bio!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(
                          '"${user.bio}"',
                          style: AppTypography.diaryText.copyWith(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 18),
                    Container(height: 0.5, color: AppColors.border),
                    const SizedBox(height: 14),

                    // Stats: Diary entries, Memories, Circle
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _StatColumn(
                          label: 'DIARY PAGES',
                          value: '$journalCount',
                        ),
                        Container(width: 1, height: 28, color: AppColors.border),
                        _StatColumn(
                          label: 'MEMORIES',
                          value: '$memoriesCount',
                        ),
                        Container(width: 1, height: 28, color: AppColors.border),
                        _StatColumn(
                          label: 'CIRCLE',
                          value: '$friendsCount',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // ── Quick Access Actions ─────────────────────────────────────────
              Text('Sanctuary Sections', style: AppTypography.titleLarge),
              const SizedBox(height: 12),
              _buildSectionTile(
                icon: LucideIcons.bookOpen,
                title: 'Diary Archives',
                subtitle: 'All personal journal reflections and thoughts',
                onTap: () => context.go('/home'),
              ),
              const SizedBox(height: 8),
              _buildSectionTile(
                icon: LucideIcons.archive,
                title: 'Memory Timeline',
                subtitle: 'Chronological timeline of moments and photos',
                onTap: () => context.go('/memories'),
              ),
              const SizedBox(height: 8),
              _buildSectionTile(
                icon: LucideIcons.calendar,
                title: 'Calendar Almanac',
                subtitle: 'Day-by-day map of preserved moments',
                onTap: () => context.go('/calendar'),
              ),
              const SizedBox(height: 8),
              _buildSectionTile(
                icon: LucideIcons.users,
                title: 'Friends & Circle',
                subtitle: 'Manage accepted friends and requests',
                onTap: () => context.go('/friends'),
              ),
              const SizedBox(height: 8),
              _buildSectionTile(
                icon: LucideIcons.shieldCheck,
                title: 'Privacy & Security',
                subtitle: 'Encryption and offline local storage',
                onTap: () => context.push('/settings'),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Icon(icon, size: 18, color: AppColors.accentSecondary),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTypography.titleSmall),
                const SizedBox(height: 2),
                Text(subtitle, style: AppTypography.bodySmall),
              ],
            ),
          ),
          const Icon(LucideIcons.chevronRight, size: 16, color: AppColors.textTertiary),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;

  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: AppTypography.displaySmall.copyWith(fontSize: 20, color: AppColors.textPrimary)),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.monoMeta.copyWith(fontSize: 9, letterSpacing: 0.8)),
      ],
    );
  }
}
