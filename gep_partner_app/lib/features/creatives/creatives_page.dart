import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';

class CreativesPage extends StatelessWidget {
  const CreativesPage({super.key});

  @override
  Widget build(BuildContext context) {
    final creatives = List.generate(
      6,
      (i) => {
        'title': 'Creative ${i + 1}',
        'desc': 'Promotional banner for social sharing',
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Image.asset('assets/images/GEP.jpg', height: 36, fit: BoxFit.contain, errorBuilder: (c, e, s) => const SizedBox(height: 36)),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(AppSizes.p16),
        itemCount: creatives.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppSizes.p16,
          crossAxisSpacing: AppSizes.p16,
          childAspectRatio: 0.9,
        ),
        itemBuilder: (_, i) {
          final c = creatives[i];
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.p12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        color: Colors.grey.shade200,
                      ),
                      child: const Center(child: Icon(Icons.image, size: 48)),
                    ),
                  ),
                  const SizedBox(height: AppSizes.p8),
                  Text(
                    '${c['title']}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSizes.p4),
                  Text(
                    '${c['desc']}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: AppSizes.p8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {},
                          child: const Text('Preview'),
                        ),
                      ),
                      const SizedBox(width: AppSizes.p8),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {},
                          child: const Text('Download'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
