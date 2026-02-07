// Basic Flutter widget test for Document Scanner App.
//
// This test ensures that the main app widget renders without errors
// and contains expected UI elements for the Document Scanner app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:docscanner_app/main.dart';

void main() {
  testWidgets('Document Scanner App launches without error', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: DocScannerApp()));

    // Wait for the app to fully load
    await tester.pumpAndSettle();

    // Verify that the app title is present in the AppBar
    expect(find.text('Document Scanner'), findsOneWidget);

    // Verify that the main search bar is present
    expect(find.textContaining('Search documents'), findsOneWidget);

    // Verify that the floating action button is present (scan button)
    expect(find.byIcon(Icons.search), findsOneWidget);

    // Verify that we can find the search bar widget
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Document display widgets are present', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: DocScannerApp()));

    // Wait for the app to fully load
    await tester.pumpAndSettle();

    // Verify that the refresh button is present in the AppBar
    expect(find.byIcon(Icons.refresh), findsOneWidget);

    // Verify that basic UI elements are rendered
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.byType(Column), findsOneWidget); // Main layout
  });

  testWidgets('App structure follows Riverpod pattern', (WidgetTester tester) async {
    // Build our app with ProviderScope
    await tester.pumpWidget(const ProviderScope(child: DocScannerApp()));

    // Wait for the app to fully load
    await tester.pumpAndSettle();

    // Verify that app complies with the Riverpod architecture
    // by ensuring it doesn't crash during initialization
    expect(find.byType(DocScannerApp), findsOneWidget);
  });
}
