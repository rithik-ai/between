import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../controllers/memories_controller.dart';

class MemoryCreateScreen extends ConsumerStatefulWidget {
  const MemoryCreateScreen({super.key});

  @override
  ConsumerState<MemoryCreateScreen> createState() => _MemoryCreateScreenState();
}

class _MemoryCreateScreenState extends ConsumerState<MemoryCreateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _locationController = TextEditingController();
  final _tagController = TextEditingController();

  DateTime _selectedDate = DateTime.now();
  String _visibility = 'private';
  final List<({XFile xfile, Uint8List bytes})> _selectedFiles = [];
  final List<String> _tags = [];
  bool _isLoading = false;

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _locationController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    try {
      final picker = ImagePicker();
      final images = await picker.pickMultiImage(imageQuality: 85);
      if (images.isNotEmpty) {
        final loaded = <({XFile xfile, Uint8List bytes})>[];
        for (final img in images) {
          final bytes = await img.readAsBytes();
          loaded.add((xfile: img, bytes: bytes));
        }
        if (mounted) {
          setState(() {
            _selectedFiles.addAll(loaded);
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not access photos: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1970),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              surface: AppColors.surfaceRaised,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _addTag() {
    final text = _tagController.text.trim();
    if (text.isNotEmpty && !_tags.contains(text)) {
      setState(() {
        _tags.add(text);
        _tagController.clear();
      });
    }
  }

  Future<void> _saveMemory() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final memory = await ref.read(memoriesNotifierProvider.notifier).createMemory(
            title: _titleController.text.trim(),
            description: _descController.text.trim(),
            memoryDate: _selectedDate,
            location: _locationController.text.trim(),
            visibility: _visibility,
            tags: _tags,
            mediaFiles: _selectedFiles.map((f) => f.xfile).toList(),
          );
      if (mounted) {
        context.pop();
        context.push('/memories/${memory.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to preserve memory: ${e.toString()}'),
            backgroundColor: AppColors.error,
          ),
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
        backgroundColor: AppColors.background,
        leading: IconButton(
          icon: const Icon(LucideIcons.x, size: 20),
          onPressed: () => context.pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppButton(
              text: 'Preserve',
              onPressed: _saveMemory,
              isLoading: _isLoading,
              height: 36,
              width: 96,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Cinematic Header ───────────────────────────────────────
                Center(
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.accentMuted,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.accent.withOpacity(0.3)),
                        ),
                        child: const Center(
                          child: Icon(LucideIcons.aperture, size: 32, color: AppColors.accent),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'PRESERVE A MEMORY',
                        style: AppTypography.monoMeta.copyWith(
                          fontSize: 11,
                          letterSpacing: 2.5,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Every detail deserves to be remembered.',
                        style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ── Title ──────────────────────────────────────────────────
                AppTextField(
                  controller: _titleController,
                  label: 'Title of the Moment',
                  hintText: 'e.g. A Walk Through Kyoto Under the Rain',
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 14),

                // ── Date ───────────────────────────────────────────────────
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Row(
                      children: [
                        const Icon(LucideIcons.calendar, size: 15, color: AppColors.accent),
                        const SizedBox(width: 10),
                        Text('Memory Date', style: AppTypography.bodySmall),
                        const Spacer(),
                        Text(
                          DateFormat('dd MMM yyyy').format(_selectedDate),
                          style: AppTypography.monoLabel,
                        ),
                        const SizedBox(width: 6),
                        const Icon(LucideIcons.chevronRight, size: 14,
                            color: AppColors.textTertiary),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // ── Location ───────────────────────────────────────────────
                AppTextField(
                  controller: _locationController,
                  label: 'Location (Optional)',
                  hintText: 'e.g. High Street, Oxford',
                  prefixIcon: const Icon(LucideIcons.mapPin, size: 15,
                      color: AppColors.textTertiary),
                ),
                const SizedBox(height: 14),

                // ── Story ──────────────────────────────────────────────────
                AppTextField(
                  controller: _descController,
                  label: 'The Story',
                  hintText:
                      'Describe how it felt, who was there, what lingered...',
                  maxLines: 6,
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Please write your memory story' : null,
                ),
                const SizedBox(height: 22),

                // ── Media Section ──────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Artifacts & Media', style: AppTypography.titleSmall),
                    if (_selectedFiles.isNotEmpty)
                      Text('${_selectedFiles.length} selected',
                          style: AppTypography.monoMeta),
                  ],
                ),
                const SizedBox(height: 10),

                // Photo Grid (3 columns)
                if (_selectedFiles.isNotEmpty) ...[
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _selectedFiles.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 1,
                    ),
                    itemBuilder: (ctx, i) {
                      return Stack(
                        fit: StackFit.expand,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.memory(
                              _selectedFiles[i].bytes,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Positioned(
                            top: 4,
                            right: 4,
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedFiles.removeAt(i)),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: const BoxDecoration(
                                  color: Colors.black87,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(LucideIcons.x, size: 12, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap × to remove a photo.',
                    style: AppTypography.monoMeta.copyWith(
                      fontSize: 10,
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],

                // Add photos button
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.borderStrong,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          _selectedFiles.isEmpty ? LucideIcons.imagePlus : LucideIcons.plusCircle,
                          size: 22,
                          color: AppColors.accent,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _selectedFiles.isEmpty ? 'Attach Photos & Videos' : 'Add More Photos',
                          style: AppTypography.bodySmall.copyWith(color: AppColors.accent),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 22),

                // ── Tags ───────────────────────────────────────────────────
                Text('Tags & Cataloging', style: AppTypography.titleSmall),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        controller: _tagController,
                        hintText: 'e.g. travels, reflection',
                      ),
                    ),
                    const SizedBox(width: 10),
                    GestureDetector(
                      onTap: _addTag,
                      child: Container(
                        height: 48,
                        width: 56,
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.accent),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(
                          child: Icon(LucideIcons.plus, size: 18, color: AppColors.accent),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _tags.map((t) {
                      return GestureDetector(
                        onTap: () => setState(() => _tags.remove(t)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.accent.withOpacity(0.5)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('#$t',
                                  style: AppTypography.monoMeta
                                      .copyWith(color: AppColors.accent)),
                              const SizedBox(width: 6),
                              const Icon(LucideIcons.x, size: 11, color: AppColors.accent),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 24),

                // ── Visibility Toggle ──────────────────────────────────────
                Text('Visibility & Access', style: AppTypography.titleSmall),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _VisibilityToggle(
                        label: 'Private',
                        sub: 'Only you',
                        icon: LucideIcons.lock,
                        isSelected: _visibility == 'private',
                        onTap: () => setState(() => _visibility = 'private'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _VisibilityToggle(
                        label: 'Companions',
                        sub: 'Your circle',
                        icon: LucideIcons.users,
                        isSelected: _visibility == 'companions',
                        onTap: () => setState(() => _visibility = 'companions'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _VisibilityToggle extends StatelessWidget {
  final String label;
  final String sub;
  final IconData icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _VisibilityToggle({
    required this.label,
    required this.sub,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accentMuted : AppColors.surfaceSecondary,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.borderStrong,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, size: 22,
                color: isSelected ? AppColors.accent : AppColors.textTertiary),
            const SizedBox(height: 6),
            Text(label,
                style: AppTypography.titleSmall.copyWith(
                  color: isSelected ? AppColors.accent : AppColors.textPrimary,
                )),
            const SizedBox(height: 2),
            Text(sub,
                style: AppTypography.monoMeta.copyWith(
                  fontSize: 10,
                  color: AppColors.textTertiary,
                )),
          ],
        ),
      ),
    );
  }
}
