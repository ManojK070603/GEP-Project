import 'package:flutter/material.dart';

/// Messages Page - Tab content only
class MessagesPage extends StatelessWidget {
  final bool isEmbedded;

  const MessagesPage({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              color: Colors.green.shade400,
              width: double.infinity,
              height: 300,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.mail, size: 64, color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Messages Tab',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'This is the Messages tab content. Messages list will go here.',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}