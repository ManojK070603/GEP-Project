import 'package:flutter/material.dart';
import 'package:gep_partner_app/core/constants/app_colors.dart';
import 'package:gep_partner_app/core/network/api_client.dart';
import 'kyc_approval_screen.dart';

class GipApprovalsScreen extends StatefulWidget {
  const GipApprovalsScreen({super.key});

  @override
  State<GipApprovalsScreen> createState() => _GipApprovalsScreenState();
}

class _GipApprovalsScreenState extends State<GipApprovalsScreen> {
  bool _isLoading = false;
  bool _initialLoaded = false;
  List<Map<String, dynamic>> _pendingUsers = [];

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);

    try {
      final res = await ApiClient.instance.get('gep-users');
      final raw = res['data'];
      final List data = raw is List ? raw : [];

      _pendingUsers = data.where((user) {
        final kycStatus = (user['kyc_status'] ?? '').toString().toUpperCase();
        return kycStatus == 'PENDING';
      }).toList().cast<Map<String, dynamic>>();
    } catch (e) {
      debugPrint("ERROR fetching GEP users: $e");
    }

    setState(() {
      _isLoading = false;
      _initialLoaded = true;
    });
  }

  void _openKycReview(Map<String, dynamic> user) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => KYCApprovalScreen(),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Text(
            "Pending Institutions",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange.shade100,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "${_pendingUsers.length} pending",
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading && !_initialLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.purple),
      );
    }

    if (_pendingUsers.isEmpty) {
      return RefreshIndicator(
        onRefresh: _fetchUsers,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: const Center(
              child: Text(
                "No pending approvals",
                style: TextStyle(color: Colors.grey),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchUsers,
      child: ListView.builder(
        padding: const EdgeInsets.all(12),
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _pendingUsers.length,
        itemBuilder: (context, index) {
          final user = _pendingUsers[index];
          return _buildApprovalCard(user);
        },
      ),
    );
  }

  Widget _buildApprovalCard(Map<String, dynamic> user) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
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
          Text(
            user['name'] ?? 'N/A',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(user['email'] ?? 'No email'),
          Text(user['phone'] ?? 'No phone'),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: () => _openKycReview(user),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text("Review KYC"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text(
          'GIP Approvals',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }
}
