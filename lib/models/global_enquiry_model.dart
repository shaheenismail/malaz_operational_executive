import 'package:property_operation_executive_app/screens/global_utils.dart';
import 'global_listing_model.dart';

class EnquirySummary {
  const EnquirySummary({
    this.pending = 0,
    this.open = 0,
    this.closed = 0,
    this.total = 0,
    this.unread = 0,
  });

  factory EnquirySummary.fromJson(Map<String, dynamic> j) => EnquirySummary(
        pending: parseInt(j['pending']) ?? 0,
        open: parseInt(j['open']) ?? 0,
        closed: parseInt(j['closed']) ?? 0,
        total: parseInt(j['total']) ?? 0,
        unread: parseInt(j['unread_notifications']) ?? 0,
      );

  final int pending, open, closed, total, unread;

  int count(String status) => switch (status) {
        'pending' => pending,
        'open' => open,
        'closed' => closed,
        _ => total,
      };
}

class EnquiryNote {
  EnquiryNote.fromJson(Map<String, dynamic> j)
      : id = parseInt(j['untera_enquiry_note_id']) ?? 0,
        visibility = parseStr(j['visibility']) ?? 'public',
        text = parseStr(j['note_text']) ?? '',
        author = parseStr(j['created_by_name']),
        createdAt = parseStr(j['created_at']);

  final int id;
  final String visibility, text;
  final String? author, createdAt;
}

class EnquiryContact {
  EnquiryContact.fromJson(Map<String, dynamic> j)
      : id = parseInt(j['untera_enquiry_contact_id']) ?? 0,
        name = parseStr(j['contact_person_name']),
        date = parseStr(j['contacted_date']),
        phone = parseStr(j['contacted_phone']),
        notes = parseStr(j['special_notes']),
        author = parseStr(j['created_by_name']),
        createdAt = parseStr(j['created_at']);

  final int id;
  final String? name, date, phone, notes, author, createdAt;
}

class EnquiryChatMessage {
  EnquiryChatMessage.fromJson(Map<String, dynamic> j)
      : id = parseInt(j['untera_enquiry_chat_message_id']) ?? 0,
        senderType = parseStr(j['sender_type']) ?? '',
        senderName = parseStr(j['sender_name']),
        message = parseStr(j['message']) ?? '',
        createdAt = parseStr(j['created_at']);

  final int id;
  final String senderType, message;
  final String? senderName, createdAt;
}

/// One enquiry in the list.
class EnquiryRow {
  EnquiryRow.fromJson(Map<String, dynamic> j)
      : id = parseInt(j['untera_enquiry_id']) ?? 0,
        status = parseStr(j['status']) ?? 'pending',
        enquirerType = parseStr(j['enquirer_type']),
        name = parseStr(j['enquirer_name']),
        email = parseStr(j['enquirer_email']),
        phone = parseStr(j['enquirer_phone']),
        company = parseStr(j['enquirer_company_name']),
        message = parseStr(j['enquirer_message']),
        createdAt = parseStr(j['created_at']),
        listing = j['listing'] is Map
            ? GlobalListing.fromJson(Map<String, dynamic>.from(j['listing']))
            : null;

  final int id;
  final String status;
  final String? enquirerType, name, email, phone, company, message, createdAt;
  final GlobalListing? listing;

  String get enquirerLabel => humanize(enquirerType);
}

class EnquiryDetail extends EnquiryRow {
  EnquiryDetail.fromJson(Map<String, dynamic> j)
      : listingSavedAt = parseStr(j['listing_saved_at']),
        notes = _list(j['notes'], EnquiryNote.fromJson),
        contacts = _list(j['contacts'], EnquiryContact.fromJson),
        chat = _list(j['chat'], EnquiryChatMessage.fromJson),
        super.fromJson(j);

  static List<T> _list<T>(dynamic v, T Function(Map<String, dynamic>) parse) =>
      v is List
          ? [
              for (final e in v.whereType<Map>())
                parse(Map<String, dynamic>.from(e)),
            ]
          : <T>[];

  final String? listingSavedAt;
  final List<EnquiryNote> notes;
  final List<EnquiryContact> contacts;
  final List<EnquiryChatMessage> chat;
}

class EnquiryPage {
  const EnquiryPage(this.items, this.hasMore);
  final List<EnquiryRow> items;
  final bool hasMore;
}