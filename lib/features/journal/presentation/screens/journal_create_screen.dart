import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../companions/presentation/controllers/companions_controller.dart';
import '../controllers/journal_controller.dart';

class JournalCreateScreen extends ConsumerStatefulWidget {
  final int? existingId;

  const JournalCreateScreen({super.key, this.existingId});

  @override
  ConsumerState<JournalCreateScreen> createState() => _JournalCreateScreenState();
}

class _JournalCreateScreenState extends ConsumerState<JournalCreateScreen> {
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  String _selectedMood = 'Calm';
  String _sharingType = 'private'; // 'private', 'friends', 'selected'
  final List<int> _selectedFriendIds = [];
  bool _isSaving = false;
  DateTime _entryDate = DateTime.now();
  dynamic _selectedImage; // XFile or File
  String? _existingImageUrl;

  final List<Map<String, dynamic>> _moods = [
    {'name': 'Calm', 'color': AppColors.moodCalm},
    {'name': 'Grateful', 'color': AppColors.moodGrateful},
    {'name': 'Happy', 'color': AppColors.moodHappy},
    {'name': 'Reflective', 'color': AppColors.moodReflective},
    {'name': 'Excited', 'color': AppColors.moodExcited},
    {'name': 'Anxious', 'color': AppColors.moodAnxious},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.existingId != null) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    final entry = await ref.read(journalDetailProvider(widget.existingId!).future);
    _titleController.text = entry.title;
    _contentController.text = entry.content;
    setState(() {
      _selectedMood = entry.mood ?? 'Calm';
      _sharingType = entry.sharingType;
      _entryDate = entry.entryDate;
      _existingImageUrl = entry.imageUrl;
      if (entry.sharedWith != null) {
        _selectedFriendIds.clear();
        for (final s in entry.sharedWith!) {
          if (s is Map && s['shared_with_user_id'] != null) {
            _selectedFriendIds.add(s['shared_with_user_id'] as int);
          }
        }
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  Future<void> _saveEntry() async {
    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write something in your diary entry.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final finalTitle = title.isEmpty
          ? DateFormat('MMMM d, yyyy').format(_entryDate)
          : title;

      if (widget.existingId != null) {
        await ref.read(journalNotifierProvider.notifier).updateEntry(
              id: widget.existingId!,
              title: finalTitle,
              content: content,
              mood: _selectedMood,
              sharingType: _sharingType,
              sharedWithIds: _sharingType == 'selected' ? _selectedFriendIds : null,
              entryDate: _entryDate,
              imageFile: _selectedImage,
            );
      } else {
        await ref.read(journalNotifierProvider.notifier).createEntry(
              title: finalTitle,
              content: content,
              mood: _selectedMood,
              sharingType: _sharingType,
              sharedWithIds: _sharingType == 'selected' ? _selectedFriendIds : null,
              entryDate: _entryDate,
              imageFile: _selectedImage,
            );
      }

      if (mounted) {
        context.pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_sharingType == 'private'
                ? 'Diary thought saved privately.'
                : 'Thought shared successfully with ${_sharingType == "friends" ? "your circle" : "selected friends"}.'),
            backgroundColor: AppColors.accentSecondary,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved locally: $e'), backgroundColor: AppColors.accentSecondary),
        );
        context.pop();
      }
    }
  }

