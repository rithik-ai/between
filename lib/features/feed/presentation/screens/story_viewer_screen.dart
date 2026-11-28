import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/models/story_model.dart';
import '../controllers/feed_controller.dart';
import '../../data/stories_repository.dart';

class StoryViewerScreen extends ConsumerStatefulWidget {
  final int userId;

  const StoryViewerScreen({super.key, required this.userId});

  @override
  ConsumerState<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends ConsumerState<StoryViewerScreen> with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late AnimationController _animController;
  List<StoryModel> _stories = [];
  StoryGroupModel? _group;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    );

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _nextStory();
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _loadStories() {
    final storiesState = ref.read(storiesProvider).value ?? [];
    try {
      _group = storiesState.firstWhere((g) => g.userId == widget.userId);
      _stories = _group!.stories;
      if (_stories.isNotEmpty && !_initialized) {
        _initialized = true;
        _startStory(0);
      }
    } catch (_) {
      // User group not found
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.pop();
      });
    }
  }

  void _startStory(int index) {
    if (index >= _stories.length) {
      context.pop();
      return;
    }
    setState(() {
      _currentIndex = index;
    });
    _animController.stop();
    _animController.reset();
    _animController.forward();

    // Mark as viewed on backend
    final storyId = _stories[index].id;
    ref.read(storiesRepositoryProvider).markViewed(storyId);
  }

  void _nextStory() {
    if (_currentIndex < _stories.length - 1) {
      _startStory(_currentIndex + 1);
    } else {
      context.pop();
    }
  }

  void _previousStory() {
    if (_currentIndex > 0) {
      _startStory(_currentIndex - 1);
    } else {
      _animController.reset();
      _animController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      _loadStories();
    }

    if (_stories.isEmpty || _group == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }

    final currentStory = _stories[_currentIndex];

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTapDown: (_) => _animController.stop(),
        onTapUp: (details) {
          final width = MediaQuery.of(context).size.width;
          if (details.globalPosition.dx < width / 3) {
            _previousStory();
          } else {
            _nextStory();
          }
        },
        onLongPressStart: (_) => _animController.stop(),
        onLongPressEnd: (_) => _animController.forward(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Story Media Image
            Center(
              child: Image.network(
                '${AppConfig.mediaBaseUrl}${currentStory.imageUrl}',
                fit: BoxFit.contain,
                loadingBuilder: (_, child, progress) {
                  if (progress == null) return child;
                  return const Center(child: CircularProgressIndicator(color: AppColors.accent));
                },
                errorBuilder: (_, __, ___) => Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.imageOff, color: AppColors.textTertiary, size: 48),
                      const SizedBox(height: 12),
                      Text('Failed to load story', style: AppTypography.bodySmall),
                    ],
                  ),
                ),
              ),
            ),

            // Top Header: Progress indicators and user header
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Segmented Progress Bar
                    Row(
                      children: List.generate(_stories.length, (index) {
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: AnimatedBuilder(
                              animation: _animController,
                              builder: (context, _) {
                                double value = 0.0;
                                if (index < _currentIndex) {
                                  value = 1.0;
                                } else if (index == _currentIndex) {
                                  value = _animController.value;
                                }
                                return LinearProgressIndicator(
                                  value: value,
                                  backgroundColor: Colors.white.withOpacity(0.3),
                                  valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent),
                                  minHeight: 2.5,
                                  borderRadius: BorderRadius.circular(2),
                                );
                              },
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 12),

                    // User Info & Close
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: AppColors.surfaceRaised,
                          backgroundImage: _group!.avatarUrl != null
                              ? NetworkImage('${AppConfig.mediaBaseUrl}${_group!.avatarUrl}')
                              : null,
                          child: _group!.avatarUrl == null
                              ? Text(
                                  _group!.displayName.isNotEmpty ? _group!.displayName[0].toUpperCase() : '?',
                                  style: AppTypography.titleSmall.copyWith(color: AppColors.accent),
                                )
                              : null,
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _group!.displayName,
                              style: AppTypography.titleSmall.copyWith(color: Colors.white, fontSize: 13),
                            ),
                            Text(
                              DateFormat('hh:mm a').format(currentStory.createdAt),
                              style: AppTypography.monoMeta.copyWith(color: Colors.white70, fontSize: 10),
                            ),
                          ],
                        ),
                        const Spacer(),
                        IconButton(
                          icon: const Icon(LucideIcons.x, color: Colors.white, size: 22),
                          onPressed: () => context.pop(),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Caption if present
            if (currentStory.caption != null && currentStory.caption!.isNotEmpty)
              Positioned(
                bottom: 30,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.65),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    currentStory.caption!,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyMedium.copyWith(color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
