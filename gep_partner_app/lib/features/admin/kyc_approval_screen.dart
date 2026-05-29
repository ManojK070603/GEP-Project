import 'package:flutter/material.dart';

class KYCApprovalScreen extends StatefulWidget {
  const KYCApprovalScreen({super.key});

  @override
  State<KYCApprovalScreen> createState() => _KYCApprovalScreenState();
}

class _KYCApprovalScreenState extends State<KYCApprovalScreen> {
  final List<Map<String, String>> _items = [
    {"name": "Amit Kumar", "email": "amit@example.com", "phone": "9999999999", "documents": "3", "status": "Pending"},
    {"name": "Neha Sharma", "email": "neha@example.com", "phone": "8888888888", "documents": "4", "status": "Pending"},
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KYC Approvals')),
      body: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Partner Name')),
            DataColumn(label: Text('Email')),
            DataColumn(label: Text('Phone')),
            DataColumn(label: Text('Documents')),
            DataColumn(label: Text('Status')),
            DataColumn(label: Text('Action')),
          ],
          rows: _items.map((it) {
            return DataRow(cells: [
              DataCell(Text(it['name']!)),
              DataCell(Text(it['email']!)),
              DataCell(Text(it['phone']!)),
              DataCell(Text(it['documents']!)),
              DataCell(Text(it['status']!)),
              DataCell(Row(children: [
                IconButton(icon: const Icon(Icons.check_circle, color: Colors.green), onPressed: () {}),
                IconButton(icon: const Icon(Icons.cancel, color: Colors.red), onPressed: () {}),
              ])),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}
