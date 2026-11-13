import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_button.dart';
import '../../../../core/widgets/app_card.dart';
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
  String _visibility = 'private'; // 'private' or 'companions'
  final List<File> _selectedFiles = [];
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
    final picker = ImagePicker();
    final images = await picker.pickMultiImage(imageQuality: 85);
    if (images.isNotEmpty) {
      setState(() {
        _selectedFiles.addAll(images.map((img) => File(img.path)));
      });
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
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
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
            mediaFiles: _selectedFiles,
          );
      if (mounted) {
        context.pop();
        context.push('/memories/${memory.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save memory: ${e.toString()}')),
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
        title: Text('Preserve Memory', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppButton(
              text: 'Preserve',
              onPressed: _saveMemory,
              isLoading: _isLoading,
              height: 36,
              width: 90,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                AppTextField(
                  controller: _titleController,
                  label: 'Title of the Moment',
                  hintText: 'e.g. A Walk Through Kyoto Under the Rain',
                  validator: (v) => v == null || v.trim().isEmpty ? 'Title is required' : null,
                ),
                const SizedBox(height: 16),

                // Date Picker Row
                AppCard(
                  onTap: _pickDate,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(LucideIcons.calendar, size: 16, color: AppColors.accent),
                          const SizedBox(width: 10),
                          Text('Memory Date', style: AppTypography.titleSmall),
                        ],
                      ),
                      Text(
                        DateFormat('dd MMM yyyy').format(_selectedDate),
                        style: AppTypography.monoLabel,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Location
                AppTextField(
                  controller: _locationController,
                  label: 'Location (Optional)',
                  hintText: 'e.g. High Street, Oxford',
                  prefixIcon: const Icon(LucideIcons.mapPin, size: 16, color: AppColors.textTertiary),
                ),
                const SizedBox(height: 16),

                // Story / Description
                AppTextField(
                  controller: _descController,
                  label: 'The Story / Preserved Thought',
                  hintText: 'Describe how it felt, who was there, what lingered in your mind...',
                  maxLines: 6,
                  validator: (v) => v == null || v.trim().isEmpty ? 'Please record your memory story' : null,
                ),
                const SizedBox(height: 20),

                // Media Picker & Gallery Previews
                Text('Artifacts & Media', style: AppTypography.titleSmall),
                const SizedBox(height: 8),
                if (_selectedFiles.isNotEmpty) ...[
                  SizedBox(
                    height: 100,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _selectedFiles.length,
                      itemBuilder: (ctx, i) {
                        return Stack(
                          children: [
                            Container(
                              width: 100,
                              height: 100,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.borderStrong),
                                image: DecorationImage(
                                  image: FileImage(_selectedFiles[i]),
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 14,
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    _selectedFiles.removeAt(i);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.all(4),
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
                  ),
                  const SizedBox(height: 12),
                ],
                AppButton(
                  text: _selectedFiles.isEmpty ? 'Attach Photos & Videos' : 'Add More Photos',
                  onPressed: _pickImages,
                  icon: LucideIcons.imagePlus,
                  variant: AppButtonVariant.secondary,
                  height: 44,
                ),
                const SizedBox(height: 20),

                // Tags
                Text('Tags / Cataloging', style: AppTypography.titleSmall),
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
                    AppButton(
                      text: 'Add',
                      onPressed: _addTag,
                      variant: AppButtonVariant.secondary,
                      width: 60,
                      height: 48,
                    ),
                  ],
                ),
                if (_tags.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _tags.map((t) {
                      return Chip(
                        label: Text('#$t', style: AppTypography.monoMeta),
                        backgroundColor: AppColors.surfaceRaised,
                        deleteIcon: const Icon(LucideIcons.x, size: 14),
                        onDeleted: () {
                          setState(() => _tags.remove(t));
                        },
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 24),

                // Visibility Selector
                Text('Visibility & Access', style: AppTypography.titleSmall),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: 'private',
                        groupValue: _visibility,
                        activeColor: AppColors.accent,
                        title: Text('Private Sanctuary', style: AppTypography.titleSmall),
                        subtitle: Text('Only visible to you. Never exposed.', style: AppTypography.bodySmall),
                        onChanged: (val) => setState(() => _visibility = val!),
                      ),
                      const Divider(),
                      RadioListTile<String>(
                        value: 'companions',
                        groupValue: _visibility,
                        activeColor: AppColors.accent,
                        title: Text('Shared with Companions', style: AppTypography.titleSmall),
                        subtitle: Text('Accessible to your accepted companions.', style: AppTypography.bodySmall),
                        onChanged: (val) => setState(() => _visibility = val!),
                      ),
                    ],
                  ),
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
