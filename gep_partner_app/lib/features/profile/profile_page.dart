import 'package:flutter/material.dart';
import '../../app/routes.dart';
import '../../services/auth_service.dart';
import '../admin/upload_content_screen.dart';
import 'profile_settings_page.dart';

/// Profile Page - Content-only screen for embedded use in Dashboard
/// No Scaffold, no bottom navigation, no drawer
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _notificationsOn = true;
  Map<String, dynamic>? _user;
  bool _loading = true;
  String? _error;
  bool isAdmin = false;

  void _toggleNotifications(bool v) => setState(() => _notificationsOn = v);

  void _signOut(BuildContext context) {
    // TODO: insert real logout logic (clear tokens, session)
    Navigator.pushNamedAndRemoveUntil(context, '/login', (r) => false);
  }

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await AuthService.currentUser();
      setState(() {
        _user = data;
        isAdmin = data?['is_superuser'] == true;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Failed to load profile';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Return body-only widget (no Scaffold) so MainContainer can provide AppBar/drawer/nav
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top profile header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white,
                boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.05), blurRadius: 12, offset: const Offset(0, 6))],
              ),
              child: Row(
                children: [
                  const CircleAvatar(radius: 40, backgroundImage: AssetImage('assets/images/avatar_placeholder.png')),
                  const SizedBox(width: 16),
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      '${_user?['first_name'] ?? ''}${(_user?['last_name'] ?? '').toString().trim().isEmpty ? '' : ' ${_user?['last_name']}'}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(20)),
                      child: Text((_user?['username'] ?? 'User'), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                    ),
                  ]),
                  const Spacer(),
                  IconButton(onPressed: () {/* edit action */}, icon: const Icon(Icons.edit_outlined))
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_loading) const Center(child: CircularProgressIndicator()),
            if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),

            // Cards list using reusable builder
            buildProfileTile(context, Icons.person_outline, 'Profile Settings', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileSettingsPage()))),
            const SizedBox(height: 14),
            // Notifications row with switch
            _NotificationRow(value: _notificationsOn, onChanged: _toggleNotifications),
            const SizedBox(height: 14),
            buildProfileTile(context, Icons.help_outline, 'Help & Support', onTap: () => Navigator.pushNamed(context, AppRoutes.helpSupport)),
            const SizedBox(height: 14),
            buildProfileTile(context, Icons.settings_outlined, 'Settings', onTap: () => Navigator.pushNamed(context, AppRoutes.settings)),

            const SizedBox(height: 14),
            if (isAdmin)
              GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const UploadContentScreen(),
                    ),
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    color: Colors.blue.withValues(alpha: 0.08),
                  ),
                  child: Row(
                    children: const [
                      Icon(Icons.upload_file, color: Colors.blue),
                      SizedBox(width: 12),
                      Text(
                        "Upload Learning Content",
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),

            const SizedBox(height: 30),
            // Sign out
            GestureDetector(
              onTap: () => _signOut(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.red.shade200), color: Color.fromRGBO(255, 0, 0, 0.02)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: const [Icon(Icons.logout, color: Colors.red), SizedBox(width: 8), Text('Sign Out', style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600))]),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

// Profile sections removed — new ProfilePage uses card-style option widgets

 
// (Removed unused helpers: _OptionCard and _NotificationCard)

// Simplified notification row used in profile body (switch on right)
class _NotificationRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _NotificationRow({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.notifications_active_outlined, color: Colors.orange),
            const SizedBox(width: 12),
            const Expanded(child: Text('Notifications', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
            Switch(value: value, onChanged: onChanged, activeThumbColor: Colors.teal, activeTrackColor: Colors.tealAccent),
          ],
        ),
      ),
    );
  }
}

Widget buildProfileTile(BuildContext context, IconData icon, String title, {required VoidCallback onTap}) {
  return Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        child: Row(children: [Icon(icon, color: Colors.teal), const SizedBox(width: 12), Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))), const Icon(Icons.chevron_right, color: Colors.grey)]),
      ),
    ),
  );
}
