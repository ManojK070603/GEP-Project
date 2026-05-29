import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../widgets/app_drawer.dart';
import '../../app/routes.dart';
import '../profile/profile_page.dart';
import '../meetings/schedule_meeting_page.dart';
import '../leads/student_lead_pipeline_screen.dart';
import '../../screens/onboarding/rejected_documents_screen.dart';
import '../../services/onboarding_service.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/network/api_client.dart';
import '../../services/auth_service.dart';
import '../../services/leads_service.dart';
import '../offers/offers_page.dart';
import '../admin/add_partner_screen.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import 'dart:async';
import 'dart:math';
import 'package:shimmer/shimmer.dart';
import '../../screens/dashboard/admin_dashboard_ui.dart';

/// Dashboard Content Page - full screen Scaffold with Drawer and AppBar
class DashboardContentPage extends StatefulWidget {
  final bool isEmbedded;

  const DashboardContentPage({super.key, this.isEmbedded = false});

  @override
  State<DashboardContentPage> createState() => _DashboardContentPageState();
}

class _DashboardContentPageState extends State<DashboardContentPage> {
  // reserve extra bottom inset so content doesn't hide behind nav
  static const double _navBarHeight = 90.0;
  int _selectedIndex = 0;
  final List<String> _titles = ['Dashboard', 'Messages', 'Offers', 'Profile'];

  void _onTabTap(int idx) => setState(() => _selectedIndex = idx);

  @override
  Widget build(BuildContext context) {
    // pages rendered by the body; Dashboard main needs bottom padding so last item isn't hidden
    final pages = <Widget>[
      DashboardMain(bottomInset: _navBarHeight),
      const _SimplePage('Messages'),
      const OffersPage(),
      const ProfilePage(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      drawer: const AppDrawer(),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Color(0xFF7B1FA2)),
        title: Text(_titles[_selectedIndex], style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              Navigator.pushNamed(context, '/notifications');
            },
          )
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: pages,
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Container(
            height: 65,
            margin: const EdgeInsets.only(bottom: 0),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30), boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.06), blurRadius: 12, offset: const Offset(0, 6))]),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(30),
              child: BottomNavigationBar(
                currentIndex: _selectedIndex,
                onTap: _onTabTap,
                type: BottomNavigationBarType.fixed,
                backgroundColor: Colors.white,
                elevation: 0,
                selectedItemColor: Colors.teal,
                unselectedItemColor: Colors.grey.shade600,
                showUnselectedLabels: true,
                items: const [
                  BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
                  BottomNavigationBarItem(icon: Icon(Icons.message_outlined), label: 'Messages'),
                  BottomNavigationBarItem(icon: Icon(Icons.local_offer_outlined), label: 'Offers'),
                  BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class InteractiveHighlightText extends StatefulWidget {
  final String text;

  const InteractiveHighlightText({super.key, required this.text});

  @override
  State<InteractiveHighlightText> createState() =>
      _InteractiveHighlightTextState();
}

class _InteractiveHighlightTextState
    extends State<InteractiveHighlightText> {

  double scale = 1.0;

  @override
  Widget build(BuildContext context) {

    return GestureDetector(
      onTapDown: (_) {
        setState(() => scale = 0.95);
      },
      onTapUp: (_) {
        setState(() => scale = 1.0);
      },
      onTapCancel: () {
        setState(() => scale = 1.0);
      },

      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 150),

        child: Shimmer.fromColors(
          baseColor: Colors.white,
          highlightColor: Colors.yellowAccent,

          child: Text(
            widget.text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ),
    );
  }
}

// Lightweight page used for non-dashboard tabs
class _SimplePage extends StatelessWidget {
  final String title;
  const _SimplePage(this.title);

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)), const SizedBox(height: 12), Text('Content for $title will appear here.')]),
      );

}

// Main dashboard content extracted as a widget so it can be shown in pages[0]
class DashboardMain extends StatefulWidget {
  final double bottomInset;
  const DashboardMain({super.key, required this.bottomInset});

  @override
  State<DashboardMain> createState() => _DashboardMainState();
}

class PremiumEarningText extends StatefulWidget {
  final String text;