  void _showFriendsSelectionDialog() {
    final friends = ref.read(companionsListProvider).value ?? [];
    if (friends.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No friends in your circle yet. Add friends first!')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Select Specific Friends', style: AppTypography.titleLarge),
                      IconButton(
                        icon: const Icon(LucideIcons.x, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Only the chosen friends will be able to see and read this thought.',
                      style: AppTypography.bodySmall),
                  const SizedBox(height: 16),
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: friends.length,
                      itemBuilder: (context, i) {
                        final friend = friends[i];
                        final isSelected = _selectedFriendIds.contains(friend.companionId);

                        return CheckboxListTile(
                          activeColor: AppColors.accent,
                          checkColor: Colors.white,
                          title: Text(friend.companionUser.displayName, style: AppTypography.titleSmall),
                          subtitle: Text('@${friend.companionUser.username}', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
                          value: isSelected,
                          onChanged: (val) {
                            setModalState(() {
                              setState(() {
                                if (val == true) {
                                  _selectedFriendIds.add(friend.companionId);
                                } else {
                                  _selectedFriendIds.remove(friend.companionId);
                                }
                              });
                            });
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: AppButton(
                      text: 'Done (${_selectedFriendIds.length} selected)',
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );
      if (picked != null) {
        setState(() {
          _selectedImage = picked;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to pick photo: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('EEEE, MMMM d, yyyy').format(_entryDate);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(LucideIcons.arrowLeft, size: 22, color: AppColors.textPrimary),
          tooltip: 'Back',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/home');
            }
          },
        ),
        title: Text(
          widget.existingId != null ? 'Edit Thought' : 'New Diary Thought',
          style: AppTypography.displaySmall.copyWith(fontSize: 18),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: SizedBox(
              width: 140,
              child: AppButton(
                text: _sharingType == 'private' ? 'Save Private' : 'Share Thought',
                icon: _sharingType == 'private' ? LucideIcons.lock : LucideIcons.send,
                isLoading: _isSaving,
                onPressed: _saveEntry,
                height: 38,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date picker row & Sharing toggle row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _entryDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                      builder: (ctx, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: const ColorScheme.light(
                              primary: AppColors.accent,
                              onPrimary: Colors.white,
                              surface: AppColors.card,
                              onSurface: AppColors.textPrimary,
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() => _entryDate = picked);
                    }
                  },
                  child: Row(
                    children: [
                      const Icon(LucideIcons.calendar, size: 14, color: AppColors.accentSecondary),
                      const SizedBox(width: 6),
                      Text(
                        formattedDate.toUpperCase(),
                        style: AppTypography.monoMeta.copyWith(
                          fontSize: 11,
                          letterSpacing: 1.0,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(LucideIcons.chevronDown, size: 12, color: AppColors.textTertiary),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Sharing Level Selector
            Text('Sharing & Privacy', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildSharingOption(
                  id: 'private',
                  label: 'Private',
                  icon: LucideIcons.lock,
                ),
                const SizedBox(width: 8),
                _buildSharingOption(
                  id: 'friends',
                  label: 'All Friends',
                  icon: LucideIcons.users,
                ),
                const SizedBox(width: 8),
                _buildSharingOption(
                  id: 'selected',
                  label: _selectedFriendIds.isEmpty
                      ? 'Selected Friends'
                      : 'Selected (${_selectedFriendIds.length})',
                  icon: LucideIcons.userCheck,
                  onSelectedAction: _showFriendsSelectionDialog,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Mood Selector
            Text('Emotional Climate', style: AppTypography.monoMeta.copyWith(fontSize: 11)),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _moods.map((m) {
                  final isSelected = _selectedMood == m['name'];
                  final Color dotColor = m['color'] as Color;

                  return GestureDetector(
                    onTap: () => setState(() => _selectedMood = m['name'] as String),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.surfaceSecondary : AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected ? AppColors.accent : AppColors.border,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            m['name'] as String,
                            style: AppTypography.bodySmall.copyWith(
                              color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),
            Container(height: 0.5, color: AppColors.border),
            const SizedBox(height: 16),

            // Title input
            TextField(
              controller: _titleController,
              style: AppTypography.displaySmall.copyWith(fontSize: 22),
              decoration: InputDecoration(
                hintText: 'Title of this thought (optional)...',
                hintStyle: AppTypography.displaySmall.copyWith(
                  fontSize: 22,
                  color: AppColors.textTertiary,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 12),

            // Main long-form diary writing canvas
            TextField(
              controller: _contentController,
              maxLines: null,
              keyboardType: TextInputType.multiline,
              style: AppTypography.diaryText,
              decoration: InputDecoration(
                hintText: 'Share your thoughts, feelings, or story...',
                hintStyle: AppTypography.diaryText.copyWith(color: AppColors.textTertiary),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 20),

            // Image Preview & Attach Area
            if (_selectedImage != null || _existingImageUrl != null) ...[
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _selectedImage != null
                        ? (kIsWeb
                            ? Image.network(_selectedImage.path, height: 220, width: double.infinity, fit: BoxFit.cover)
                            : Image.file(File(_selectedImage.path), height: 220, width: double.infinity, fit: BoxFit.cover))
                        : Image.network('${AppConfig.mediaBaseUrl}$_existingImageUrl', height: 220, width: double.infinity, fit: BoxFit.cover),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedImage = null;
                          _existingImageUrl = null;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(LucideIcons.x, size: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ] else ...[
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border, style: BorderStyle.solid),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(LucideIcons.imagePlus, size: 18, color: AppColors.accentSecondary),
                      const SizedBox(width: 8),
                      Text(
                        'Attach a Photo to this Thought',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],

            // Bottom Prominent Action Button
            SizedBox(
              width: double.infinity,
              child: AppButton(
                text: _sharingType == 'private' ? 'Save Private Thought' : 'Share Thought With Friends',
                icon: _sharingType == 'private' ? LucideIcons.lock : LucideIcons.send,
                isLoading: _isSaving,
                onPressed: _saveEntry,
                height: 48,
              ),
            ),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Widget _buildSharingOption({
    required String id,
    required String label,
    required IconData icon,
    VoidCallback? onSelectedAction,
  }) {
    final isSelected = _sharingType == id;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() => _sharingType = id);
          if (id == 'selected') {
            _showFriendsSelectionDialog();
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.surfaceSecondary : AppColors.card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.accent : AppColors.border,
              width: isSelected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: isSelected ? AppColors.accentSecondary : AppColors.textTertiary),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    fontSize: 11,
                    color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
