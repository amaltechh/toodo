import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import statement updated with your app name.
import 'package:theone/main.dart';

void main() {
  // Group tests for better organization
  group('TaskMaster App Tests', () {
    // This is crucial for tests involving SharedPreferences.
    // It provides a mock (fake) storage for the tests to use.
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('Splash screen navigates to MenuScreen', (WidgetTester tester) async {
      // Build our app and trigger a frame.
      await tester.pumpWidget(const MyApp());

      // Verify that the splash screen's logo and title are present.
      expect(find.text('TaskMaster'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);

      // Fast-forward the timer for the splash screen duration (3 seconds).
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // After the splash screen, verify the MENU screen is now visible.
      expect(find.text('Welcome to TaskMaster'), findsOneWidget);

      // The splash screen content should be gone.
      expect(find.text('TaskMaster'), findsNothing);
    });

    testWidgets('Bottom navigation bar works correctly', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3)); // Pass splash screen

      // 1. Verify we start on the Menu screen.
      expect(find.byType(MenuScreen), findsOneWidget);

      // 2. Tap the 'Tasks' icon and verify the screen changes.
      await tester.tap(find.byIcon(Icons.list_alt_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(TodoListScreen), findsOneWidget);
      expect(find.text("What's up for Today?"), findsOneWidget);


      // 3. Tap the 'Settings' icon and verify the screen changes.
      await tester.tap(find.byIcon(Icons.settings_rounded));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('App settings and options will be available here in a future update.'), findsOneWidget);
    });


    testWidgets('Full task lifecycle: add, toggle, and delete a task', (WidgetTester tester) async {
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle(const Duration(seconds: 3)); // Pass splash screen

      // --- NAVIGATE to the Tasks screen ---
      await tester.tap(find.byIcon(Icons.list_alt_rounded));
      await tester.pumpAndSettle();

      // Verify the initial empty state on the tasks screen
      expect(find.text('No tasks yet.\nReady to be productive?'), findsOneWidget);

      // --- ADD a task ---
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Test my awesome app');
      await tester.tap(find.text('ADD TASK'));
      await tester.pumpAndSettle();
      expect(find.text('Test my awesome app'), findsOneWidget);

      // --- TOGGLE the task ---
      final checkboxFinder = find.byWidgetPredicate((widget) =>
          widget is GestureDetector &&
          widget.child is Container &&
          (widget.child as Container).margin == const EdgeInsets.only(right: 15));
      await tester.tap(checkboxFinder);
      await tester.pumpAndSettle();

      // Verify the task text has a line-through decoration.
      final taskText = tester.widget<Text>(find.text('Test my awesome app'));
      expect(taskText.style?.decoration, TextDecoration.lineThrough);

      // --- DELETE the task ---
      await tester.tap(find.byIcon(Icons.delete_sweep_rounded));
      await tester.pumpAndSettle();

      // Verify the task is gone and the empty message is back.
      expect(find.text('Test my awesome app'), findsNothing);
      expect(find.text('No tasks yet.\nReady to be productive?'), findsOneWidget);
    });
  });
}