  const PremiumEarningText({super.key, required this.text});

  @override
  State<PremiumEarningText> createState() => _PremiumEarningTextState();
}

class _PremiumEarningTextState extends State<PremiumEarningText>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  double scale = 1.0;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => scale = 0.92),
      onTapUp: (_) {
        setState(() => scale = 1.0);

        /// SHOW PREMIUM POPUP
        showModalBottomSheet(
          context: context,
          backgroundColor: Colors.transparent,
          builder: (_) => _earningPopup(),
        );
      },
      onTapCancel: () => setState(() => scale = 1.0),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 150),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return ShaderMask(
              shaderCallback: (bounds) {
                return LinearGradient(
                  colors: const [
                    Colors.white,
                    Colors.yellow,
                    Colors.greenAccent,
                    Colors.white,
                  ],
                  stops: [
                    (_controller.value - 0.3).clamp(0.0, 1.0),
                    _controller.value,
                    (_controller.value + 0.3).clamp(0.0, 1.0),
                    1.0,
                  ],
                ).createShader(bounds);
              },
              child: Shimmer.fromColors(
                baseColor: Colors.white,
                highlightColor: Colors.white70,
                child: Text(
                  widget.text,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// POPUP UI
  Widget _earningPopup() {
    return Container(
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1FAF7A), Color(0xFF2ECC71)],
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.trending_up, color: Colors.white, size: 40),
          const SizedBox(height: 10),
          const Text(
            "Earning Insight",
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "You can earn ₹3000+ today\nKeep adding leads 🚀",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: Colors.green,
            ),
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text("Got it"),
          ),
        ],
      ),
    );
  }
}

class PremiumGlassCard extends StatefulWidget {
  final Widget child;
  final double borderRadius;
  final List<BoxShadow>? boxShadow;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;

  const PremiumGlassCard({
    super.key,
    required this.child,
    this.borderRadius = 24,
    this.boxShadow,
    this.margin,
    this.onTap,
  });

  @override
  State<PremiumGlassCard> createState() => _PremiumGlassCardState();
}

