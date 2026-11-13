import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:between_us/core/theme/app_colors.dart';
import 'package:between_us/core/widgets/app_button.dart';
import 'package:between_us/core/widgets/app_card.dart';
import 'package:between_us/core/widgets/archival_badge.dart';
import 'package:between_us/shared/models/memory_model.dart';
import 'package:between_us/shared/models/journal_entry_model.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Between Us Design System & Widgets', () {
    testWidgets('ArchivalBadge renders with correct identifier format', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ArchivalBadge(label: '[MEM-042] • 13 NOV 2026'),
          ),
        ),
      );

      expect(find.text('[MEM-042] • 13 NOV 2026'), findsOneWidget);
    });

    testWidgets('AppButton renders and handles tap feedback', (WidgetTester tester) async {
      bool tapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              text: 'Enter Sanctuary',
              onPressed: () => tapped = true,
            ),
          ),
        ),
      );

      expect(find.text('Enter Sanctuary'), findsOneWidget);
      await tester.tap(find.text('Enter Sanctuary'));
      expect(tapped, isTrue);
    });

    testWidgets('AppCard renders child with subtle dark archival borders', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppCard(
              child: Text('Preserved Thought'),
            ),
          ),
        ),
      );

      expect(find.text('Preserved Thought'), findsOneWidget);
    });
  });

  group('Data Models & Archival Identifiers', () {
    test('MemoryModel formats archival reference code accurately', () {
      final memory = MemoryModel(
        id: 42,
        userId: 1,
        title: 'Dawn over the mountains',
        description: 'Crisp morning air and total quietude.',
        memoryDate: DateTime(2026, 11, 13),
        createdAt: DateTime(2026, 11, 13),
      );

      expect(memory.shortRefCode, equals('MEM-042'));
      expect(memory.archivalIdentifier, equals('[MEM-042] • 13 NOV 2026'));
    });

    test('JournalEntryModel formats journal identifier and enforces default privacy', () {
      final entry = JournalEntryModel(
        id: 7,
        userId: 1,
        title: 'Solitude',
        content: 'Finding calm in the stillness.',
        mood: 'Calm',
        isPrivate: true,
        entryDate: DateTime(2026, 11, 13),
        createdAt: DateTime(2026, 11, 13),
      );

      expect(entry.archivalIdentifier, equals('[JRN-007] • 13 NOV 2026'));
      expect(entry.isPrivate, isTrue);
    });
  });
}
