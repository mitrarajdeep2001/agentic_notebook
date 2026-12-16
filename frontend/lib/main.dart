import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'screens/auth_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/landing_screen.dart';
import 'screens/schedules_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/shared_notebook_screen.dart';
import 'screens/workspace_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const AgenticNotebookApp(),
    ),
  );
}

class AgenticNotebookApp extends StatelessWidget {
  const AgenticNotebookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Agentic Notebook · AI notebooks that write, draw and research for you',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      initialRoute: '/',
      onGenerateRoute: (settings) {
        final name = settings.name ?? '/';
        if (name == '/sign-in') {
          return MaterialPageRoute(builder: (_) => const AuthScreen(isSignUp: false));
        }
        if (name == '/sign-up') {
          return MaterialPageRoute(builder: (_) => const AuthScreen(isSignUp: true));
        }
        if (name == '/dashboard') {
          return MaterialPageRoute(builder: (_) => const DashboardScreen());
        }
        if (name == '/schedules') {
          return MaterialPageRoute(builder: (_) => const SchedulesScreen());
        }
        if (name == '/settings') {
          return MaterialPageRoute(builder: (_) => const SettingsScreen());
        }
        if (name == '/notebook') {
          final id = settings.arguments?.toString() ?? '';
          return MaterialPageRoute(builder: (_) => WorkspaceScreen(notebookId: id));
        }
        if (name == '/share') {
          final slug = settings.arguments?.toString() ?? '';
          return MaterialPageRoute(builder: (_) => SharedNotebookScreen(slug: slug));
        }
        if (name.startsWith('/share/')) {
          final slug = name.replaceFirst('/share/', '');
          return MaterialPageRoute(builder: (_) => SharedNotebookScreen(slug: slug));
        }
        return MaterialPageRoute(builder: (_) => const LandingScreen());
      },
    );
  }
}
