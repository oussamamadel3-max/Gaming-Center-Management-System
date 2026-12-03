import 'package:flutter/material.dart';

/// Temporary stand-in for a screen not yet built.
///
/// Replaced by `lib/features/<name>/presentation/` screens in
/// `TASK-019`–`TASK-027` (see `lib/features/README.md`).
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(child: Text(title)),
    );
  }
}
