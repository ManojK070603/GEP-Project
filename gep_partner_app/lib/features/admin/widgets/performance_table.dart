import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';

class PerformanceTable extends StatelessWidget {
  final List<Map<String, dynamic>> tableData;

  const PerformanceTable({super.key, required this.tableData});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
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
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'User Performance Leaderboard',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(AppColors.background),
              columns: const [
                DataColumn(label: Text('Rank', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('User', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Score', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Leads', style: TextStyle(fontWeight: FontWeight.bold))),
                DataColumn(label: Text('Status', style: TextStyle(fontWeight: FontWeight.bold))),
              ],
              rows: tableData.map((user) {
                return DataRow(cells: [
                  DataCell(Text('#${user['rank'] ?? '-'}')),
                  DataCell(
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          user['name'] ?? 'N/A',
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        Text(
                          user['gep_id'] ?? 'N/A',
                          style: const TextStyle(fontSize: 11, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  DataCell(Text('${user['score'] ?? 0}%')),
                  DataCell(Text('${user['leads'] ?? 0}')),
                  DataCell(_buildStatusChip(user['score'] ?? 0)),
                ]);
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(int score) {
    Color color;
    String label;

    if (score >= 75) {
      color = AppColors.success;
      label = 'Excellent';
    } else if (score >= 50) {
      color = AppColors.info;
      label = 'Good';
    } else if (score >= 25) {
      color = AppColors.warning;
      label = 'Average';
    } else {
      color = AppColors.error;
      label = 'Poor';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
      ),
    );
  }
}
