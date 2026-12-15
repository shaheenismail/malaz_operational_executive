import '../core/api_constants.dart';
import '../core/dio_client.dart';
import '../models/notification_model.dart';

/// All /notifications/* calls. Every endpoint is a POST.
class BrokerNotificationService {
  BrokerNotificationService(this._client);
  final DioClient _client;

  static const Map<String, dynamic> _historyBody = {
    'Filter': {'row_start': 0, 'no_of_result': 20},
  };

  List<Map<String, dynamic>> _rows(dynamic v) => v is List
      ? [
          for (final e in v)
            if (e is Map) Map<String, dynamic>.from(e),
        ]
      : <Map<String, dynamic>>[];

  SendTicket _ticket(Map<String, dynamic> json, String idKey) {
    final id = int.tryParse('${json[idKey]}') ?? 0;
    if (id == 0) {
      throw ApiException('${json['message'] ?? 'Send failed.'}');
    }
    return SendTicket(
      id: id,
      message: '${json['message'] ?? ''}',
      recipientCount: int.tryParse('${json['recipient_count']}') ?? 0,
    );
  }

  // Recipient pickers ------------------------------------------------------

  Future<NotificationMeta> meta() async {
    final json = await _client.post(ApiConstants.notifMeta, {});
    final data = json['data'];
    return NotificationMeta.fromJson(
      data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{},
    );
  }

  // Unit changes -----------------------------------------------------------

  Future<List<PendingChange>> pending() async {
    final json = await _client.post(ApiConstants.notifAvailPending, {});
    return [for (final e in _rows(json['data'])) PendingChange.fromJson(e)];
  }

  Future<AvailabilityPreview> availabilityPreview(int propertyCompanyId) async {
    final json = await _client.post(ApiConstants.notifAvailPreview, {
      'property_company_id': propertyCompanyId,
      'pcl_ids': <int>[],
    });
    return AvailabilityPreview.fromJson(json);
  }

  Future<SendTicket> availabilitySend(AvailabilitySendRequest request) async =>
      _ticket(
        await _client.post(ApiConstants.notifAvailSend, request.toJson()),
        'broadcast_id',
      );

  Future<ProcessProgress> availabilityProcess(int broadcastId) async =>
      ProcessProgress.fromJson(
        await _client.post(ApiConstants.notifAvailProcess, {
          'broadcast_id': broadcastId,
        }),
      );

  Future<List<Broadcast>> broadcasts() async {
    final json = await _client.post(
      ApiConstants.notifAvailHistory,
      _historyBody,
    );
    return [for (final e in _rows(json['data'])) Broadcast.fromJson(e)];
  }

  // Custom notifications ---------------------------------------------------

  Future<CustomPreview> customPreview(CustomNotificationRequest request) async {
    final json = await _client.post(
      ApiConstants.notifCustomPreview,
      request.toJson(),
    );
    return CustomPreview.fromJson(
      json,
      manualFallback: manualPayload(request.manualRecipients).length,
    );
  }

  Future<SendTicket> customSend(CustomNotificationRequest request) async =>
      _ticket(
        await _client.post(ApiConstants.notifCustomSend, request.toJson()),
        'campaign_id',
      );

  Future<ProcessProgress> customProcess(int campaignId) async =>
      ProcessProgress.fromJson(
        await _client.post(ApiConstants.notifCustomProcess, {
          'campaign_id': campaignId,
        }),
      );

  Future<List<Campaign>> campaigns() async {
    final json = await _client.post(
      ApiConstants.notifCustomCampaigns,
      _historyBody,
    );
    return [for (final e in _rows(json['data'])) Campaign.fromJson(e)];
  }
}