class ApiConstants {
  ApiConstants._();

  static const baseUrl = 'https://realestate.alallamtech.com/demo/api-poe';
  static const apiKey = 'MALAZ_360_POE';
  static const timeout = Duration(seconds: 30);
  static const countryId = 174; // Qatar

  static const login = '/login';
  static const otpVerify = '/otp-verify';
  static const me = '/me';
  static const filterMeta = '/buildings/filter-meta';
  static const buildings = '/buildings/list';
  static const contactRoles = '/buildings/contact-roles';
  static const incharges = '/buildings/incharges';
  static const inchargeSave = '/buildings/incharges/save';
  static const inchargeDelete = '/buildings/incharges/delete';
  static const companies = '/companies/list';
  static const countries = '/countries/list';

  // Requests
  static const viewFilters = '/view-requests/filters';
  static const viewList = '/view-requests/list';
  static const holdFilters = '/hold-requests/filters';
  static const holdList = '/hold-requests/list';
  static const holdAction = '/hold-requests/action';

  // Contract applications
  static const contractFilters = '/contract-applications/filters';
  static const contractList = '/contract-applications/list';
  static const contractAction = '/contract-applications/action';
  static const contractReset = '/contract-applications/reset';
    // Availability PDF
  static const availabilityMeta = '/availability-pdf/meta';
  static const availabilityOptions = '/availability-pdf/options';
  static const availabilityFilterOptions = '/availability-pdf/filter-options';
  static const availabilityPreview = '/availability-pdf/preview';
  static const availabilityGenerate = '/availability-pdf/generate';
  static const availabilityHistory = '/availability-pdf/history';
  static const availabilityHistoryDetails = '/availability-pdf/history/details';
    // Onboarding
  static const onboarding = '/onboarding';
  static const onboardingList = '/onboarding/list';
  static const onboardingDetail = '/onboarding/detail';
  static const onboardingUpdate = '/onboarding/update';
  static const onboardingStatus = '/onboarding/status';
  static const onboardingSuspend = '/onboarding/suspend';
  static const onboardingSendLink = '/onboarding/send-link';
  static const onboardingUpload = '/onboarding/documents/upload';
  static const onboardingReview = '/onboarding/documents/review';
  static const onboardingFile = '/onboarding/file';
  static const onboardingActivate = '/onboarding/activate';
    // Property Hub agents
  static const hubTenants = '/property-hub/tenants';
  static const hubSummary = '/property-hub/summary';
  static const hubUsers = '/property-hub/users';
  static const hubReview = '/property-hub/users/review';

  // Broker notifications (all POST)
  static const notifMeta = '/notifications/meta';
  static const notifCustomPreview = '/notifications/custom/preview';
  static const notifCustomSend = '/notifications/custom/send';
  static const notifCustomProcess = '/notifications/custom/process';
  static const notifCustomCampaigns = '/notifications/custom/campaigns';
  static const notifAvailPending = '/notifications/availability/pending';
  static const notifAvailPreview = '/notifications/availability/preview';
  static const notifAvailSend = '/notifications/availability/send';
  static const notifAvailProcess = '/notifications/availability/process';
  static const notifAvailHistory = '/notifications/availability/history';

  // Global (Untera) listings
  static const globalListingFilters = '/untera/listings/filters';
  static const globalListingSearch = '/untera/listings/search';
  static const globalListingDetails = '/untera/listings/details';

  // Global enquiries
  static const globalEnquirySummary = '/untera/enquiries/summary';
  static const globalEnquiryList = '/untera/enquiries/list';
  static const globalEnquiryDetail = '/untera/enquiries/detail';
  static const globalEnquiryStatus = '/untera/enquiries/status';
  static const globalEnquiryListingSave = '/untera/enquiries/listing/save';
  static const globalEnquiryNoteSave = '/untera/enquiries/notes/save';
  static const globalEnquiryNoteDelete = '/untera/enquiries/notes/delete';
  static const globalEnquiryContactSave = '/untera/enquiries/contacts/save';
  static const globalEnquiryContactDelete = '/untera/enquiries/contacts/delete';
  static const globalEnquiryChatSend = '/untera/enquiries/chat/send';
    // Building review and tickets
  static const buildingReview = '/buildings/review';
  static const unitVerify = '/buildings/units/verify';
  static const ticketList = '/buildings/tickets/list';
  static const ticketThread = '/buildings/tickets/thread';
  static const ticketOpen = '/buildings/tickets/open';
  static const ticketReply = '/buildings/tickets/reply';
  static const ticketStatus = '/buildings/tickets/status';
  static const ticketClose = '/buildings/tickets/close';
    // Finance
  static const financeCompanies = '/finance/companies';
  static const financeDashboard = '/finance/dashboard';
  static const financePending = '/finance/pending';
  static const financePublished = '/finance/published';
  static const financeDetails = '/finance/details';
  static const financeApprove = '/finance/approve';
  static const financeReject = '/finance/reject';
  static const financeUnpublish = '/finance/unpublish';
  static const financeViewList = '/finance/view/list';
  static const financeHoldList = '/finance/hold/list';
  static const financeViewBook = '/finance/view/book';
  static const financeHoldBook = '/finance/hold/book';
  static const viewAction = '/view-requests/action';
  static const contractDetails = '/contract-applications/details';
}