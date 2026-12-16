import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:agentic_notebook/main.dart';
import 'package:agentic_notebook/state/app_state.dart';

void main() {
  testWidgets('Landing page renders hero and navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const AgenticNotebookApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Agentic Notebook'), findsWidgets);
    expect(find.text('Start writing — it’s free →'), findsWidgets);
    expect(find.text('Open Interactive Demo Workspace'), findsOneWidget);
  });
}
