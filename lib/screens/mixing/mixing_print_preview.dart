import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../data/model/mixing.dart';
import '../../services/export_service.dart';

/// معاينة طباعة سجل الخلط بنفس أعمدة النموذج الأصلي وترتيبها.
class MixingPrintPreview extends StatelessWidget {
  const MixingPrintPreview({
    super.key,
    required this.store,
    required this.records,
    this.title = 'سجل الخلط',
  });
  final AppStore store;
  final List<MixingRecord> records;
  final String title;

  @override
  Widget build(BuildContext context) {
    final exporter = ExportService(store);
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'تصدير Excel (CSV)',
            onPressed: () async {
              final path = await exporter.exportMixingLog(records, '');
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('تم تصدير الملف: $path')),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(store.factoryName,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(title, style: const TextStyle(fontSize: 16)),
          Text('عدد العمليات المعروضة: ${records.length} — مرّر أفقياً لعرض كل الأعمدة الأصلية'),
          const SizedBox(height: 12),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                ),
                dataRowMaxHeight: 44,
                columns: [
                  ...MixingRecord.columnLabels.map((l) => DataColumn(
                        label: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(l, overflow: TextOverflow.ellipsis),
                        ),
                      )),
                  const DataColumn(label: Text('الحالة')),
                ],
                rows: records
                    .map((m) => DataRow(cells: [
                          ...m.toRow().map((v) => DataCell(
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 140),
                                  child: Text('$v', overflow: TextOverflow.ellipsis),
                                ),
                              )),
                          DataCell(Text(m.status)),
                        ]))
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
