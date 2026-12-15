/// Constants for the Global (Untera) listings and Global enquiries modules.
class GlobalConstants {
  GlobalConstants._();

  /// Host for relative Untera image paths.
  static const imageBase = 'https://api.untera.io';

  static const defaultCountry = 'QA';
  static const defaultCountryLabel = 'Qatar';
  static const defaultSort = 'relevance';

  static const listingPageSize = 20;
  static const enquiryPageSize = 30;

  // Fallback lookups, used until (or if) /untera/listings/filters answers.
  static const List<(String, String)> transactions = [
    ('sale', 'Buy'),
    ('rent', 'Rent'),
  ];
  static const List<(String, String)> types = [
    ('', 'All types'),
    ('residential', 'Residential'),
    ('commercial', 'Commercial'),
    ('land', 'Land'),
  ];
  static const List<(String, String)> subtypes = [
    ('', 'Any'),
    ('villa', 'Villa'),
    ('house', 'House'),
    ('apartment', 'Apartment'),
    ('townhouse', 'Townhouse'),
    ('land', 'Land'),
    ('commercial', 'Commercial'),
  ];
  static const List<(String, String)> minBeds = [
    ('', 'Any'),
    ('1', '1+'),
    ('2', '2+'),
    ('3', '3+'),
    ('4', '4+'),
    ('5', '5+'),
  ];
  static const List<(String, String)> minBaths = [
    ('', 'Any'),
    ('1', '1+'),
    ('2', '2+'),
    ('3', '3+'),
  ];
  static const List<(String, String)> sorts = [
    ('relevance', 'Relevance'),
    ('price_asc', 'Price: low to high'),
    ('price_desc', 'Price: high to low'),
    ('newest', 'Newest'),
  ];

  // Enquiries
  static const enquiryStatuses = ['all', 'pending', 'open', 'closed'];
  static const defaultEnquiryStatus = 'pending';

  /// API value -> label. '' means "all enquirer types".
  static const Map<String, String> enquirerTypes = {
    '': 'All',
    'corporate': 'Corporate',
    'broker_agent': 'Broker agent',
    'broker_company': 'Broker company',
  };

  static const notePublic = 'public';
  static const noteCompany = 'company';

  /// `sender_type` of chat messages written by this executive.
  static const chatSelf = 'poe';
}