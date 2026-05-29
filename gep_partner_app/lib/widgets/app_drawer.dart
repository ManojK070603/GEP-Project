import 'package:flutter/material.dart';
import '../app/routes.dart';
import '../core/constants/app_colors.dart';
import '../core/constants/app_sizes.dart';
import '../features/earnings/payout_page.dart';
import '../features/creatives/marketing_page.dart';
import '../features/reporting/reporting_page.dart';
import '../features/partnerships/partnerships_page.dart';
import '../features/announcements/announcements_page.dart';
import '../services/auth_service.dart';
import '../features/admin/add_partner_screen.dart';
import '../features/admin/kyc_approval_screen.dart';
import '../features/admin/all_partners_page.dart';
import '../features/admin/upload_content_screen.dart';
import '../features/meetings/meetings_dashboard_page.dart';
import '../features/admin/admin_counselling_students_screen.dart';
import '../features/learning/my_learning_page.dart';
import '../features/leads/converted_students_screen.dart';
import '../features/admin/admin_payout_queue_screen.dart';

class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key});

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

class _AppDrawerState extends State<AppDrawer> with TickerProviderStateMixin {
  bool _isLeadExpanded = false;
  int _selectedLeadIndex = -1;
  late AnimationController _expandController;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _expandController.dispose();
    super.dispose();
  }

  void _toggleLeadExpansion() {
    setState(() {
      _isLeadExpanded = !_isLeadExpanded;
      if (_isLeadExpanded) {
        _expandController.forward();
      } else {
        _expandController.reverse();
        _selectedLeadIndex = -1;
      }
    });
  }

  void _selectLeadSubItem(int index, String route) {
    setState(() {
      _selectedLeadIndex = index;
    });
    Navigator.pop(context);
    Navigator.pushNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    final futureIsAdmin = AuthService.isAdmin();
    return Drawer(
      child: SafeArea(
        child: FutureBuilder<bool>(
          future: futureIsAdmin,
          builder: (context, snapshot) {
            final isAdmin = snapshot.data == true;
            if (isAdmin) {
              return _buildAdminDrawer(context);
            }
            return _buildPartnerDrawer(context);
          },
        ),
      ),
    );
  }

  Widget _buildPartnerDrawer(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.p16),
      children: [
        _buildDrawerHeader(),
        const SizedBox(height: AppSizes.p16),
        _buildLeadManagementSection(admin: false),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(icon: Icons.inbox, label: 'Inbox'),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.school,
          label: 'My Learning',
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const MyLearningPage()),
            );
          },
        ),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.account_balance_wallet,
          label: 'Payout',
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (context) => const PayoutPage()));
          },
        ),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.campaign,
          label: 'Marketing',
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (context) => const MarketingPage()));
          },
        ),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.bar_chart,
          label: 'Reporting',
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (context) => const ReportingPage()));
          },
        ),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.speed,
          label: 'Performance',
          onTap: () => _navigateTo(context, AppRoutes.performance),
        ),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.handshake,
          label: 'Partnerships',
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (context) => const PartnershipsPage()));
          },
        ),
        const SizedBox(height: AppSizes.p12),
        _DrawerBubble(
          icon: Icons.announcement,
          label: 'Announcements',
          onTap: () {
            Navigator.pop(context);
            Navigator.push(context, MaterialPageRoute(builder: (context) => const AnnouncementsPage()));
          },
        ),
      ],
    );
  }

  Widget _buildAdminDrawer(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSizes.p16),
      children: [
        _buildDrawerHeader(),
        const SizedBox(height: AppSizes.p24),
        _buildSectionHeader('CRM'),
        const SizedBox(height: AppSizes.p8),
        _buildExpandableMenu(
          icon: Icons.assignment,
          label: 'Lead Management',
          backgroundColor: const Color(0xFFF3E5F5), // Light purple background
          items: [
            _buildSubMenuItem('GEP Lead List', Icons.circle, () => _navigateTo(context, AppRoutes.gepLeadList), isCircle: true, route: AppRoutes.gepLeadList),
            _buildSubMenuItem('GEP Lead Pipeline', Icons.circle, () => _navigateTo(context, AppRoutes.gepPartnerPipeline), isCircle: true, route: AppRoutes.gepPartnerPipeline),
            _buildSubMenuItem('Add GEP Lead', Icons.circle, () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddPartnerScreen(),
                ),
              );
            }, isCircle: true),
          ],
        ),
        const SizedBox(height: AppSizes.p12),
        _buildExpandableMenu(
          icon: Icons.business,
          label: 'GEP Management',
          items: [
            _buildSubMenuItem('GEP Onboarding', Icons.person_add_outlined, () => Navigator.pushNamed(context, '/admin/kyc-list')),
            _buildSubMenuItem('GEP List', Icons.list_alt_outlined, () => Navigator.pushNamed(context, '/admin/gep-list')),
            _buildSubMenuItem('GIP Approvals', Icons.how_to_reg_outlined, () {}),
            _buildSubMenuItem('Reports', Icons.bar_chart_outlined, () {}),
            _buildSubMenuItem('LMS / Training', Icons.school_outlined, () {}),
            _buildSubMenuItem('Performance', Icons.speed_outlined, () {}),
          ],
        ),
        const SizedBox(height: AppSizes.p12),
        _buildExpandableMenu(
          icon: Icons.school_outlined,
          label: 'Student Management',
          items: [
            _buildSubMenuItem('Counselling Students', Icons.psychology, () {
              Navigator.pop(context);
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AdminCounsellingStudentsScreen()));
            }),
            _buildSubMenuItem('Converted Students', Icons.check_circle_outline, () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const ConvertedStudentsScreen(),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(
          Icons.contact_phone_outlined,
          'All Contacts',
          () => _navigateTo(context, AppRoutes.allContacts),
        ),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.inbox_outlined, 'Inbox', () {}),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.account_balance_wallet_outlined, 'Payouts', () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const AdminPayoutQueueScreen()),
          );
        }),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.campaign_outlined, 'Marketing', () => _navigateTo(context, AppRoutes.marketing)),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.announcement_outlined, 'Announcements', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AnnouncementsPage()));
        }),
        const SizedBox(height: AppSizes.p24),
        _buildSectionHeader('PARTNER MANAGEMENT'),
        const SizedBox(height: AppSizes.p8),
        _buildAdminMenuItem(Icons.groups_outlined, 'All Partners', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AllPartnersPage()));
        }),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.person_add_outlined, 'Add Partner', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddPartnerScreen()));
        }),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.verified_user_outlined, 'KYC Approvals', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (context) => const KYCApprovalScreen()));
        }),
        const SizedBox(height: AppSizes.p12),
        _buildAdminMenuItem(Icons.cloud_upload_outlined, 'Upload Content', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (context) => const UploadContentScreen()));
        }),
        const SizedBox(height: AppSizes.p24),
        _buildSectionHeader('LEARNING MANAGEMENT'),
        const SizedBox(height: AppSizes.p8),
        _buildAdminMenuItem(Icons.auto_stories_outlined, 'LMS Admin', () {}),
        const SizedBox(height: AppSizes.p24),
        _buildSectionHeader('OTHERS'),
        const SizedBox(height: AppSizes.p8),
        _buildAdminMenuItem(Icons.upload_file_outlined, 'Uploads', () {}),
        _buildAdminMenuItem(Icons.groups_outlined, 'All Partners', () {
          Navigator.pop(context);
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AllPartnersPage()));
        }),
      ],
    );
  }

  Widget _buildDrawerHeader() {
    return Container(
      padding: const EdgeInsets.all(AppSizes.p16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppSizes.r16),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Center(child: Image.asset('assets/images/GEP.png', height: 64, fit: BoxFit.contain)),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.grey.shade600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildAdminMenuItem(IconData icon, String label, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p12),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F3F5),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.black87, size: 22),
              const SizedBox(width: AppSizes.p12),
              Text(
                label,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandableMenu({
    required IconData icon,
    required String label,
    required List<Widget> items,
    Color? backgroundColor,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor ?? const Color(0xFFF2F3F5),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          leading: Icon(icon, color: Colors.black87, size: 22),
          title: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: Colors.black87),
          ),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          children: items,
        ),
      ),
    );
  }

  Widget _buildSubMenuItem(String label, IconData icon, VoidCallback onTap, {bool isCircle = false, String? route}) {
    final bool isSelected = route != null && ModalRoute.of(context)?.settings.name == route;

    return ListTile(
      contentPadding: const EdgeInsets.only(left: 32, right: 16),
      dense: true,
      selected: isSelected,
      selectedTileColor: AppColors.purple.withValues(alpha: 0.1),
      leading: Icon(
        icon,
        size: isCircle ? 8 : 18,
        color: isSelected ? AppColors.purple : (isCircle ? Colors.grey.shade600 : AppColors.purple),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
          fontSize: 13,
          color: isSelected ? AppColors.purple : Colors.black87,
        ),
      ),
      onTap: onTap,
    );
  }

  void _navigateTo(BuildContext context, String route) {
    Navigator.pop(context);
    Navigator.pushNamed(context, route);
  }

  Widget _buildLeadManagementSection({required bool admin}) {
    return Column(
      children: [
        // Lead Management Parent Item
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: _toggleLeadExpansion,
            borderRadius: BorderRadius.circular(24),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p12),
              decoration: BoxDecoration(
                color: _isLeadExpanded ? const Color(0xFFFFE4E9) : const Color(0xFFF2F3F5),
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.assignment,
                        color: _isLeadExpanded ? AppColors.purple : Colors.black87,
                      ),
                      const SizedBox(width: AppSizes.p12),
                      Text(
                        'Lead Management',
                        style: TextStyle(
                          fontWeight: _isLeadExpanded ? FontWeight.w700 : FontWeight.w700,
                          color: _isLeadExpanded ? AppColors.purple : Colors.black87,
                        ),
                      ),
                    ],
                  ),
                  AnimatedRotation(
                    turns: _isLeadExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      color: _isLeadExpanded ? AppColors.purple : Colors.black87,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Sub Items
        if (_isLeadExpanded)
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeInOut,
            child: Column(
              children: [
                const SizedBox(height: AppSizes.p8),
                _buildLeadSubItem(
                  index: 0,
                  label: 'All Contacts',
                  route: AppRoutes.allContacts,
                ),
                const SizedBox(height: AppSizes.p8),
                _buildLeadSubItem(
                  index: 1,
                  label: 'All Leads',
                  route: '/all-leads',
                ),
                const SizedBox(height: AppSizes.p8),
                _buildLeadSubItem(
                  index: 2,
                  label: 'Student Lead Pipeline',
                  route: '/student-lead-pipeline',
                ),
                const SizedBox(height: AppSizes.p8),
                ListTile(
                  leading: Icon(Icons.calendar_today),
                  title: Text('Meetings Dashboard'),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const MeetingsDashboardPage(),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppSizes.p8),
                if (!admin)
                  _buildLeadSubItem(
                    index: 3,
                    label: 'Add Leads',
                    route: '/add-lead',
                  ),
              ],
            ),
          ),
      ],
    );
  }


  Widget _buildLeadSubItem({
    required int index,
    required String label,
    required String route,
  }) {
    final isSelected = _selectedLeadIndex == index;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _selectLeadSubItem(index, route),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.only(left: 32, right: AppSizes.p16, top: AppSizes.p8, bottom: AppSizes.p8),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? AppColors.blue : Colors.grey.shade400,
                ),
              ),
              const SizedBox(width: AppSizes.p12),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w500,
                  color: isSelected ? AppColors.blue : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerBubble extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _DrawerBubble({
    required this.icon,
    required this.label,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap ?? () => Navigator.pop(context),
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p12),
          decoration: BoxDecoration(
            color: const Color(0xFFF2F3F5),
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.black87),
              const SizedBox(width: AppSizes.p12),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}
