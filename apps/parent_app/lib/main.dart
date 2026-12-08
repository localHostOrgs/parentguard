import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

import 'parent/parent_sign_in_screen.dart';

void main() {
  runApp(const ParentGuardApp());
}

class ParentGuardApp extends StatelessWidget {
  const ParentGuardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParentGuard',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const ParentSignInScreen(),
    );
  }
}
