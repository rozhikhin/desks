import 'package:flutter/material.dart';

/// Waiting screen while the session check is in progress.
class SplashPage extends StatelessWidget {
  /// Shown for `/splash`.
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
