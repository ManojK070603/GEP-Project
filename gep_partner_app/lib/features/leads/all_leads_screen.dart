import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

class AllLeadsScreen extends StatefulWidget {
  const AllLeadsScreen({super.key});

  @override
  State<AllLeadsScreen> createState() => _AllLeadsScreenState();
}

class _AllLeadsScreenState extends State<AllLeadsScreen> {
  String _maskName(String name) {
    if (name.isEmpty) return name;
    final parts = name.split(' ');
    final first = parts.first;
    final lastInitial = parts.length > 1 ? '${parts.last[0]}.' : '';
    final maskLen = first.length > 2 ? 2 : 1;
    final masked = '${first.substring(0, maskLen)}**';
    return '$masked $lastInitial'.trim();
  }

  Color _stageColor(String stage) {
    switch (stage) {
      case 'Converted':
        return AppColors.success;
      case 'Lost':
        return AppColors.error;
      case 'Contacted':
      case 'Counselling Booked':
        return AppColors.info;
      case 'Docs Pending':
        return AppColors.warning;
      case 'Offer':
      case 'Visa':
        return AppColors.secondary;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final leads = [
      {
        'name': 'Priya Singh',
        'city': 'Mumbai',
        'country': 'Australia',
        'stage': 'Converted',
        'updated': '15 Feb 2026',
        'institution': 'University of Melbourne',
      },
      {
        'name': 'Vikram Patel',
        'city': 'Bangalore',
        'country': 'USA',
        'stage': 'Counselling Booked',
        'updated': '14 Feb 2026',
        'institution': 'Boston University',
      },
      {
        'name': 'Neha Sharma',
        'city': 'Pune',
        'country': 'UK',
        'stage': 'Docs Pending',
        'updated': '13 Feb 2026',
        'institution': 'Oxford University',
      },
      {
        'name': 'Arjun Desai',
        'city': 'Ahmedabad',
        'country': 'Canada',
        'stage': 'Offer',
        'updated': '12 Feb 2026',
        'institution': 'University of Toronto',
      },
      {
        'name': 'Sophia Iyer',
        'city': 'Chennai',
        'country': 'Germany',
        'stage': 'Contacted',
        'updated': '11 Feb 2026',
        'institution': 'Technical University Munich',
      },
    ];

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'All Leads',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.p16),
            child: Column(
              children: [
                ListView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: leads.length,
                  itemBuilder: (context, index) {
                    final lead = leads[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSizes.p12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.r12),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.p12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    _maskName(lead['name'] as String),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: _stageColor(lead['stage'] as String).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    lead['stage'] as String,
                                    style: TextStyle(
                                      color: _stageColor(lead['stage'] as String),
                                      fontWeight: FontWeight.w600,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.p8),
                            Row(
                              children: [
                                Icon(Icons.location_on, size: 14, color: Colors.grey.shade600),
                                const SizedBox(width: 4),
                                Text(
                                  '${lead['city']}, ${lead['country']}',
                                  style: TextStyle(color: Colors.grey.shade700, fontSize: 12),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.p8),
                            Text(
                              'Institution: ${lead['institution']}',
                              style: TextStyle(
                                color: Colors.grey.shade600,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: AppSizes.p8),
                            Text(
                              'Updated: ${lead['updated']}',
                              style: TextStyle(
                                color: Colors.grey.shade500,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
