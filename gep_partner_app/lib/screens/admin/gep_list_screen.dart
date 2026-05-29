import 'dart:async';
import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/core/network/api_client.dart';
import 'package:gep_partner_app/services/auth_service.dart';

class GepListScreen extends StatefulWidget {
  const GepListScreen({super.key});

  @override
  State<GepListScreen> createState() => _GepListScreenState();
}

class _GepListScreenState extends State<GepListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  bool _loading = false;
  bool _initialLoaded = false;
  List<Map<String, dynamic>> _gepList = [];

  @override
  void initState() {
    super.initState();
    _checkAccess();
    _fetchGepUsers();
  }

  Future<void> _checkAccess() async {
    final isAdmin = await AuthService.isAdmin();
    if (!isAdmin && mounted) {
      Navigator.pushReplacementNamed(context, '/login');
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _fetchGepUsers(search: value.trim());
    });
  }

  Future<void> _fetchGepUsers({String? search}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
    });

    try {
      final query = <String, dynamic>{
        if (search != null && search.isNotEmpty) 'search': search,
      };

      final res = await ApiClient.instance.get('gep-users', query: query);
      final raw = res['data'];
      final users = raw is List
          ? List<Map<String, dynamic>>.from(raw)
          : <Map<String, dynamic>>[];

      setState(() {
        _gepList = users;
        _initialLoaded = true;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _initialLoaded = true;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching GEP users: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'GEP List',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: _initialLoaded
                ? _buildList()
                : Center(
                    child: _loading
                        ? const CircularProgressIndicator(color: AppColors.purple)
                        : const SizedBox.shrink(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search users...',
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: const Color(0xFFF1F3F4),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _buildIconButton(Icons.sort, () {}),
          _buildIconButton(Icons.calendar_today, () {}),
          _buildIconButton(Icons.filter_list, () {}),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3F4),
        borderRadius: BorderRadius.circular(10),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.grey.shade700, size: 22),
        onPressed: onPressed,
        padding: const EdgeInsets.all(8),
        constraints: const BoxConstraints(),
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 6,
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                user['name'] ?? 'N/A',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.orange,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  (user['kyc_status'] ?? 'PENDING').toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _buildRow("Email", user['email']),
          _buildRow("Phone", user['phone'] ?? 'N/A'),
          _buildRow("City", user['city'] ?? 'N/A'),
          _buildRow(
            "Total Leads",
            (user['total_leads'] ?? 0).toString(),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton(
              onPressed: () {
                _openUserDetails(user);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text("View"),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String? value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(
              "$label:",
              style: const TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value ?? 'N/A',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  void _openUserDetails(Map user) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Viewing details for ${user['name']}')),
    );
  }

  Widget _buildList() {
    if (_gepList.isEmpty && !_loading) {
      return RefreshIndicator(
        onRefresh: () => _fetchGepUsers(search: _searchController.text.trim()),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: const Center(child: Text('No GEP users found')),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _fetchGepUsers(search: _searchController.text.trim()),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        itemCount: _gepList.length + (_loading ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _gepList.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: CircularProgressIndicator(color: AppColors.purple),
              ),
            );
          }

          final item = _gepList[index];
          return _buildUserCard(item);
        },
      ),
    );
  }
}
