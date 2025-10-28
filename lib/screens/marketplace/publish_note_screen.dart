import 'package:flutter/material.dart';

/// Publish Note Screen - Placeholder
class PublishNoteScreen extends StatelessWidget {
  const PublishNoteScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Publish Note'),
      ),
      body: const Center(
        child: Text(
          'Publish Note Screen\nComing Soon',
          style: TextStyle(color: Colors.white, fontSize: 18),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
