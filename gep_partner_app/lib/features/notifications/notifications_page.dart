import 'package:flutter/material.dart';

/// Notifications Page - simple placeholder for tab content
class NotificationsPage extends StatelessWidget {
  final bool isEmbedded;

  const NotificationsPage({super.key, this.isEmbedded = false});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              color: Colors.blue.shade400,
              width: double.infinity,
              height: 300,
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications, size: 64, color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Notifications Tab',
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
                'This is the Notifications tab content. Notifications will go here.',
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
