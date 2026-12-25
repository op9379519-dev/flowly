import 'package:flowly/app/theme/app_theme.dart';
import 'package:flowly/core/widgets/flowly_bottom_nav.dart';
import 'package:flowly/core/widgets/flowly_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FlowlyButton shows label, loading spinner, and disabled state', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          body: Column(
            children: [
              FlowlyButton(label: 'Save Flow', onPressed: () => tapped++),
              const FlowlyButton(
                label: 'Busy',
                onPressed: null,
                isLoading: true,
              ),
              const FlowlyButton(label: 'Disabled', onPressed: null),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Save Flow'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Save Flow'));
    expect(tapped, 1);

    await tester.tap(find.text('Disabled'));
    expect(tapped, 1);
  });

  testWidgets('FlowlyBottomNav renders all 5 tabs and center + Quick Add button', (
    tester,
  ) async {
    int? selectedTab;
    var quickAddTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Scaffold(
          bottomNavigationBar: FlowlyBottomNav(
            currentIndex: 0,
            onSelect: (i) => selectedTab = i,
            onQuickAdd: () => quickAddTapped = true,
          ),
        ),
      ),
    );

    for (final label in ['Today', 'Tasks', 'Money', 'Work', 'More']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.byIcon(Icons.add_rounded), findsOneWidget);

    await tester.tap(find.text('Money'));
    expect(selectedTab, 2);

    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(quickAddTapped, isTrue);
  });
}
