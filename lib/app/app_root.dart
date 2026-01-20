// This file defines the very top widget of the app.
// It exists so the app root is easy to find and read.

// This brings in the basic Flutter widget types.
import 'package:flutter/material.dart';
// This provides the provider wiring for app services.
import 'package:provider/provider.dart';

// This widget builds the MaterialApp configuration.
import 'app_material.dart';
// This provider owns auth state for the app.
import '../providers/auth_provider.dart';

// This widget is the root of the widget tree.
class AppRoot extends StatelessWidget {
  // This is a simple constructor with a key for Flutter.
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    // This wires providers above the MaterialApp tree.
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider()..loadFromStorage(),
        ),
      ],
      child: const AppMaterial(),
    );
  }
}
