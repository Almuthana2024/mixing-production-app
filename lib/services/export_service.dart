import '../core/utils.dart';
import '../data/app_store.dart';
import '../data/model/mixing.dart';

/// تصدير جداول إلى ملف CSV متوافق مع Excel (UTF-8 BOM للعربية).
class ExportService {
  ExportService(this.store);
  final AppStore store;

  Future<String> exportMixingLog(List<MixingRecord> records, String name) async {
    final rows = <List<Object?>>[
      [store.factoryName],
      ['سجل الخلط'],
      ['تاريخ التصدير', toDateKey(DateTime.now())],
      ['عدد العمليات', records.length],
      <Object?>[],
      [...MixingRecord.columnLabels, 'الحالة', 'المستودع'],
      ...records.map((m) => [
            ...m.toRow(),
            m.status,
            store.refName(m.warehouseId),
          ]),
    ];
    final fileName = 'mixing_log_${toDateKey(DateTime.now())}.csv';
    return store.storage.exportToDownloads(toCsv(rows), name.isEmpty ? fileName : name);
  }

  Future<String> exportTable(
    String title,
    List<String> headers,
    List<List<Object?>> dataRows,
  ) async {
    final rows = <List<Object?>>[
      [store.factoryName],
      [title],
      ['تاريخ التصدير', toDateKey(DateTime.now())],
      <Object?>[],
      headers,
      ...dataRows,
    ];
    final fileName = 'report_${newId().substring(0, 8)}.csv';
    return store.storage.exportToDownloads(toCsv(rows), fileName);
  }

  Future<String> exportSingleMixing(MixingRecord m) async {
    final rows = <List<Object?>>[
      [store.factoryName],
      ['تفاصيل عملية خلط'],
      ['الحالة', m.status],
      <Object?>[],
      ['الحقل', 'القيمة'],
      ...m.toFieldMap().entries.map((e) => [e.key, e.value]),
      <Object?>[],
      ['كميات الصرف المعتمدة'],
      ['الزيت', fmtNum(m.issuedOilQuantity)],
      ['الكحول', fmtNum(m.issuedAlcoholQuantity)],
      ['الماء', fmtNum(m.issuedWaterQuantity)],
      ['اللون', fmtNum(m.issuedColorQuantity)],
    ];
    final fileName = 'mixing_${m.rnf.isEmpty ? m.patchNumber : m.rnf}.csv';
    return store.storage.exportToDownloads(toCsv(rows), fileName);
  }
}
