import 'package:flutter/material.dart';
import '../../services/partners_service.dart';

class AllPartnersPage extends StatefulWidget {
  const AllPartnersPage({super.key});

  @override
  State<AllPartnersPage> createState() => _AllPartnersPageState();
}

class _AllPartnersPageState extends State<AllPartnersPage> {
  late Future<List<Map<String, dynamic>>> _partnersFuture;

  @override
  void initState() {
    super.initState();
    _refreshPartners();
  }

  void _refreshPartners() {
    setState(() {
      _partnersFuture = PartnersService.listPartners();
    });
  }

  Future<void> _handleDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Partner'),
        content: const Text('Are you sure you want to delete this partner? This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.red))),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await PartnersService.deletePartner(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(success ? 'Partner deleted' : 'Failed to delete partner')),
        );
        if (success) _refreshPartners();
      }
    }
  }

  Future<void> _handleReinvite(String id) async {
    try {
      final success = await PartnersService.reinvitePartner(id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(success ? 'Invite sent' : 'Failed to send invite')),
        );
        if (success) _refreshPartners();
      }
    } catch (e) {
      debugPrint('Reinvite error: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to send invite')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('All Partners'),
        actions: [
          IconButton(onPressed: _refreshPartners, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _partnersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          final partners = snapshot.data ?? [];
          debugPrint("USERS LENGTH: ${partners.length}");
          if (partners.isEmpty) {
            return const Center(child: Text('No partners found'));
          }
          
          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: partners.length,
            itemBuilder: (context, index) {
              final user = partners[index];
              final String name = user['name'] ?? user['email'] ?? '';
              final String email = user['email'] ?? '';
              final String id = user['id'] ?? '';
              final String passwordStatus = user['password_status'] ?? 'NOT_SET';
              final bool isPasswordSet = passwordStatus == 'SET';
              final String gepId = user['gep_id'] ?? '';

              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    child: Text(
                      (user['name'] != null && user['name'].toString().isNotEmpty)
                          ? user['name'].toString()[0].toUpperCase()
                          : (email.isNotEmpty ? email[0].toUpperCase() : 'U'),
                      style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(
                        gepId,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(email),
                      const SizedBox(height: 4),
                      Text(
                        isPasswordSet ? "🟢 Password Set" : "🔴 Password Not Set",
                        style: TextStyle(
                          fontSize: 12,
                          color: isPasswordSet ? Colors.green : Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isPasswordSet ? Colors.green.withValues(alpha: 0.1) : Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isPasswordSet ? 'Active' : 'Pending Invite',
                          style: TextStyle(
                            fontSize: 10,
                            color: isPasswordSet ? Colors.green : Colors.orange,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.mail_outline, color: Colors.blue),
                        tooltip: 'Resend Invite',
                        onPressed: () => _handleReinvite(id),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: 'Delete Partner',
                        onPressed: () => _handleDelete(id),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
