/// Centralized route path constants for KarierHub.
class AppRoutes {
  const AppRoutes._();

  static const String login = '/login';
  static const String register = '/register';
  static const String registerApplicant = '/register?role=pelamar';
  static const String registerCompany = '/register?role=perusahaan';

  // Applicant (Pelamar) portal routes
  static const String applicantDashboard = '/applicant/dashboard';
  static const String applicantApplications = '/applicant/applications';
  static const String applicantProfile = '/applicant/profile';

  // HRD Tenant portal routes
  static const String hrdDashboard = '/hrd/dashboard';
  static const String hrdApplicants = '/hrd/applicants';
  static const String hrdPending = '/hrd/pending';

  // Super Admin routes
  static const String adminDashboard = '/admin/dashboard';
  static const String adminTenants = '/admin/tenants';
  static const String adminAuditLogs = '/admin/audit-logs';
}
