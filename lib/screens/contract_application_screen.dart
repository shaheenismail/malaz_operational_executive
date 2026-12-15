import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/request_model.dart';
import '../providers/request_provider.dart';
import '../services/request_service.dart';
import '../widgets/request_widget.dart';
import 'request_forms.dart';

class ContractApplicationsScreen extends StatelessWidget {
  const ContractApplicationsScreen({super.key});

  Widget _card(BuildContext context, ContractApplicationProvider data, ContractApplication a) {
    final missing = a.documents.where((d) => !d.uploaded).map((d) => d.label).join(', ');
    return RequestCard(
      title: a.brokerCompany,
      subtitle: a.propertyCompany,
      status: a.status,
      statusLabel: a.statusText,
      children: [
        InfoLine(Icons.tag, 'Application ${a.id}${a.applyDate.isEmpty ? '' : ' · ${a.applyDate}'}'),
        InfoLine(Icons.folder_open_outlined,
            'Documents ${a.documentsUploaded}/${a.documentsRequired}'),
        InfoLine(Icons.error_outline, missing.isEmpty ? '' : 'Missing: $missing',
            color: AppColors.goldDark),
      ],
      more: [
        InfoLine(Icons.mail_outline, a.brokerEmail),
        InfoLine(Icons.phone_outlined, a.brokerPhone),
        InfoLine(Icons.place_outlined, a.brokerLocation),
        InfoLine(
            Icons.event_note_outlined,
            a.liveContract.isEmpty
                ? ''
                : 'Live contract: ${a.liveContract} · ${a.contractActive ? 'Active' : 'Inactive'}'),
        InfoLine(Icons.chat_bubble_outline, a.remarks),
      ],
      footer: FilledButton.tonal(
        onPressed: data.acting
            ? null
            : () => Navigator.push(context,
                CupertinoPageRoute(builder: (_) => ContractReviewScreen(data, a.id))),
        child: Text(a.isPending ? 'Review and decide' : 'View details'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => ContractApplicationProvider(c.read<RequestService>())..init(),
        child: Consumer<ContractApplicationProvider>(
          builder: (context, data, _) => Scaffold(
            appBar: AppBar(title: const Text('Contract applications')),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: RequestListView<ContractApplication>(
                  data: data,
                  searchHint: 'Broker, email, phone, application ID',
                  filterLabels: const {
                    'property_company_id': 'Property company',
                    'broker_company_id': 'Broker company',
                  },
                  itemBuilder: (context, a) => _card(context, data, a),
                ),
              ),
            ),
          ),
        ),
      );
}