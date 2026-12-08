import 'package:flutter/material.dart';
import 'package:shared_ui/shared_ui.dart';

import 'child/child_pairing_screen.dart';

void main() {
  runApp(const ParentGuardChildApp());
}

class ParentGuardChildApp extends StatelessWidget {
  const ParentGuardChildApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ParentGuard Child',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const ChildPairingScreen(),
    );
  }
}
