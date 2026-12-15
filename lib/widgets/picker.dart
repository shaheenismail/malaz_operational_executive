import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/material.dart';
import '../models/building_model.dart';

/// Searchable bottom sheet, used for every dropdown.
Future<Option?> showPicker(
    BuildContext context, String title, List<Option> options) {
  var query = '';
  return showModalBottomSheet<Option>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheet) => StatefulBuilder(builder: (sheet, setState) {
      final list = options
          .where((o) => o.label.toLowerCase().contains(query.toLowerCase()))
          .toList();
      return Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheet).bottom),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                  hintText: 'Search $title',
                  prefixIcon:
                      const Icon(EneftyIcons.search_normal_outline)),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(list[i].label),
                onTap: () => Navigator.pop(sheet, list[i]),
              ),
            ),
          ),
        ]),
      );
    }),
  );
}