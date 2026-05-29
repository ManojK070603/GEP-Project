import 'package:flutter/material.dart';
import '../features/performance/performance_page.dart';
import '../features/admin/admin_performance_screen.dart';
import '../features/dashboard/dashboard_content_page.dart';
import '../features/leads/add_student_lead_screen.dart';
import '../features/leads/all_leads_page.dart';
import '../features/leads/student_lead_pipeline_screen.dart';
import '../features/leads/all_contacts_screen.dart';
import '../features/leads/gep_lead_details_screen.dart';
import '../features/earnings/payout_page.dart';
import '../features/creatives/creatives_screen.dart';
import '../features/creatives/marketing_page.dart';
import '../features/creatives/daily_status_screen.dart';
import '../features/creatives/updates_offers_screen.dart';
import '../features/creatives/video_content_screen.dart';
import '../features/creatives/campaign_specific_screen.dart';
import '../features/learning/my_learning_page.dart';
import '../features/onboarding/onboarding_page.dart';
import '../features/auth/login_screen.dart';
import '../features/auth/invite_validation_gate.dart';
import '../features/kyc/kyc_page.dart';
import '../features/help/help_support_page.dart';
import '../features/settings/settings_page.dart';
import '../features/messages/messages_page.dart';
import '../features/notifications/notifications_page.dart';
import '../features/reporting/reporting_page.dart';
import '../features/reporting/indoor_activity_report_page.dart';
import '../features/reporting/outdoor_activity_report_page.dart';
import '../features/offers/offers_page.dart';
import '../features/offers/benefits_screen.dart';
import '../screens/admin/gep_lead_list_screen.dart';
import '../screens/admin/gep_partner_pipeline_screen.dart';
import '../screens/admin/gep_onboarding_list.dart';

import '../screens/auth/otp_verification_screen.dart';
import '../screens/onboarding/onboarding_personal.dart';
import '../screens/onboarding/onboarding_docs.dart';
import '../screens/onboarding/onboarding_otp.dart';
import '../screens/onboarding/pending_screen.dart';
import '../screens/onboarding/rejected_screen.dart';

import '../features/admin/kyc_approval_screen.dart';
import '../features/admin/reports_screen.dart';

import '../screens/admin/admin_kyc_list_screen.dart';
import '../screens/onboarding/onboarding_terms.dart';

class AppRoutes {
  static const String home = '/';
  static const String splash = '/';
  static const String main = '/main';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String pending = '/pending';
  static const String onboardingFlow = '/onboarding-flow';
  static const String onboardingPersonal = '/onboarding-personal';
  static const String onboardingDocs = '/onboarding-docs';
  static const String onboardingOtp = '/onboarding-otp';
  static const String rejected = '/rejected';
  static const String addLead = '/add-lead';
  static const String allLeads = '/all-leads';
  static const String gepLeadList = '/gep-lead-list';
  static const String gepPartnerPipeline = '/gep-partner-pipeline';
  static const String gepOnboardingList = '/gep-onboarding-list';
  static const String studentLeadPipeline = '/student-lead-pipeline';
  static const String allContacts = '/all-contacts';
  static const String performance = '/performance';
  static const String adminPerformance = '/admin-performance';
  static const String payout = '/payout';
  static const String training = '/training';
  static const String support = '/support';
  static const String creatives = '/creatives';
  static const String gipApprovals = '/gip-approvals';
  static const String reports = '/reports';
  static const String lms = '/lms';
  static const String marketing = '/marketing';
  static const String dailyStatus = '/daily-status';
  static const String updatesOffers = '/updates-offers';
  static const String videoContent = '/video-content';
  static const String campaignSpecific = '/campaign-specific';
  static const String onboardingProfile = '/onboarding/profile';
  static const String onboardingKYC = '/onboarding/kyc';
  static const String onboardingBank = '/onboarding/bank';
  static const String register = '/register';
  static const String profile = '/profile';
  static const String profilePage = '/profile/page';
  static const String profileSettings = '/profile/settings';
  static const String helpSupport = '/help-support';
  static const String settings = '/settings';
  static const String reporting = '/reporting';
  static const String indoorActivityReport = '/indoor-activity-report';
  static const String outdoorActivityReport = '/outdoor-activity-report';
  static const String offers = '/offers';
  static const String benefits = '/benefits';
  static const String acceptInvite = '/accept-invite';

  static Map<String, WidgetBuilder> routes = {
    '/admin/kyc-list': (_) => const AdminKycListScreen(),
    '/onboarding-terms': (_) => const OnboardingTermsScreen(),
    '/main': (_) => const DashboardContentPage(),
    addLead: (_) => const AddStudentLeadScreen(),
    allLeads: (_) => const AllLeadsPage(),
    gepLeadList: (_) => const GepLeadListScreen(),
    gepPartnerPipeline: (_) => const GepPartnerPipelineScreen(),
    gepOnboardingList: (_) => const GepOnboardingList(),
    studentLeadPipeline: (_) => const StudentLeadPipelineScreen(),
    allContacts: (_) => const AllContactsScreen(),
    payout: (_) => const PayoutPage(),
    support: (_) => const HelpSupportPage(),
    creatives: (_) => const CreativesScreen(),
    gipApprovals: (_) => const KYCApprovalScreen(),
    reports: (_) => const ReportsScreen(),
    lms: (_) => const MyLearningPage(),
    marketing: (_) => const MarketingPage(),
    dailyStatus: (_) => const DailyStatusScreen(),
    updatesOffers: (_) => const UpdatesOffersScreen(),
    videoContent: (_) => const VideoContentScreen(),
    campaignSpecific: (_) => const CampaignSpecificScreen(),
    onboarding: (_) => const OnboardingPage(),
    login: (_) => const LoginScreen(),
    otp: (context) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      return OtpVerificationScreen(email: args?['email'] ?? '');
    },
    pending: (_) => const PendingScreen(),
    onboardingFlow: (_) => const OnboardingPersonalScreen(),
    onboardingPersonal: (_) => const OnboardingPersonalScreen(),
    onboardingDocs: (_) => const OnboardingDocsScreen(),
    onboardingOtp: (_) => const OnboardingOtpScreen(),
    rejected: (_) => const RejectedScreen(),
    profile: (_) => const OnboardingPage(),
    profilePage: (_) => const OnboardingPage(),
    profileSettings: (_) => const OnboardingPage(),
    helpSupport: (_) => const HelpSupportPage(),
    settings: (_) => const SettingsPage(),
    reporting: (_) => const ReportingPage(),
    performance: (_) => const PerformancePage(),
    adminPerformance: (_) => const AdminPerformanceScreen(),
    indoorActivityReport: (_) => const IndoorActivityReportPage(),
    outdoorActivityReport: (_) => const OutdoorActivityReportPage(),
    '/kyc': (_) => const KYCPage(),
    '/messages': (_) => const MessagesPage(),
    '/notifications': (_) => const NotificationsPage(),
    offers: (_) => const OffersPage(),
    benefits: (_) => const BenefitsScreen(),
    acceptInvite: (context) {
      final settings = ModalRoute.of(context)?.settings;
      final uri = Uri.tryParse(settings?.name ?? '');
      final token = uri?.queryParameters['token'] ?? '';
      final email = uri?.queryParameters['email'] ?? '';
      return InviteValidationGate(token: token, email: email);
    },
  };
}
