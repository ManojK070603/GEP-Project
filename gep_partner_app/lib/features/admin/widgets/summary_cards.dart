import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';

class SummaryCards extends StatelessWidget {
  final int activeUsers;
  final double averageScore;
  final double trainingAverage;
  final double activityAverage;

  const SummaryCards({
    super.key,
    required this.activeUsers,
    required this.averageScore,
    required this.trainingAverage,
    required this.activityAverage,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.5,
      children: [
        _buildSummaryCard(
          'Active Users',
          activeUsers.toString(),
          Icons.people_outline,
          AppColors.blue,
        ),
        _buildSummaryCard(
          'Avg Score',
          '${averageScore.toStringAsFixed(1)}%',
          Icons.speed,
          AppColors.purple,
        ),
        _buildSummaryCard(
          'Training Avg',
          '${trainingAverage.toStringAsFixed(1)}%',
          Icons.school_outlined,
          AppColors.success,
        ),
        _buildSummaryCard(
          'Activity Avg',
          activityAverage.toStringAsFixed(1),
          Icons.assignment_outlined,
          AppColors.warning,
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Icon(icon, color: color, size: 20),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 24,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
