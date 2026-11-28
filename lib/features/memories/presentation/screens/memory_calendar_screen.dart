import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../shared/models/journal_entry_model.dart';
import '../../../../shared/models/memory_model.dart';
import '../../../journal/presentation/controllers/journal_controller.dart';
import '../controllers/memories_controller.dart';

class MemoryCalendarScreen extends ConsumerStatefulWidget {
  const MemoryCalendarScreen({super.key});

  @override
  ConsumerState<MemoryCalendarScreen> createState() => _MemoryCalendarScreenState();
}

class _MemoryCalendarScreenState extends ConsumerState<MemoryCalendarScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDay = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  @override
  Widget build(BuildContext context) {
    final memoriesAsync = ref.watch(memoriesListProvider);
    final journalAsync = ref.watch(journalListProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'ARCHIVAL CALENDAR',
              style: AppTypography.monoMeta.copyWith(
                fontSize: 9,
                letterSpacing: 1.5,
                color: AppColors.accentSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text('Memory Almanac', style: AppTypography.displaySmall.copyWith(fontSize: 20)),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month Switcher
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: const Icon(LucideIcons.chevronLeft, size: 18),
                        onPressed: () {
                          setState(() {
                            _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
                          });
                        },
                      ),
                      Text(
                        DateFormat('MMMM yyyy').format(_focusedMonth),
                        style: AppTypography.titleMedium.copyWith(fontSize: 16),
                      ),
                      IconButton(
                        icon: const Icon(LucideIcons.chevronRight, size: 18),
                        onPressed: () {
                          setState(() {
                            _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Day grid
                  _buildCalendarGrid(memoriesAsync, journalAsync),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Entries for the selected day
            Text(
              DateFormat('EEEE, MMMM d').format(_selectedDay).toUpperCase(),
              style: AppTypography.monoMeta.copyWith(
                fontSize: 11,
                letterSpacing: 1.2,
                color: AppColors.accentSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),

            _buildDayEntries(memoriesAsync, journalAsync),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildCalendarGrid(
    AsyncValue<List<MemoryModel>> memoriesAsync,
    AsyncValue<List<JournalEntryModel>> journalAsync,
  ) {
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final firstWeekday = DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday; // 1 = Monday
    final offset = firstWeekday - 1;

    final memories = memoriesAsync.value ?? [];
    final journals = journalAsync.value ?? [];

    // Weekday headers
    const weekDays = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: weekDays
              .map((d) => SizedBox(
                    width: 36,
                    child: Text(
                      d,
                      textAlign: TextAlign.center,
                      style: AppTypography.monoMeta.copyWith(fontSize: 11, color: AppColors.textTertiary),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: daysInMonth + offset,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1.0,
          ),
          itemBuilder: (ctx, index) {
            if (index < offset) {
              return const SizedBox.shrink();
            }

            final day = index - offset + 1;
            final date = DateTime(_focusedMonth.year, _focusedMonth.month, day);
            final isSelected = date.year == _selectedDay.year &&
                date.month == _selectedDay.month &&
                date.day == _selectedDay.day;

            final hasMemory = memories.any((m) =>
                m.memoryDate.year == date.year &&
                m.memoryDate.month == date.month &&
                m.memoryDate.day == date.day);

            final hasJournal = journals.any((j) =>
                j.entryDate.year == date.year &&
                j.entryDate.month == date.month &&
                j.entryDate.day == date.day);

            return GestureDetector(
              onTap: () => setState(() => _selectedDay = date),
              child: Container(
                margin: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: AppTypography.monoMeta.copyWith(
                        fontSize: 12,
                        color: isSelected
                            ? Colors.white
                            : AppColors.textPrimary,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                    if (hasMemory || hasJournal)
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        width: 4,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.white : AppColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildDayEntries(
    AsyncValue<List<MemoryModel>> memoriesAsync,
    AsyncValue<List<JournalEntryModel>> journalAsync,
  ) {
    final memories = (memoriesAsync.value ?? []).where((m) =>
        m.memoryDate.year == _selectedDay.year &&
        m.memoryDate.month == _selectedDay.month &&
        m.memoryDate.day == _selectedDay.day).toList();

    final journals = (journalAsync.value ?? []).where((j) =>
        j.entryDate.year == _selectedDay.year &&
        j.entryDate.month == _selectedDay.month &&
        j.entryDate.day == _selectedDay.day).toList();

    if (memories.isEmpty && journals.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
        child: Center(
          child: Column(
            children: [
              const Icon(LucideIcons.calendarX, size: 24, color: AppColors.textTertiary),
              const SizedBox(height: 8),
              Text('No entries on this day', style: AppTypography.titleSmall),
              const SizedBox(height: 4),
              Text('Tap the + button to record a memory or diary reflection for this date.',
                  textAlign: TextAlign.center, style: AppTypography.bodySmall),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...journals.map((j) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => context.push('/journal/${j.id}'),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('DIARY ENTRY', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.accentSecondary)),
                        if (j.mood != null)
                          Text(j.mood!, style: AppTypography.monoMeta.copyWith(fontSize: 10)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(j.title, style: AppTypography.titleSmall.copyWith(fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(j.content, style: AppTypography.diaryText.copyWith(fontSize: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                ),
              ),
            )),
        ...memories.map((m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                onTap: () => context.push('/memories/${m.id}'),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    if (m.media.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          '${AppConfig.mediaBaseUrl}${m.media.first.url}',
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('PRESERVED MEMORY', style: AppTypography.monoMeta.copyWith(fontSize: 10, color: AppColors.accentSecondary)),
                          const SizedBox(height: 2),
                          Text(m.title, style: AppTypography.titleSmall.copyWith(fontSize: 14)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )),
      ],
    );
  }
}
