import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_sizes.dart';

class CampaignSpecificScreen extends StatefulWidget {
  const CampaignSpecificScreen({super.key});

  @override
  State<CampaignSpecificScreen> createState() => _CampaignSpecificScreenState();
}

class _CampaignSpecificScreenState extends State<CampaignSpecificScreen> {
  String _selectedType = 'All Types';
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, dynamic>> _contentItems = [
    {
      'title': 'Germany Fall 2024 Guide',
      'type': 'Image',
      'folder': 'Germany Campaign',
      'date': 'Feb 10, 2025',
      'expiry': 'Mar 10, 2025',
      'platforms': ['Website', 'Email', 'LinkedIn'],
      'isExpired': false,
      'isLocked': false,
    },
    {
      'title': 'IELTS Offer Campaign Banner',
      'type': 'Image',
      'folder': 'IELTS Campaign',
      'date': 'Jan 15, 2025',
      'expiry': 'Feb 01, 2025',
      'platforms': ['Email', 'Website'],
      'isExpired': true,
      'isLocked': false,
    },
    {
      'title': 'UK Universities Promotional Video',
      'type': 'Video',
      'folder': 'UK Campaign',
      'date': 'Feb 05, 2025',
      'expiry': 'Mar 05, 2025',
      'platforms': ['Website', 'WhatsApp', 'YouTube'],
      'isExpired': false,
      'isLocked': false,
    },
    {
      'title': 'Student Success Campaign',
      'type': 'Image',
      'folder': 'Success Stories',
      'date': 'Dec 20, 2024',
      'expiry': 'Jan 20, 2025',
      'platforms': ['Email', 'Website', 'WhatsApp'],
      'isExpired': true,
      'isLocked': false,
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Campaign Specific',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: AppSizes.p8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFD32F2F),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                '1',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.white,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search and Filter Row
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSizes.p4),
                child: Row(
                  children: [
                    // Search Field
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search content...',
                          hintStyle: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                          prefixIcon: const Icon(Icons.search,
                              color: AppColors.textSecondary, size: 20),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE0E0E0),
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: Color(0xFFE0E0E0),
                            ),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: AppSizes.p12,
                            horizontal: AppSizes.p8,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSizes.p12),
                    // Type Dropdown
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSizes.p12,
                        vertical: AppSizes.p8,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE0E0E0)),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: DropdownButton<String>(
                        value: _selectedType,
                        underline: const SizedBox(),
                        items: ['All Types', 'Images', 'Videos']
                            .map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              style: const TextStyle(
                                fontSize: 13,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (String? newValue) {
                          if (newValue != null) {
                            setState(() => _selectedType = newValue);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              ),

              // Single column list: 1 card per row
              Column(
                children: _contentItems
                    .map((item) => Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: AppSizes.p8),
                          child: _buildContentCard(item),
                        ))
                    .toList(),
              ),

              const SizedBox(height: AppSizes.p24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContentCard(Map<String, dynamic> item) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Row: Badges and Menu
            Padding(
              padding: const EdgeInsets.all(AppSizes.p12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        if (!item['isExpired'])
                          _buildBadge('Downloadable', Colors.green),
                        if (item['isExpired'])
                          _buildBadge('Expired', const Color(0xFFD32F2F)),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.star_border,
                            size: 20, color: AppColors.textPrimary),
                        onPressed: () {},
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                      PopupMenuButton<String>(
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            child: Row(
                              children: const [
                                Icon(Icons.visibility,
                                    size: 18, color: AppColors.textSecondary),
                                SizedBox(width: 8),
                                Text('View Details',
                                    style: TextStyle(fontSize: 13)),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            child: Row(
                              children: const [
                                Icon(Icons.download,
                                    size: 18, color: AppColors.textSecondary),
                                SizedBox(width: 8),
                                Text('Download',
                                    style: TextStyle(fontSize: 13)),
                              ],
                            ),
                          ),
                          PopupMenuItem(
                            child: Row(
                              children: const [
                                Icon(Icons.delete,
                                    size: 18, color: Color(0xFFD32F2F)),
                                SizedBox(width: 8),
                                Text('Delete',
                                    style: TextStyle(
                                        fontSize: 13, color: Color(0xFFD32F2F))),
                              ],
                            ),
                          ),
                        ],
                        child: const Icon(Icons.more_vert,
                            size: 20, color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Content Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFF2196F3).withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      item['type'] == 'Video' ? Icons.videocam : Icons.image,
                      color: const Color(0xFF2196F3),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['title'],
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item['type'],
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSizes.p8),
            // Info Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoRow('📁', item['folder']),
                  const SizedBox(height: 4),
                  _buildInfoRow('📅', item['date']),
                  if (item['expiry'] != null) ...[
                    const SizedBox(height: 4),
                    _buildInfoRow('⏰', item['expiry']),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSizes.p8),
            // Platform Tags
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p8),
              child: Wrap(
                spacing: 4,
                runSpacing: 4,
                children: (item['platforms'] as List<String>)
                    .map((platform) => _buildPlatformChip(platform))
                    .toList(),
              ),
            ),
            const SizedBox(height: 10.0),
            // Bottom Row: Badge and Links
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildBadge('Unlocked', Colors.green),
                  Wrap(
                    spacing: AppSizes.p12,
                    children: [
                      GestureDetector(
                        onTap: () {},
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.info_outline,
                                size: 14, color: Color(0xFF2196F3)),
                            SizedBox(width: 4),
                            Text(
                              'Details',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF2196F3),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () {},
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.share,
                                size: 14, color: Color(0xFF2196F3)),
                            SizedBox(width: 4),
                            Text(
                              'Share',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF2196F3),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10.0),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildPlatformChip(String platform) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F7),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        platform,
        style: const TextStyle(
          fontSize: 10,
          color: AppColors.textSecondary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String icon, String text) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 12)),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
