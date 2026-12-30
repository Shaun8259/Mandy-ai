import 'package:flutter/material.dart';

import 'screens/auth_screen.dart';
import 'screens/shell.dart';
import 'services/firebase_service.dart';
import 'theme.dart';

class MandyApp extends StatefulWidget {
  const MandyApp({super.key});
  @override
  State<MandyApp> createState() => _MandyAppState();
}

class _MandyAppState extends State<MandyApp> {
  late final _authState = FirebaseService.instance.authStateChanges;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<MandyPalette>(
        valueListenable: activeMandyPalette,
        builder: (context, _, __) => MaterialApp(
          title: 'MANDY AI',
          debugShowCheckedModeBanner: false,
          theme: buildMandyTheme(),
          home: StreamBuilder(
            stream: _authState,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }
              if (snapshot.data != null) {
                return MandyShell(
                  onSignOut: () => FirebaseService.instance.signOut(),
                );
              }
              return AuthScreen(onAuthenticated: () {});
            },
          ),
        ),
      );
}
