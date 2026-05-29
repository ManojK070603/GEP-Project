import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_colors.dart';
import '../../services/content_service.dart';

class CreativesScreen extends StatefulWidget {
  const CreativesScreen({super.key});

  @override
  State<CreativesScreen> createState() => _CreativesScreenState();
}

class _CreativesScreenState extends State<CreativesScreen> {
  List<Map<String, String>> _creatives = [];
  bool _isLoading = true;

  final List<String> _filters = ['Germany', 'IELTS', 'Webinar', 'Offer Letter', 'video', 'pdf', 'image'];
  String? _selectedFilter;
  bool _autoBranding = true;
  final String _partnerName = 'Partner: GEP Delhi';

  @override
  void initState() {
    super.initState();
    _loadContent();
  }

  Future<void> _loadContent() async {
    try {
      final data = await ContentService().getContent();
      setState(() {
        _creatives = data.map<Map<String, String>>((item) {
          return {
            'title': item['title']?.toString() ?? 'No Title',
            'category': item['type']?.toString() ?? 'General',
          };
        }).toList();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _creatives = [
          {'title': 'Germany Intake Deadlines', 'category': 'Germany'},
          {'title': 'APS Checklist', 'category': 'Germany'},
          {'title': 'IELTS Tips Poster', 'category': 'IELTS'},
          {'title': 'Webinar Invite: Study in Germany', 'category': 'Webinar'},
          {'title': 'WhatsApp Banner: Partner Offer', 'category': 'Offer Letter'},
        ];
        _isLoading = false;
      });
    }
  }

  List<Map<String, String>> get _filtered {
    if (_selectedFilter == null) return _creatives;
    return _creatives.where((c) => c['category'] == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Image.asset('assets/images/GEP.jpg', height: 36, fit: BoxFit.contain, errorBuilder: (c, e, s) => const SizedBox(height: 36)),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSizes.p16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Filters',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: AppSizes.p8),
                Wrap(
                  spacing: AppSizes.p8,
                  children: _filters.map((f) {
                    final selected = _selectedFilter == f;
                    return FilterChip(
                      label: Text(f),
                      selected: selected,
                      onSelected: (val) => setState(() {
                        _selectedFilter = val ? f : null;
                      }),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSizes.p12),
                Row(
                  children: [
                    const Text('Auto-branding preview'),
                    const SizedBox(width: AppSizes.p8),
                    Switch(
                      value: _autoBranding,
                      onChanged: (v) => setState(() => _autoBranding = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    padding: const EdgeInsets.all(AppSizes.p16),
                    itemCount: _filtered.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSizes.p16,
                      crossAxisSpacing: AppSizes.p16,
                      childAspectRatio: 0.82,
                    ),
                    itemBuilder: (_, i) {
                      final c = _filtered[i];
                      return _creativeCard(c['title']!, c['category']!);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _creativeCard(String title, String category) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSizes.p12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppSizes.r12),
                      color: Colors.grey.shade200,
                    ),
                    child: const Center(
                      child: Icon(Icons.image, size: 48),
                    ),
                  ),
                  if (_autoBranding) ...[
                    Positioned(
                      left: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSizes.p8,
                          vertical: AppSizes.p4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(153),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _partnerName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: Colors.black12),
                        ),
                        child: const Icon(Icons.qr_code, size: 24),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppSizes.p8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSizes.p8),
                Chip(
                  label: Text(
                    category,
                    style: const TextStyle(fontSize: 11),
                  ),
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: Colors.black12),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
            const SizedBox(height: AppSizes.p8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Downloading "$title" (mock)')),
                      );
                    },
                    icon: const Icon(Icons.download),
                    label: const Text('Download'),
                  ),
                ),
                const SizedBox(width: AppSizes.p8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _shareCreative(title),
                    icon: const Icon(Icons.share),
                    label: const Text('Share'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _shareCreative(String title) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(AppSizes.p16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Share "$title" via', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: AppSizes.p12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Share to WhatsApp (mock)')),
                        );
                      },
                      icon: const Icon(Icons.chat_outlined),
                      label: const Text('WhatsApp'),
                    ),
                  ),
                  const SizedBox(width: AppSizes.p8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Share to Instagram (mock)')),
                        );
                      },
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Instagram'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.p8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Share via Email (mock)')),
                        );
                      },
                      icon: const Icon(Icons.email_outlined),
                      label: const Text('Email'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
