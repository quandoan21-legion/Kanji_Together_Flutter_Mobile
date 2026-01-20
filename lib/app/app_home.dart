// This file defines the first screen widget for the app.
// It keeps the home screen choice in a tiny, readable place.

// This brings in the base Flutter widget types.
import 'package:flutter/material.dart';
// This provides auth state for routing decisions.
import 'package:provider/provider.dart';

// This is the existing main layout screen for the app.
import '../screens/main_layout.dart';
// This is the login entry screen.
import '../screens/login_page.dart';
// This provides auth state.
import '../providers/auth_provider.dart';

// This widget points MaterialApp.home to the actual screen.
class AppHome extends StatelessWidget {
  // This is a simple constructor with a key for Flutter.
  const AppHome({super.key});

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    if (authProvider.isInitializing) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!authProvider.isAuthenticated) {
      return const LoginPage();
    }

    return const MainLayout();
  }
}
