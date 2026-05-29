import 'package:flutter/material.dart';
import '../../core/constants/app_sizes.dart';
import '../../core/constants/app_colors.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> with TickerProviderStateMixin {
  late PageController _controller;
  final List<String> _imgs = const [
    'assets/onboarding/img1.png',
    'assets/onboarding/img2.png',
    'assets/onboarding/img3.png',
    'assets/onboarding/img4.png',
    'assets/onboarding/img5.png',
    'assets/onboarding/img6.png',
  ];
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: 0.88);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Deprecated single-card builder; replaced by _positionedCard

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p12),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: _index == 0 ? 1 : 0,
                child: _index == 0
                    ? const Align(
                        alignment: Alignment.centerLeft,
                        child: Text('GEP Onboarding', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 52),
                  Container(
                    height: 52,
                    width: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7B4DFF), Color(0xFFB84DFF)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.purple.withValues(alpha: 0.4),
                          blurRadius: 14,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: GestureDetector(
                      onTap: () => Navigator.of(context).pushReplacementNamed('/login'),
                      child: const Center(
                        child: Icon(
                          Icons.skip_next_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _imgs.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final isActive = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    margin: EdgeInsets.symmetric(horizontal: 8, vertical: isActive ? 10 : 25),
                    child: Transform.scale(
                      scale: isActive ? 1.0 : 0.93,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 25,
                              offset: const Offset(0, 15),
                            ),
                          ],
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF0B1220),
                              Color(0xFF000000),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(28),
                          child: Image.asset(
                            _imgs[i],
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_imgs.length, (i) {
                  final selected = i == _index;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: selected ? 10 : 8,
                    height: selected ? 10 : 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.info : AppColors.textSecondary.withAlpha(80),
                      shape: BoxShape.circle,
                    ),
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.p16, vertical: AppSizes.p16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildIconButton(
                    icon: Icons.arrow_back,
                    onPressed: _index > 0
                        ? () => _controller.previousPage(
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOut,
                            )
                        : null,
                  ),
                  const Spacer(),
                  _buildIconButton(
                    icon: _index >= _imgs.length - 1 ? Icons.check_rounded : Icons.arrow_forward,
                    onPressed: () {
                      if (_index >= _imgs.length - 1) {
                        Navigator.of(context).pushReplacementNamed('/login');
                      } else {
                        _controller.nextPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback? onPressed,
  }) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: onPressed != null
              ? const LinearGradient(
                  colors: [Color(0xFF7C4DFF), Color(0xFFB39DDB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: onPressed == null ? Colors.grey.shade300 : null,
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                    color: const Color(0xFF7C4DFF).withValues(alpha: 0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Container(
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
          ),
          child: Icon(
            icon,
            color: onPressed != null ? AppColors.purple : Colors.grey.shade500,
            size: 24,
          ),
        ),
      ),
    );
  }
}
