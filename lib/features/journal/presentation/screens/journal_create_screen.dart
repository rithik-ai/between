import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../controllers/journal_controller.dart';

class JournalCreateScreen extends ConsumerStatefulWidget {
  const JournalCreateScreen({super.key});

  @override
  ConsumerState<JournalCreateScreen> createState() => _JournalCreateScreenState();
}

class _JournalCreateScreenState extends ConsumerState<JournalCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();

  String _selectedMood = 'Reflective';
  final DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;

  final List<String> _prompts = [
    'What is a quiet thought you have not spoken aloud today?',
    'What brought you an unexpected moment of relief or peace?',
    'What truth are you currently working to accept?',
    'Who crossed your mind today and why?',
    'Describe the physical sensation of the room around you right now.',
  ];

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _applyPrompt(String prompt) {
    if (_contentController.text.isEmpty) {
      _contentController.text = '$prompt\n\n';
    } else {
      _contentController.text = '${_contentController.text}\n\n$prompt\n';
    }
  }

  Future<void> _saveEntry({bool asDraft = false}) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final entry = await ref.read(journalNotifierProvider.notifier).createEntry(
            title: _titleController.text.trim(),
            content: _contentController.text.trim(),
            mood: _selectedMood,
            isDraft: asDraft,
            isPrivate: true,
            entryDate: _selectedDate,
          );
      if (mounted) {
        context.pop();
        context.push('/journal/${entry.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save journal entry: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(LucideIcons.x, size: 20),
          onPressed: () => context.pop(),
        ),
        title: Text('New Entry', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : () => _saveEntry(asDraft: true),
            child: Text('Draft', style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary)),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppButton(
              text: 'Preserve',
              onPressed: () => _saveEntry(asDraft: false),
              isLoading: _isLoading,
              height: 36,
              width: 85,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Prompts Carousel
                Text('Daily Prompts (Tap to insert)', style: AppTypography.monoMeta),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _prompts.map((p) {
                      return GestureDetector(
                        onTap: () => _applyPrompt(p),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 240),
                          margin: const EdgeInsets.only(right: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSecondary,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border, width: 0.8),
                          ),
                          child: Text(
                            p,
                            style: AppTypography.bodySmall.copyWith(fontStyle: FontStyle.italic),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Mood selector
                Text('Current Mindset / Mood', style: AppTypography.titleSmall),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: AppConstants.moods.map((m) {
                      final isSelected = _selectedMood == m;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(m),
                          selected: isSelected,
                          selectedColor: AppColors.accent,
                          backgroundColor: AppColors.surfaceSecondary,
                          labelStyle: AppTypography.monoMeta.copyWith(
                            color: isSelected ? AppColors.textInverse : AppColors.textSecondary,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                          onSelected: (val) {
                            if (val) setState(() => _selectedMood = m);
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 20),

                // Title
                AppTextField(
                  controller: _titleController,
                  label: 'Entry Title',
                  hintText: 'e.g. Midnight Reverie',
                  validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 16),

                // Content
                AppTextField(
                  controller: _contentController,
                  label: 'Journal Stream',
                  hintText: 'Let your words flow without judgment or audience...',
                  maxLines: 12,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please write your journal entry' : null,
                ),
                const SizedBox(height: 16),

                // Privacy guarantee note
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSecondary,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.border, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      const Icon(LucideIcons.lock, size: 14, color: AppColors.accent),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Strictly Private: This entry will never be visible to companions.',
                          style: AppTypography.monoMeta.copyWith(fontSize: 11),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
