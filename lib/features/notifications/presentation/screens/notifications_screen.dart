import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../controllers/notifications_controller.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationsNotifierProvider.notifier).markAllAsRead();
    });
  }

  @override
  Widget build(BuildContext context) {
    final notificationsAsync = ref.watch(notificationsListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('Activity & Alerts', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
        actions: [
          IconButton(
            icon: const Icon(LucideIcons.checkCheck, size: 18),
            tooltip: 'Mark all as read',
            onPressed: () {
              ref.read(notificationsNotifierProvider.notifier).markAllAsRead();
            },
          ),
          IconButton(
            icon: const Icon(LucideIcons.trash2, size: 18, color: AppColors.textTertiary),
            tooltip: 'Clear notifications',
            onPressed: () {
              ref.read(notificationsNotifierProvider.notifier).clearAll();
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppColors.accent,
        onRefresh: () async => ref.invalidate(notificationsListProvider),
        child: notificationsAsync.when(
          data: (notifications) {
            if (notifications.isEmpty) {
              return const AppEmptyState(
                icon: LucideIcons.bellOff,
                title: 'No new notifications',
                description: 'Friend requests, likes, comments, and updates will appear here.',
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              itemCount: notifications.length,
              itemBuilder: (ctx, i) {
                final notif = notifications[i];

                IconData icon;
                Color iconColor = AppColors.accent;

                switch (notif.type) {
                  case 'companion_request':
                  case 'friend_request':
                    icon = LucideIcons.userPlus;
                    iconColor = AppColors.accent;
                    break;
                  case 'request_accepted':
                  case 'friend_accepted':
                    icon = LucideIcons.userCheck;
                    iconColor = AppColors.success;
                    break;
                  case 'post_liked':
                  case 'new_reaction':
                    icon = LucideIcons.heart;
                    iconColor = AppColors.error;
                    break;
                  case 'post_comment':
                  case 'new_comment':
                    icon = LucideIcons.messageSquare;
                    iconColor = AppColors.accent;
                    break;
                  case 'thought_shared':
                    icon = LucideIcons.feather;
                    iconColor = AppColors.accentSecondary;
                    break;
                  default:
                    icon = LucideIcons.bell;
                    break;
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () {
                      ref.read(notificationsNotifierProvider.notifier).markAsRead(notif.id);
                      if (notif.type == 'companion_request' || notif.type == 'request_accepted' || notif.type == 'friend_request' || notif.type == 'friend_accepted') {
                        context.go('/friends');
                      } else if (notif.type == 'thought_shared') {
                        if (notif.referenceId != null) {
                          context.push('/journal/${notif.referenceId}');
                        } else {
                          context.go('/memories');
                        }
                      } else {
                        context.go('/feed');
                      }
                    },
                    backgroundColor: notif.isRead ? AppColors.surfaceSecondary : AppColors.surfaceRaised,
                    borderColor: notif.isRead ? AppColors.border : AppColors.accentMuted,
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: iconColor.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: Center(child: Icon(icon, size: 16, color: iconColor)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(notif.title, style: AppTypography.titleSmall),
                              const SizedBox(height: 2),
                              Text(notif.message, style: AppTypography.bodySmall),
                              const SizedBox(height: 6),
                              Text(
                                DateFormat('dd MMM, HH:mm').format(notif.createdAt),
                                style: AppTypography.monoMeta.copyWith(fontSize: 10),
                              ),
                            ],
                          ),
                        ),
                        if (!notif.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(top: 4),
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                            ),
                          ),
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
    );
  }
}