class _PremiumGlassCardState extends State<PremiumGlassCard> {
  double scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => scale = 0.96),
      onTapUp: (_) {
        setState(() => scale = 1.0);
        if (widget.onTap != null) widget.onTap!();
      },
      onTapCancel: () => setState(() => scale = 1.0),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 120),
        child: Container(
          margin: widget.margin,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            boxShadow: widget.boxShadow,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(widget.borderRadius),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                ),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TypewriterText extends StatefulWidget {
  final String text;

  const TypewriterText({super.key, required this.text});

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> {
  String displayedText = "";
  int index = 0;

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  void _startTyping() async {
    while (index < widget.text.length) {
      await Future.delayed(const Duration(milliseconds: 40));
      if (mounted) {
        setState(() {
          displayedText += widget.text[index];
          index++;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      displayedText,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: Colors.white,
      ),
    );
  }
}

class _DashboardMainState extends State<DashboardMain>
    with TickerProviderStateMixin {
  late PageController _pageController;
  int _currentPage = 0;
  Map<String, dynamic>? _user;
  List<Map<String, dynamic>> _recentLeads = [];
  bool _isLoading = true;
  String? _error;
  bool _isAdmin = false;
  String _kycStatus = 'NOT_SUBMITTED';
  bool _hasRejectedDocs = false;
  List<dynamic> _rejectedDocs = [];
  Map<String, dynamic> _dashboardData = {};
  bool isWelcomeExpanded = false;
  PageController highlightController = PageController(viewportFraction: 0.85);
  double pageOffset = 0;
  Timer? autoScrollTimer;
  late AnimationController _controller;
  late Animation<double> _animation;
  late AnimationController bgController;
  late AnimationController greetingController;
  late Animation<double> slideAnim;
  late Animation<double> fadeAnim;

  int totalLeads = 0;
  int totalMeetings = 0;
  int conversions = 0;

  void _showKycReviewPopup() {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.info_outline, color: Colors.orange),
            SizedBox(width: 10),
            Text('KYC Under Review'),
          ],
        ),
        content: const Text('Your documents are being reviewed by our team. Some features may be restricted until approval.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _performRestrictedAction(VoidCallback action) {
    if (_isAdmin || _kycStatus == 'APPROVED') {
      action();
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Action Restricted'),
          content: Text(_hasRejectedDocs 
            ? 'Your KYC was rejected. Please re-upload documents.' 
            : 'KYC approval pending from admin. Student submissions are restricted until approval.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    HapticFeedback.lightImpact();
    _pageController = PageController(viewportFraction: 0.85);
    _loadData();

    highlightController.addListener(() {
      setState(() {
        pageOffset = highlightController.page ?? 0;
      });
    });

    autoScrollTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (highlightController.hasClients) {
        int nextPage = highlightController.page!.round() + 1;
        if (nextPage == 5) nextPage = 0;
        highlightController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0, end: 1).animate(_controller);

    bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();

    greetingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    slideAnim = Tween<double>(begin: -20, end: 0).animate(
      CurvedAnimation(parent: greetingController, curve: Curves.easeOut),
    );

    fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: greetingController, curve: Curves.easeIn),
    );

    greetingController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    highlightController.dispose();
    autoScrollTimer?.cancel();
    _controller.dispose();
    bgController.dispose();
    greetingController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final u = await AuthService.currentUser();
      
      // Use JWT-based admin detection
      final isAdmin = await AuthService.isAdmin();
      
      // Fetch onboarding/kyc status
      final statusResponse = await OnboardingService.getOnboardingStatus();
      final kycStatus = statusResponse['kyc_status'] ?? 'NOT_SUBMITTED';
      final hasRejected = statusResponse['has_rejected_documents'] == true;
      final rejectedDocs = statusResponse['rejected_documents'] as List<dynamic>? ?? [];
      final hasEnteredDashboard = statusResponse['has_entered_dashboard'] == true;

      if (!isAdmin && !hasEnteredDashboard) {
        // Mark as entered
        await ApiClient.instance.post('partner/dashboard-entered');
        
        // Show first-time entry success popup if approved, or review popup if under review
        if (mounted) {
          if (kycStatus == 'UNDER_REVIEW') {
            _showKycReviewPopup();
          }
        }
      } else if (!isAdmin && kycStatus == 'UNDER_REVIEW') {
        // Just show the review popup on subsequent entries if still under review
        // (Maybe only once per session, but for now let's just show it)
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showKycReviewPopup();
        });
      }

      debugPrint("USER DATA: $u");
      debugPrint("IS ADMIN (JWT): $isAdmin");
      debugPrint("KYC STATUS: $kycStatus");
      debugPrint("HAS REJECTED: $hasRejected");
      
      if (isAdmin) {
        // Fetch admin dashboard data
        final adminStats = await ApiClient.instance.get('admin/dashboard');
        if (adminStats['success'] == true) {
          _dashboardData = adminStats['data'] ?? {};
        }
      }
      
      final leads = await LeadsService.listLeads();
      
      // Also fetch dashboard stats
      final meetingsResponse = await ApiClient.instance.get('leads/mine');
      final List<dynamic> meetings = meetingsResponse['data'] ?? [];

      setState(() {
        _user = u;
        _isAdmin = isAdmin;
        _kycStatus = kycStatus;
        _hasRejectedDocs = hasRejected;
        _rejectedDocs = rejectedDocs;
        _recentLeads = leads.take(3).toList();
        
        totalLeads = leads.length;
        totalMeetings = meetings.length;
        conversions = leads.where((l) {
          final stageData = l['pipeline_stage'] ?? l['stage'];
          String stageName = '';
          if (stageData is Map<String, dynamic>) {
            stageName = (stageData['name'] ?? '').toString();
          } else if (stageData != null) {
            stageName = stageData.toString();
          }
          return stageName.toLowerCase() == 'converted';
        }).length;
        
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Dashboard loading error: $e");
      setState(() {
        _error = 'Failed to load dashboard data';
        _isLoading = false;
      });
    }
  }

  String getGreeting() {
    final hour = DateTime.now().hour;

    if (hour < 12) {
      return "Good Morning";
    } else if (hour < 17) {
      return "Good Afternoon";
    } else {
      return "Good Evening";
    }
  }

  String getGreetingIcon() {
    final hour = DateTime.now().hour;

    if (hour < 12) return "🌞";
    if (hour < 17) return "👋";
    return "🌙";
  }

  String getSmartMessage() {
    // You can later replace with real data
    int leadsToday = 3;

    if (leadsToday < 3) {
      return "Start your day strong 💪";
    } else if (leadsToday < 6) {
      return "You're doing great 🔥";
    } else {
      return "You're on fire today 🚀";
    }
  }

  Widget _glowCircle(double size, Color color) {
    return AnimatedBuilder(
      animation: bgController,
      builder: (_, __) {
        return Transform.translate(
          offset: Offset(
            sin(bgController.value * 2 * pi) * 10,
            cos(bgController.value * 2 * pi) * 10,
          ),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: 0.4),
                  color.withValues(alpha: 0.05),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget welcomeCard(String userName) {
    return PremiumGlassCard(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      borderRadius: 28,
      boxShadow: [
        BoxShadow(
          color: Colors.green.withValues(alpha: 0.4),
          blurRadius: 25,
          spreadRadius: 2,
        ),
      ],
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                colors: [
                  Color.lerp(
                    const Color(0xFF1FAF7A),
                    const Color(0xFF2ECC71),
                    _animation.value,
                  )!,
                  Color.lerp(
                    const Color(0xFF2ECC71),
                    const Color(0xFF1FAF7A),
                    _animation.value,
                  )!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                  color: Colors.white.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                children: [
                  /// LEFT CONTENT
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// Welcome (primary)
                        const TypewriterText(text: "Welcome"),
                        const SizedBox(height: 4),
                        /// Highlight text (your premium text widget)
                        const PremiumEarningText(
                          text: "To another day of earning",
                        ),
                        const SizedBox(height: 12),
                        /// Name
                        Text(
                          userName,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        /// Progress Bar
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Today's Goal ₹3000",
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.white.withValues(alpha: 0.8),
                              ),
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: 0.6, // TODO dynamic from backend
                                minHeight: 6,
                                backgroundColor: Colors.white.withValues(alpha: 0.3),
                                valueColor:
                                    const AlwaysStoppedAnimation(Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  /// FLOATING QR ICON
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 800),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.15),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.white.withValues(alpha: 0.4),
                          blurRadius: 20,
                          spreadRadius: _animation.value * 4,
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(18),
                    child: const Icon(
                      Icons.qr_code_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget highlightCard(String image, int index) {
    double difference = (pageOffset - index);
    double scale = 1 - (difference.abs() * 0.15);

    return Transform.scale(
      scale: scale.clamp(0.85, 1.0),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0.2),
              Colors.white.withValues(alpha: 0.05),
            ],
          ),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.1),
              blurRadius: 20,
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 18,
              offset: const Offset(0, 12),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Image.asset(
            image,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }

  Widget kpiCard(String title, int value, IconData icon) {
    return PremiumGlassCard(
      borderRadius: 20,
      child: TweenAnimationBuilder<int>(
        tween: IntTween(begin: 0, end: value),
        duration: const Duration(seconds: 2),
        builder: (context, value, child) {
          return Container(
            width: 100,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  color: Colors.green,
                  size: 26,
                ),
                const SizedBox(height: 6),
                Text(
                  "$value",
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_isAdmin) {
      final adminName = '${_user?['first_name'] ?? ''}${(_user?['last_name'] ?? '').toString().trim().isEmpty ? '' : ' ${_user?['last_name']}'}'.trim().isEmpty
          ? 'Administrator'
          : '${_user?['first_name'] ?? ''}${(_user?['last_name'] ?? '').toString().trim().isEmpty ? '' : ' ${_user?['last_name']}'}'.trim();
      return AdminDashboardUI(
        adminName: adminName,
        dashboardData: _dashboardData,
      );
    }

    final statCards = [
      PremiumStatCard(
        title: 'Submit Activity',
        value: '',
        subtitle: 'Quick report',
        accent: Colors.teal,
        actionButton: GestureDetector(
          onTap: () => Navigator.pushNamed(context, AppRoutes.reporting),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1FAF7A), Color(0xFF2ECC71)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              "Submit Work",
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
      PremiumStatCard(
        title: 'Total Student Leads',
        value: '245',
        subtitle: 'All leads',
        accent: Colors.green,
        actionButton: GestureDetector(
          onTap: () {
            if (_isAdmin) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AddPartnerScreen(),
                ),
              );
            } else {
              _performRestrictedAction(() {
                Navigator.pushNamed(context, AppRoutes.addLead);
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1FAF7A), Color(0xFF2ECC71)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _isAdmin ? "+ Add GEP Lead" : "+ Add Lead",
              style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
      PremiumStatCard(title: 'Follow Up', value: '32', subtitle: 'Pending', accent: Colors.orange),
      PremiumStatCard(
        title: 'Scheduled Meeting',
        value: '18',
        subtitle: 'Upcoming',
        accent: const Color(0xFF673AB7), // Deep Purple
        actionButton: GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ScheduleMeetingPage()),
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF673AB7), Color(0xFF9575CD)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              "Schedule Meeting",
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
      PremiumStatCard(
        title: 'Total Payout Issued',
        value: '₹85K',
        subtitle: 'Paid out',
        accent: Colors.purple,
        onTap: () => Navigator.pushNamed(context, AppRoutes.payout),
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            Color(0xFFE8F8F5),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        children: [
          /// BACKGROUND GLOW
          Positioned(
            top: -50,
            left: -30,
            child: _glowCircle(150, Colors.greenAccent),
          ),
          Positioned(
            bottom: -60,
            right: -20,
            child: _glowCircle(180, Colors.blueAccent),
          ),

          /// MAIN CONTENT
          NotificationListener<ScrollNotification>(
            onNotification: (scroll) {
              double offset = scroll.metrics.pixels;
              bgController.value = (offset % 1000) / 1000;
              return false;
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(0, 16, 0, 90),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_isAdmin && _kycStatus != 'APPROVED')
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
                      color: _hasRejectedDocs ? Colors.red.shade100 : Colors.orange.shade100,
                      child: Row(
                        children: [
                          Icon(
                            _hasRejectedDocs ? Icons.error_outline : Icons.info_outline,
                            color: _hasRejectedDocs ? Colors.red : Colors.orange.shade800,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _hasRejectedDocs
                                  ? 'Some KYC documents were rejected. Please correct them.'
                                  : 'KYC Under Review. Some features are restricted.',
                              style: TextStyle(
                                color: _hasRejectedDocs ? Colors.red.shade900 : Colors.orange.shade900,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_hasRejectedDocs)
                            TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RejectedDocumentsScreen(
                                      rejectedDocuments: _rejectedDocs,
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Correct Now', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                        ],
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Row(
                      children: [
                        /// Emoji Animation
                        TweenAnimationBuilder(
                          tween: Tween<double>(begin: 0.8, end: 1.2),
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeInOut,
                          builder: (context, value, child) {
                            return Transform.scale(
                              scale: value,
                              child: Text(
                                getGreetingIcon(),
                                style: const TextStyle(fontSize: 20),
                              ),
                            );
                          },
                        ),

                        const SizedBox(width: 8),

                        /// Animated Greeting Text
                        AnimatedBuilder(
                          animation: greetingController,
                          builder: (context, child) {
                            return Opacity(
                              opacity: fadeAnim.value,
                              child: Transform.translate(
                                offset: Offset(0, slideAnim.value),
                                child: Text(
                                  getGreeting(),
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  // Top green welcome header
                  welcomeCard(
                    '${_user?['first_name'] ?? ''}${(_user?['last_name'] ?? '').toString().trim().isEmpty ? '' : ' ${_user?['last_name']}'}'
                        .trim(),
                  ),
                  const SizedBox(height: 10),

                  // Smart Insight Below Card (Step 6)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      color: Colors.green.withValues(alpha: 0.1),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: Colors.green),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            getSmartMessage(),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Highlight Carousel Section
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 20, top: 10),
                        child: Text(
                          "Highlights",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 190,
                        child: PageView(
                          controller: highlightController,
                          children: [
                            highlightCard("assets/offers/offer1.png", 0),
                            highlightCard("assets/offers/offer2.png", 1),
                            highlightCard("assets/offers/offer3.png", 2),
                            highlightCard("assets/offers/offer4.png", 3),
                            highlightCard("assets/offers/offer5.png", 4),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  // Simple dot indicator for promo cards (can be improved with SmoothPageIndicator if added to pubspec)
                  Center(
                    child: SmoothPageIndicator(
                      controller: highlightController,
                      count: 5,
                      effect: const ExpandingDotsEffect(
                        dotHeight: 6,
                        dotWidth: 6,
                        activeDotColor: Colors.green,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Smart Insight Card (Step 4)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1FAF7A), Color(0xFF2ECC71)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF1FAF7A).withValues(alpha: 0.3),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        )
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.lightbulb, color: Colors.white),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "You're close to earning ₹5000 today 🚀",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // KPI Counters
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        kpiCard("Leads", totalLeads, Icons.person),
                        kpiCard("Meetings", totalMeetings, Icons.calendar_today),
                        kpiCard("Conversions", conversions, Icons.emoji_events),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Summary stat cards (Carousel)
                  if (_isLoading) ...[
                    const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
                  ] else if (_error != null) ...[
                    Padding(padding: const EdgeInsets.all(16), child: Text(_error!, style: const TextStyle(color: Colors.red))),
                  ],
                  SizedBox(
                    height: 200,
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: statCards.length,
                      onPageChanged: (idx) => setState(() => _currentPage = idx),
                      itemBuilder: (context, idx) => statCards[idx],
                    ),
                  ),
                  
                  // Animated Dots Indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(statCards.length, (index) {
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 12 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index ? const Color(0xFF673AB7) : Colors.grey.shade300,
                          shape: BoxShape.circle,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 18),

                  // Analytics section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Analytics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(8)), child: Row(children: const [Text('This Month', style: TextStyle(fontWeight: FontWeight.w600)), SizedBox(width: 6), Icon(Icons.keyboard_arrow_down, size: 20)]))]),
                        const SizedBox(height: 12),

                        StudentsBarChartCard(onTap: () => Navigator.pushNamed(context, AppRoutes.indoorActivityReport)),
                        const SizedBox(height: 12),
                        RevenueBarChartCard(onTap: () => Navigator.pushNamed(context, AppRoutes.outdoorActivityReport)),
                        const SizedBox(height: 12),
                        StatisticsDonutCard(onTap: () => Navigator.pushNamed(context, AppRoutes.reporting)),
                        const SizedBox(height: 18),

                        // Bottom list cards
                        _ListCard(
                          title: 'Recent Leads',
                          onTap: () => Navigator.pushNamed(context, AppRoutes.allLeads),
                          viewAllAction: () => Navigator.pushNamed(context, AppRoutes.allLeads),
                          items: _recentLeads.map((l) {
                            final name = (l['name'] ?? '').toString();
                            final initials = name.isNotEmpty ? name.split(' ').map((p) => p.isNotEmpty ? p[0] : '').take(2).join().toUpperCase() : 'NA';
                            final date = (l['created_at'] ?? '').toString();
                            final info = (l['lead_type'] ?? '').toString();
                            final amount = (l['stage_name'] ?? '').toString();
                            return _ListItemData(initials: initials, name: name, date: date, info: info, amount: amount);
                          }).toList(),
                        ),
                        const SizedBox(height: 12),
                        _ListCard(
                          title: 'Follow Up',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const StudentLeadPipelineScreen(initialTab: 'Followup'),
                            ),
                          ),
                          viewAllAction: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const StudentLeadPipelineScreen(initialTab: 'Followup'),
                            ),
                          ),
                          items: const [
                            _ListItemData(initials: 'AK', name: 'Amit Kumar', date: 'Due: Today', info: 'Call required', amount: 'Urgent'),
                            _ListItemData(initials: 'DM', name: 'Deepa Mehta', date: 'Due: Tomorrow', info: 'Document review', amount: 'Pending'),
                            _ListItemData(initials: 'VP', name: 'Vikram Patel', date: 'Due: Feb 23', info: 'Email follow-up', amount: 'Scheduled'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _ListCard(
                          title: 'Scheduled Meeting',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ScheduleMeetingPage(),
                            ),
                          ),
                          viewAllAction: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ScheduleMeetingPage(),
                            ),
                          ),
                          items: const [
                            _ListItemData(initials: 'NK', name: 'Neha Khan', date: 'Feb 23, 2:00 PM', info: 'Video Call', amount: 'Confirmed'),
                            _ListItemData(initials: 'MG', name: 'Mohan Gupta', date: 'Feb 25, 10:30 AM', info: 'In-person', amount: 'Pending'),
                            _ListItemData(initials: 'RC', name: 'Rajesh Chopra', date: 'Feb 27, 3:00 PM', info: 'Phone Call', amount: 'Scheduled'),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Premium stat card
class PremiumStatCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color accent;
  final Widget? actionButton;
  final VoidCallback? onTap;

  const PremiumStatCard({
    super.key, 
    required this.title, 
    required this.value, 
    required this.subtitle, 
    required this.accent, 
    this.actionButton,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return PremiumGlassCard(
      onTap: onTap,
      margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      borderRadius: 24,
      child: Container(
        height: 140, // Fixed height for same size cards
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [accent.withValues(alpha: 0.1), accent.withValues(alpha: 0.05)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2.5), // Premium gradient edge (border thickness)
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(18),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                if (value.isNotEmpty) 
                  Text(
                    value, 
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: accent),
                  ),
                const SizedBox(height: 4),
                Text(
                  subtitle, 
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
                ),
                if (actionButton != null) ...[
                  const SizedBox(height: 12),
                  Center(child: actionButton!),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Bottom list card
class _ListCard extends StatelessWidget {
  final String title;
  final VoidCallback onTap;
  final VoidCallback viewAllAction;
  final List<_ListItemData> items;

  const _ListCard({required this.title, required this.onTap, required this.viewAllAction, required this.items});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Color.fromRGBO(0, 0, 0, 0.04), blurRadius: 8, offset: const Offset(0, 4))]),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), TextButton(onPressed: viewAllAction, child: const Text('View All'))]),
              ),
              const Divider(height: 1),
              for (final it in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
                  child: Row(
                    children: [
                      CircleAvatar(radius: 20, backgroundColor: Colors.green.shade200, child: Text(it.initials, style: const TextStyle(fontWeight: FontWeight.bold))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(it.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                            const SizedBox(height: 4),
                            Text(it.date, style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(it.amount, style: TextStyle(fontWeight: FontWeight.w600, color: it.amount == 'Urgent' ? Colors.red : Colors.green)),
                    ],
                  ),
                )
            ],
          ),
        ),
      ),
    );
  }
}

class _ListItemData {
  final String initials;
  final String name;
  final String date;
  final String info;
  final String amount;

  const _ListItemData({required this.initials, required this.name, required this.date, required this.info, required this.amount});
}

// Simple floating icon widget used in the bottom floating card
// Floating icons removed for minimal dashboard

// ----------------- Stat Card -----------------
// _StatCard removed — not used in minimal layout

// ----------------- Students Bar Chart Card -----------------
class StudentsBarChartCard extends StatelessWidget {
  final VoidCallback onTap;
  const StudentsBarChartCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final List<double> values = [30.0, 60.0, 20.0, 90.0, 70.0, 65.0, 75.0];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: Color.fromRGBO(0,0,0,0.04), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Students', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Row(children: const [Text('This Month'), SizedBox(width: 6), Icon(Icons.keyboard_arrow_down)]),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: 100,
                    gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (double value, meta) {
                        const labels = ['W1', 'W2', 'W3', 'W4', 'W5', 'W6', 'W7'];
                        final idx = value.toInt();
                        if (idx >= 0 && idx < labels.length) return SideTitleWidget(axisSide: meta.axisSide, child: Text(labels[idx], style: const TextStyle(fontSize: 10)));
                        return const SizedBox.shrink();
                      }, reservedSize: 28)),
                    ),
                    barGroups: List.generate(values.length, (i) => BarChartGroupData(x: i, barRods: [BarChartRodData(toY: values[i], width: 18, borderRadius: BorderRadius.circular(6), color: Colors.orange)])),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text('+18.5% from last month', style: TextStyle(color: Colors.green, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------- Revenue Bar Chart Card -----------------
class RevenueBarChartCard extends StatelessWidget {
  final VoidCallback onTap;
  const RevenueBarChartCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final List<double> values = [40.0, 30.0, 45.0, 80.0, 85.0, 90.0, 78.0, 82.0, 84.0, 86.0, 20.0, 88.0];
    final monthLabels = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Color.fromRGBO(0,0,0,0.04), blurRadius: 12, offset: const Offset(0,6))]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Revenue', style: TextStyle(fontSize:16,fontWeight: FontWeight.bold)), Row(children: const [Text('2025'), SizedBox(width:6), Icon(Icons.keyboard_arrow_down)])]),
              const SizedBox(height:8),
              const Text('₹2,45,890', style: TextStyle(fontSize:18,fontWeight: FontWeight.bold)),
              const SizedBox(height:6),
              const Text('+25% increased from last year', style: TextStyle(fontSize:12,color: Colors.green)),
              const SizedBox(height:12),
              SizedBox(
                height: 180,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceBetween,
                    maxY: 100,
                    gridData: FlGridData(show: true, getDrawingHorizontalLine: (v) => FlLine(color: Colors.grey.shade200, strokeWidth: 1)),
                    titlesData: FlTitlesData(bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (double value, meta) {
                      final i = value.toInt();
                      if (i >= 0 && i < monthLabels.length) return SideTitleWidget(axisSide: meta.axisSide, child: Text(monthLabels[i], style: const TextStyle(fontSize:10)));
                      return const SizedBox.shrink();
                    }, reservedSize: 28)), leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false))),
                    barGroups: List.generate(values.length, (i) => BarChartGroupData(x: i, barRods: [
                      BarChartRodData(toY: values[i], color: Colors.teal, width: 10, borderRadius: BorderRadius.circular(6)),
                    ])),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ----------------- Statistics Donut Card -----------------
class StatisticsDonutCard extends StatelessWidget {
  final VoidCallback onTap;
  const StatisticsDonutCard({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sections = [
      PieChartSectionData(value: 32, color: Colors.blue, title: 'Follow Up', radius: 50, titleStyle: const TextStyle(fontSize: 12)),
      PieChartSectionData(value: 18, color: Colors.orange, title: 'Counselling', radius: 50, titleStyle: const TextStyle(fontSize: 12)),
      PieChartSectionData(value: 25, color: Colors.green, title: 'Converted', radius: 50, titleStyle: const TextStyle(fontSize: 12)),
      PieChartSectionData(value: 12, color: Colors.red, title: 'Rejected', radius: 50, titleStyle: const TextStyle(fontSize: 12)),
    ];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: [BoxShadow(color: Color.fromRGBO(0,0,0,0.04), blurRadius: 12, offset: const Offset(0,6))]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Statistics', style: TextStyle(fontSize:16,fontWeight:FontWeight.bold)), Row(children: const [Text('Last 30 Days'), SizedBox(width:6), Icon(Icons.keyboard_arrow_down)])]),
              const SizedBox(height:12),
              SizedBox(height:180, child: PieChart(PieChartData(centerSpaceRadius: 40, sections: sections, sectionsSpace: 4))),
              const SizedBox(height:8),
              Wrap(spacing: 12, runSpacing: 6, children: [
                _legendItem('Follow Up', '32', Colors.blue),
                _legendItem('Counselling', '18', Colors.orange),
                _legendItem('Converted', '25', Colors.green),
                _legendItem('Rejected', '12', Colors.red),
              ])
            ],
          ),
        ),
      ),
    );
  }

  Widget _legendItem(String label, String value, Color color) => Row(mainAxisSize: MainAxisSize.min, children: [Container(width:10,height:10,decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))), const SizedBox(width:6), Text(label), const SizedBox(width:6), Text(value, style: const TextStyle(fontWeight: FontWeight.w600))]);
}

// _ChartCard, _ListCard and _ListItemData removed — keep minimal layout smaller
