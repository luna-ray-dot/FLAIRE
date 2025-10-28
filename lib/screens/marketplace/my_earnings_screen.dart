import 'package:flutter/material.dart';

/// My Earnings Screen - Placeholder
class MyEarningsScreen extends StatelessWidget {
  const MyEarningsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('My Earnings'),
      ),
      body: const Center(
        child: Text(
          'My Earnings Screen\nComing Soon',
          style: TextStyle(color: Colors.white, fontSize: 18),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
