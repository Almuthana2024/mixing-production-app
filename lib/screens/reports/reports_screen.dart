import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../services/export_service.dart';
import '../../widgets/common_widgets.dart';

const _reportTypes = <String>[
  'الإنتاج حسب الفترة (يومي / شهري / سنوي)',
  'الإنتاج حسب العميل',
  'الإنتاج حسب المنتج والصنف',
  'استهلاك الزيوت والعطور (صرف فعلي)',
  'استهلاك الكحول والماء',
  'عمليات الخلط حسب الخزان',
  'نسب وتركيزات المكونات',
  'حركة المخزون',
  'أرصدة المواد',
  'تقرير تفصيلي لدفعة خلط',
];

class _ReportData {
  _ReportData(this.headers, this.rows, {this.note = ''});
  final List<String> headers;
  final List<List<Object?>> rows;
  final String note;
}

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String reportType = _reportTypes[0];
  String granularity = 'شهري';
  String customerId = '';
  String itemId = '';
  String tankId = '';
  String selectedMixingId = '';
  final _from = TextEditingController();
  final _to = TextEditingController();

  AppStore get store => widget.store;

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  List<MixingRecord> get _mixings => store.filterMixings(
        from: parseDate(_from.text),
        to: parseDate(_to.text),
        customer: customerId,
        item: itemId,
        tankId: tankId,
      );

  Map<String, List<MixingRecord>> _group(List<MixingRecord> list, String Function(MixingRecord) keyOf) {
    final map = <String, List<MixingRecord>>{};
    for (final m in list) {
      final k = keyOf(m).trim().isEmpty ? 'غير محدد' : keyOf(m).trim();
      map.putIfAbsent(k, () => []).add(m);
    }
    return map;
  }

  double _sumQty(List<MixingRecord> l) => l.fold(0.0, (s, m) => s + m.mixedQuantity);

  _ReportData _build() {
    final list = _mixings;
    switch (reportType) {
      case 'الإنتاج حسب الفترة (يومي / شهري / سنوي)':
        String keyOf(MixingRecord m) {
          final d = parseDate(m.mixingDate);
          if (d == null) return 'بدون تاريخ';
          if (granularity == 'يومي') return toDateKey(d);
          if (granularity == 'سنوي') return '${d.year}';
          return '${d.year}-${d.month.toString().padLeft(2, '0')}';
        }

        final g = _group(list, keyOf);
        final keys = g.keys.toList()..sort();
        return _ReportData(
          ['الفترة ($granularity)', 'عدد العمليات', 'إجمالي الكمية المخلوطة'],
          keys.map((k) => <Object?>[k, g[k]!.length, fmtNum(_sumQty(g[k]!))]).toList(),
        );
      case 'الإنتاج حسب العميل':
        final g = _group(list, (m) => m.customer);
        return _ReportData(
          ['العميل', 'عدد العمليات', 'الكمية المخلوطة', 'كمية الكحول المستخدمة', 'كمية الماء'],
          g.entries.map((e) => <Object?>[
                e.key,
                e.value.length,
                fmtNum(_sumQty(e.value)),
                fmtNum(e.value.fold(0.0, (s, m) => s + m.usedAlcoholQuantity)),
                fmtNum(e.value.fold(0.0, (s, m) => s + m.usedWaterQuantity)),
              ]).toList(),
        );
      case 'الإنتاج حسب المنتج والصنف':
        final g = _group(list, (m) => m.item);
        return _ReportData(
          ['الصنف / المنتج', 'عدد العمليات', 'الكمية المخلوطة', 'متوسط التركيز'],
          g.entries.map((e) {
            final vals = e.value.where((m) => m.concentration > 0).map((m) => m.concentration).toList();
            final avg = vals.isEmpty ? 0.0 : vals.reduce((a, b) => a + b) / vals.length;
            return <Object?>[e.key, e.value.length, fmtNum(_sumQty(e.value)), fmtNum(avg)];
          }).toList(),
        );
      case 'استهلاك الزيوت والعطور (صرف فعلي)':
        final map = <String, double>{};
        var manual = 0;
        for (final mv in store.movements) {
          if (mv.type == 'صرف' && mv.refKind == 'oil' && _inPeriod(mv.date)) {
            map[mv.refName] = (map[mv.refName] ?? 0) + mv.quantity;
            manual++;
          }
        }
        final usedCounts = <String, int>{};
        for (final m in list) {
          if (m.usedOil.isNotEmpty) usedCounts[m.usedOil] = (usedCounts[m.usedOil] ?? 0) + 1;
        }
        final keys = {...map.keys, ...usedCounts.keys}.toList();
        return _ReportData(
          ['الزيت', 'المصروف فعلياً (معتمد)', 'عدد العمليات التي ذُكر فيها كزيت مستخدم'],
          keys.map((k) => <Object?>[k, fmtNum(map[k] ?? 0), usedCounts[k] ?? 0]).toList(),
          note: 'العمود الثاني من حركات الصرف المعتمدة فقط ($manual حركة)، دون اشتقاق من التركيزات.',
        );
      case 'استهلاك الكحول والماء':
        double sumIssued(String comp, double Function(MixingRecord) f) =>
            list.where((m) => m.stockIssued).fold(0.0, (s, m) => s + f(m));
        final alcMoves = store.movements.where((mv) =>
            mv.type == 'صرف' &&
            _inPeriod(mv.date) &&
            (store.refById(mv.refId)?.type == 'كحول')).toList();
        final watMoves = store.movements.where((mv) =>
            mv.type == 'صرف' &&
            _inPeriod(mv.date) &&
            (store.refById(mv.refId)?.type == 'ماء')).toList();
        return _ReportData(
          ['المكوّن', 'المسجل في عمليات الخلط', 'المصروف فعلياً بحركات مخزون'],
          [
            ['الكحول', fmtNum(list.fold(0.0, (s, m) => s + m.usedAlcoholQuantity)), fmtNum(sumIssued('alcohol', (m) => m.issuedAlcoholQuantity))],
            ['الماء', fmtNum(list.fold(0.0, (s, m) => s + m.usedWaterQuantity)), fmtNum(sumIssued('water', (m) => m.issuedWaterQuantity))],
            ['حركات كحول', alcMoves.length, fmtNum(alcMoves.fold(0.0, (s, mv) => s + mv.quantity))],
            ['حركات ماء', watMoves.length, fmtNum(watMoves.fold(0.0, (s, mv) => s + mv.quantity))],
          ],
        );
      case 'عمليات الخلط حسب الخزان':
        final g = _group(list, (m) => m.tankNumber);
        return _ReportData(
          ['الخزان', 'عدد العمليات', 'إجمالي الكمية المخلوطة'],
          g.entries.map((e) => <Object?>[e.key, e.value.length, fmtNum(_sumQty(e.value))]).toList(),
        );
      case 'نسب وتركيزات المكونات':
        double avg(double Function(MixingRecord) f) {
          final v = list.map(f).where((x) => x > 0).toList();
          return v.isEmpty ? 0 : v.reduce((a, b) => a + b) / v.length;
        }

        return _ReportData(
          ['RNF / PATCH NUMBER', 'التركيز', 'تركيز الكحول', 'تركيز الماء', 'كمية الكحول المستخدمة', 'كمية الماء'],
          [
            ...list.map((m) => <Object?>[
                  store.mixingRef(m),
                  fmtNum(m.concentration),
                  fmtNum(m.alcoholConcentration),
                  fmtNum(m.waterConcentration),
                  fmtNum(m.usedAlcoholQuantity),
                  fmtNum(m.usedWaterQuantity),
                ]),
            <Object?>[
              'المتوسط العام',
              fmtNum(avg((m) => m.concentration)),
              fmtNum(avg((m) => m.alcoholConcentration)),
              fmtNum(avg((m) => m.waterConcentration)),
              fmtNum(list.fold(0.0, (s, m) => s + m.usedAlcoholQuantity)),
              fmtNum(list.fold(0.0, (s, m) => s + m.usedWaterQuantity)),
            ],
          ],
          note: 'متوسطات وصفية للتركيزات المسجلة فقط، دون افتراض معادلات خلط.',
        );
      case 'حركة المخزون':
        final moves = store.sortedMovements().where((mv) => _inPeriod(mv.date)).toList();
        return _ReportData(
          ['التاريخ', 'النوع', 'المادة', 'الكمية', 'الوحدة', 'BATCH', 'البيان', 'مرتبطة بعملية'],
          moves.map((mv) => <Object?>[
                mv.date,
                mv.type,
                mv.refName,
                fmtNum(mv.quantity),
                mv.unit,
                mv.batch,
                mv.reason,
                mv.mixingRef,
              ]).toList(),
        );
      case 'أرصدة المواد':
        return _ReportData(
          ['المادة', 'النوع', 'الكود', 'الرصيد الحالي', 'الوحدة', 'الحد الأدنى'],
          store.stockRefs().map((e) {
            final k = e.kind == RefKind.oil ? 'oil' : 'material';
            return <Object?>[
              e.name,
              e.kind == RefKind.oil ? 'زيت عطري' : e.type,
              e.code,
              fmtNum(store.balanceOf(k, e.id)),
              e.unit,
              fmtNum(e.exNum('minStock')),
            ];
          }).toList(),
        );
      default: // تفصيلي لدفعة
        MixingRecord? m;
        for (final x in store.mixings) {
          if (x.id == selectedMixingId) m = x;
        }
        if (m == null) {
          return _ReportData(['الحقل', 'القيمة'], [], note: 'اختر عملية خلط من القائمة أعلاه');
        }
        return _ReportData(
          ['الحقل', 'القيمة'],
          [
            ...m.toFieldMap().entries.map((e) => <Object?>[e.key, e.value.isEmpty ? '—' : e.value]),
            <Object?>['المستودع', store.refName(m.warehouseId)],
            <Object?>['الحالة', m.status],
            <Object?>['الزيت المصروف فعلياً', fmtNum(m.issuedOilQuantity)],
            <Object?>['الكحول المصروف فعلياً', fmtNum(m.issuedAlcoholQuantity)],
            <Object?>['الماء المصروف فعلياً', fmtNum(m.issuedWaterQuantity)],
            <Object?>['اللون المصروف فعلياً', fmtNum(m.issuedColorQuantity)],
          ],
        );
    }
  }

  bool _inPeriod(String dateStr) {
    final d = parseDate(dateStr);
    if (d == null) return true;
    final f = parseDate(_from.text);
    final t = parseDate(_to.text);
    if (f != null && d.isBefore(DateTime(f.year, f.month, f.day))) return false;
    if (t != null && d.isAfter(DateTime(t.year, t.month, t.day, 23, 59))) return false;
    return true;
  }

  @override
  Widget build(BuildContext context) {
    if (!store.can('reports.view')) {
      return Scaffold(
        appBar: AppBar(title: const Text('التقارير')),
        body: const EmptyState(icon: Icons.lock_outline, text: 'صلاحيتك لا تسمح بعرض التقارير'),
      );
    }
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final data = _build();
        final isBatchDetail = reportType == _reportTypes.last;
        return Scaffold(
          appBar: AppBar(title: const Text('التقارير والتحليلات')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StringDropdown(
                label: 'نوع التقرير',
                value: reportType,
                options: _reportTypes,
                allowEmpty: false,
                onChanged: (v) => setState(() => reportType = v),
              ),
              const SizedBox(height: 12),
              if (reportType.startsWith('الإنتاج حسب الفترة'))
                StringDropdown(
                  label: 'تجميع الفترة',
                  value: granularity,
                  options: const ['يومي', 'شهري', 'سنوي'],
                  allowEmpty: false,
                  onChanged: (v) => setState(() => granularity = v),
                ),
              if (isBatchDetail) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: store.mixings.any((m) => m.id == selectedMixingId) ? selectedMixingId : '',
                  decoration: const InputDecoration(labelText: 'عملية الخلط'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('اختر عملية…')),
                    ...store.sortedMixings.map((m) => DropdownMenuItem(
                          value: m.id,
                          child: Text('${store.mixingRef(m)} — ${m.customer} — ${m.item}'),
                        )),
                  ],
                  onChanged: (v) => setState(() => selectedMixingId = v ?? ''),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _from,
                    decoration: InputDecoration(
                      labelText: 'من تاريخ',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calendar_month_outlined),
                        onPressed: () async {
                          await pickDateField(context, _from);
                          setState(() {});
                        },
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: _to,
                    decoration: InputDecoration(
                      labelText: 'إلى تاريخ',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.calendar_month_outlined),
                        onPressed: () async {
                          await pickDateField(context, _to);
                          setState(() {});
                        },
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: RefDropdown(
                    label: 'العميل',
                    valueId: customerId,
                    items: store.byKind(RefKind.customer, activeOnly: false),
                    onChanged: (v) => setState(() => customerId = v),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: RefDropdown(
                    label: 'الصنف / المنتج',
                    valueId: itemId,
                    items: store.byKind(RefKind.item, activeOnly: false),
                    onChanged: (v) => setState(() => itemId = v),
                  ),
                ),
                SizedBox(
                  width: 210,
                  child: RefDropdown(
                    label: 'الخزان',
                    valueId: tankId,
                    items: store.byKind(RefKind.tank, activeOnly: false),
                    onChanged: (v) => setState(() => tankId = v),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: Text(reportType,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ),
                IconButton(
                  icon: const Icon(Icons.print_outlined),
                  tooltip: 'معاينة طباعة التقرير',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _ReportPrintPreview(
                        store: store,
                        title: reportType,
                        data: data,
                      ),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () async {
                    final p = await ExportService(store).exportTable(reportType, data.headers, data.rows);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم تصدير التقرير: $p')));
                  },
                  icon: const Icon(Icons.download_outlined),
                  label: const Text('تصدير Excel'),
                ),
              ]),
              if (data.note.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(data.note, style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
              const SizedBox(height: 12),
              if (data.rows.isEmpty)
                const EmptyState(icon: Icons.query_stats_outlined, text: 'لا توجد بيانات مطابقة لهذا التقرير')
              else
                Card(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(
                        Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                      ),
                      columns: data.headers
                          .map((h) => DataColumn(
                                label: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 180),
                                  child: Text(h, overflow: TextOverflow.ellipsis),
                                ),
                              ))
                          .toList(),
                      rows: data.rows
                          .map((r) => DataRow(
                                cells: r
                                    .map((v) => DataCell(ConstrainedBox(
                                          constraints: const BoxConstraints(maxWidth: 180),
                                          child: Text('$v', overflow: TextOverflow.ellipsis),
                                        )))
                                    .toList(),
                              ))
                          .toList(),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

class _ReportPrintPreview extends StatelessWidget {
  const _ReportPrintPreview({required this.store, required this.title, required this.data});
  final AppStore store;
  final String title;
  final _ReportData data;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('طباعة: $title')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(store.factoryName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          Text(title),
          if (data.note.isNotEmpty) Text(data.note, style: const TextStyle(fontSize: 12, color: Colors.black54)),
          const SizedBox(height: 12),
          Card(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                ),
                columns: data.headers.map((h) => DataColumn(label: Text(h))).toList(),
                rows: data.rows
                    .map((r) => DataRow(cells: r.map((v) => DataCell(Text('$v'))).toList()))
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text('استخدم زر التصدير من شاشة التقرير للحصول على ملف Excel (CSV)، أو اطبع هذا الجدول من نظام التشغيل.'),
        ],
      ),
    );
  }
}
