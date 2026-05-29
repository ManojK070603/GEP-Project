import 'package:flutter/material.dart';

// ⚠️ DEPRECATED: This file is no longer in use.
// Use bottom_nav_backup.dart instead (it has been restored as the active version).
// This file is kept for reference only. Delete if confirmed backup is stable.

@Deprecated('Use BottomNavCard from bottom_nav_backup.dart instead')
class BottomNavCard extends StatelessWidget {
  final int selectedIndex;
  final Function(int) onIconTap;

  const BottomNavCard({
    super.key,
    required this.selectedIndex,
    required this.onIconTap,
  }) : super();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 70,
      margin: const EdgeInsets.only(bottom: 20),
      width: MediaQuery.of(context).size.width * 0.75,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFD81B60),
            Color(0xFF1A237E),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 15,
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildIcon(Icons.dashboard, 0),
          _buildIcon(Icons.chat_bubble_outline, 1),
          _buildIcon(Icons.notifications_none, 2),
          _buildIcon(Icons.person_outline, 3),
        ],
      ),
    );
  }

  Widget _buildIcon(IconData icon, int index) {
    final bool isSelected = selectedIndex == index;

    return GestureDetector(
      onTap: () => onIconTap(index),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: isSelected ? 1.1 : 1.0,
        child: Icon(
          icon,
          size: 24,
          color: isSelected
              ? Colors.white
              : Colors.white.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
