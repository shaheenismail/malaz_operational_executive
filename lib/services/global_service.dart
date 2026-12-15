import 'package:property_operation_executive_app/screens/global_utils.dart';

import '../core/api_constants.dart';
import '../core/dio_client.dart';
import '../models/global_enquiry_model.dart';
import '../models/global_listing_model.dart';

/// Global listings (Untera) and Global enquiries API.
class GlobalService {
  GlobalService(this._client);
  final DioClient _client;

  Map<String, dynamic> _map(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

  List<Map<String, dynamic>> _maps(dynamic v) => v is List
      ? v.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : [];

  // ---------------------------------------------------------------- listings

  Future<GlobalLookups> listingFilters() async {
    final json = await _client.post(ApiConstants.globalListingFilters, {});
    return GlobalLookups.fromJson(_map(json['data']));
  }

  Future<GlobalListingPage> searchListings(Map<String, dynamic> body) async {
    final json = await _client.post(ApiConstants.globalListingSearch, body);
    final data = _map(json['data']);
    final items = _maps(data['results']).map(GlobalListing.fromJson).toList();
    return GlobalListingPage(
      items,
      parseInt(data['count']) ?? items.length,
      data['has_more'] == true || '${data['has_more']}' == '1',
    );
  }

  Future<GlobalListing> listingDetails(String id) async {
    final json = await _client.post(ApiConstants.globalListingDetails, {'id': id});
    final data = _map(json['data']);
    if (data.isEmpty) throw ApiException('Listing not found');
    return GlobalListing.fromJson(data);
  }

  // --------------------------------------------------------------- enquiries

  Future<EnquirySummary> enquirySummary() async {
    final json = await _client.post(ApiConstants.globalEnquirySummary, {});
    return EnquirySummary.fromJson(_map(json['data']));
  }

  Future<EnquiryPage> enquiryList({
    required String status,
    required String enquirerType,
    required String search,
    required int page,
    required int pageSize,
  }) async {
    final json = await _client.post(ApiConstants.globalEnquiryList, {
      'status': status,
      'enquirer_type': enquirerType,
      'search': search,
      'page': page,
      'page_size': pageSize,
    });
    final data = _map(json['data']);
    final items = _maps(data['results']).map(EnquiryRow.fromJson).toList();
    final more = data['has_more'];
    return EnquiryPage(
        items, more == null ? items.length >= pageSize : (more == true || '$more' == '1'));
  }

  Future<EnquiryDetail> enquiryDetail(int id) async {
    final json = await _client
        .post(ApiConstants.globalEnquiryDetail, {'untera_enquiry_id': id});
    final data = _map(json['data']);
    if (data.isEmpty) throw ApiException('Enquiry not found');
    return EnquiryDetail.fromJson(data);
  }

  Future<void> setEnquiryStatus(int id, String status) => _client.post(
      ApiConstants.globalEnquiryStatus,
      {'untera_enquiry_id': id, 'status': status});

  Future<void> saveEnquiryListing(int id) => _client
      .post(ApiConstants.globalEnquiryListingSave, {'untera_enquiry_id': id});

  Future<void> saveNote(int id, String visibility, String text) =>
      _client.post(ApiConstants.globalEnquiryNoteSave, {
        'untera_enquiry_id': id,
        'visibility': visibility,
        'note_text': text.trim(),
      });

  Future<void> deleteNote(int id, int noteId) =>
      _client.post(ApiConstants.globalEnquiryNoteDelete,
          {'untera_enquiry_id': id, 'untera_enquiry_note_id': noteId});

  Future<void> saveContact(
    int id, {
    required String name,
    required String date,
    required String phone,
    required String notes,
  }) =>
      _client.post(ApiConstants.globalEnquiryContactSave, {
        'untera_enquiry_id': id,
        'contact_person_name': name.trim(),
        'contacted_date': date.trim(),
        'contacted_phone': phone.trim(),
        'special_notes': notes.trim(),
      });

  Future<void> deleteContact(int id, int contactId) =>
      _client.post(ApiConstants.globalEnquiryContactDelete,
          {'untera_enquiry_id': id, 'untera_enquiry_contact_id': contactId});

  Future<void> sendChat(int id, String message) => _client.post(
      ApiConstants.globalEnquiryChatSend,
      {'untera_enquiry_id': id, 'message': message.trim()});
}