import 'package:flutter/material.dart';

// BACKUP FILE - Created during refactor to remove duplicate bottom navigation
// Original location: lib/widgets/bottom_nav_card.dart
// Enhanced with improved UI styling and responsiveness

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
    final screenWidth = MediaQuery.of(context).size.width;
    // Use 82% width for better responsive behavior
    final navWidth = screenWidth * 0.82;
    
    return Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: Container(
          height: 60,
          width: navWidth,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFD81B60),
                Color(0xFF1A237E),
              ],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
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
        ),
      ),
    );
  }

  Widget _buildIcon(IconData icon, int index) {
    final bool isSelected = selectedIndex == index;

    return GestureDetector(
      onTap: () => onIconTap(index),
      child: AnimatedScale(
        duration: const Duration(milliseconds: 200),
        scale: isSelected ? 1.15 : 1.0,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: isSelected ? 1.0 : 0.6,
          child: Icon(
            icon,
            size: 24,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
