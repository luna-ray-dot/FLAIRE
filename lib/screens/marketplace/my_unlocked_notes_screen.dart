import 'package:flutter/material.dart';

/// My Unlocked Notes Screen - Placeholder
class MyUnlockedNotesScreen extends StatelessWidget {
  const MyUnlockedNotesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('My Unlocked Notes'),
      ),
      body: const Center(
        child: Text(
          'My Unlocked Notes Screen\nComing Soon',
          style: TextStyle(color: Colors.white, fontSize: 18),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
