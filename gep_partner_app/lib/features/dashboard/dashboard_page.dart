import 'package:flutter/material.dart';
import 'dashboard_content_page.dart';

/// Simplified DashboardPage kept for compatibility — returns the
/// full-screen `DashboardContentPage`. The bottom-navigation/tab
/// system has been removed; `DashboardContentPage` is the authoritative
/// full-screen dashboard now.
class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const DashboardContentPage();
  }
}
