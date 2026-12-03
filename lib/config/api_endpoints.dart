class ApiEndpoints {
  // Auth
  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String refresh = '/auth/refresh';

  // Dashboard
  static const String dashboardOverview = '/dashboard/overview';
  static const String dashboardSummary = '/dashboard/summary';
  static const String dashboardLeadsBySource = '/dashboard/leads-by-source';
  static const String dashboardFollowUps = '/dashboard/follow-ups';
  static const String dashboardBriefing = '/dashboard/briefing';

  // Leads
  static const String leads = '/leads';
  static String leadDetail(String id) => '/leads/$id';
  static String leadStatus(String id) => '/leads/$id/status';
  static String leadOwner(String id) => '/leads/$id/owner';
  static String leadConvert(String id) => '/leads/$id/convert';
  static String leadActivities(String id) => '/leads/$id/activities';
  static String leadActivityDetail(String id, String activityId) =>
      '/leads/$id/activities/$activityId';
  static String leadTasks(String id) => '/leads/$id/tasks';
  static String leadAttachments(String id) => '/leads/$id/attachments';
  static String leadAttachmentsPresign(String id) =>
      '/leads/$id/attachments/presign';
  static String leadAttachmentDetail(String id, String attId) =>
      '/leads/$id/attachments/$attId';

  // Deals & Pipeline
  static const String deals = '/deals';
  static const String pipeline = '/pipeline';
  static String dealStage(String id) => '/pipeline/deals/$id/stage';

  // Quotations
  static const String quotations = '/quotations';
  static String quotationDetail(String id) => '/quotations/$id';
  static String quotationAttachments(String id) =>
      '/quotations/$id/attachments';
  static String quotationAttachmentsPresign(String id) =>
      '/quotations/$id/attachments/presign';
  static String quotationAttachmentDetail(String id, String attId) =>
      '/quotations/$id/attachments/$attId';
  static String quotationLines(String id) => '/quotations/$id/lines';
  static String quotationLineDetail(String id, String lineId) =>
      '/quotations/$id/lines/$lineId';
  static String quotationSubmitApproval(String id) =>
      '/quotations/$id/submit-approval';
  static String quotationApprove(String id) => '/quotations/$id/approve';
  static String quotationPreviewPdf(String id) => '/quotations/$id/preview-pdf';
  static String quotationSend(String id) => '/quotations/$id/send';
  static String quotationRegenerateAiDraft(String id) =>
      '/quotations/$id/regenerate-ai-draft';

  // Customers
  static const String customers = '/customers';
  static String customerDetail(String id) => '/customers/$id';

  // Tasks
  static const String tasks = '/tasks';
  static String taskDetail(String id) => '/tasks/$id';
  static String taskStatus(String id) => '/tasks/$id/status';

  // Campaigns
  static const String campaigns = '/campaigns';
  static String campaignDetail(String id) => '/campaigns/$id';

  // Products
  static const String products = '/products';
  static const String productImport = '/products/import';
  static const String productBundles = '/product-bundles';

  // Reports
  static const String reportLeadsBySource = '/reports/leads-by-source';
  static const String reportPipelineValue = '/reports/pipeline-value';
  static const String reportConversionRate = '/reports/conversion-rate';
  static const String reportQuotationPerformance =
      '/reports/quotation-performance';

  // Files
  static const String filePresign = '/files/presign';
  static const String fileComplete = '/files/complete';

  // Settings, Branches & Companies
  static const String settings = '/settings';
  static const String branches = '/branches';
  static String branchDetail(String id) => '/branches/$id';
  static const String industries = '/industries';
  static String industryDetail(String id) => '/industries/$id';
  static const String designations = '/designations';
  static const String companies = '/companies';
  static String companyDetail(String id) => '/companies/$id';

  // AI Assistant
  static const String aiRewriteEmail = '/ai/rewrite-email';
}
