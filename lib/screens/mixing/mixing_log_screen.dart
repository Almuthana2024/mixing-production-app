import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../services/export_service.dart';
import '../../widgets/common_widgets.dart';
import 'issue_dialog.dart';
import 'mixing_form_screen.dart';
import 'mixing_print_preview.dart';

class MixingLogScreen extends StatefulWidget {
  const MixingLogScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<MixingLogScreen> createState() => _MixingLogScreenState();
}

class _MixingLogScreenState extends State<MixingLogScreen> {
  final _query = TextEditingController();
  final _from = TextEditingController();
  final _to = TextEditingController();
  String customerId = '';
  String itemId = '';
  String oilId = '';
  String tankId = '';
  String warehouseId = '';
  String status = '';

  AppStore get store => widget.store;

  @override
  void dispose() {
    _query.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  List<MixingRecord> get _filtered => store.filterMixings(
        query: _query.text,
        from: parseDate(_from.text),
        to: parseDate(_to.text),
        customer: customerId,
        item: itemId,
        oil: oilId,
        tankId: tankId,
        warehouseId: warehouseId,
        status: status,
      );

  Future<void> _openForm([MixingRecord? m]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => MixingFormScreen(store: store, existing: m)),
    );
    if (changed == true && mounted) setState(() {});
  }

  Future<void> _export() async {
    final path = await ExportService(store).exportMixingLog(_filtered, '');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم تصدير سجل الخلط: $path')),
    );
  }

  void _print() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MixingPrintPreview(store: store, records: _filtered),
      ),
    );
  }

  Future<void> _issue(MixingRecord m) async {
    await showIssueDialog(context, store, m);
    if (mounted) setState(() {});
  }

  Future<void> _delete(MixingRecord m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف العملية؟'),
        content: Text('حذف عملية ${store.mixingRef(m)}؟ لا يمكن حذف العمليات المعتمدة إلا بصلاحية مدير النظام.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = store.deleteMixing(m);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'تم حذف العملية')));
    setState(() {});
  }

  void _details(MixingRecord m) {
    final audits = store.audits
        .where((a) => a.entity == 'عمليات الخلط' && a.entityRef == store.mixingRef(m))
        .toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(20),
          children: [
            Row(children: [
              Expanded(
                child: Text(
                  'تفاصيل عملية خلط ${store.mixingRef(m)}',
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
                ),
              ),
              if (m.isDemo) const Chip(label: Text('تجريبي'), backgroundColor: Colors.amber),
            ]),
            const SizedBox(height: 12),
            ...m.toFieldMap().entries.map((e) => ListTile(
                  dense: true,
                  title: Text(e.key),
                  trailing: Text(e.value.isEmpty ? '—' : e.value),
                )),
            const Divider(),
            ListTile(title: const Text('المستودع'), trailing: Text(store.refName(m.warehouseId).isEmpty ? '—' : store.refName(m.warehouseId))),
            ListTile(title: const Text('الحالة'), trailing: Text(m.status)),
            ListTile(title: const Text('الزيت المصروف فعلياً'), trailing: Text(fmtNum(m.issuedOilQuantity))),
            ListTile(title: const Text('الكحول المصروف فعلياً'), trailing: Text(fmtNum(m.issuedAlcoholQuantity))),
            ListTile(title: const Text('الماء المصروف فعلياً'), trailing: Text(fmtNum(m.issuedWaterQuantity))),
            ListTile(title: const Text('اللون المصروف فعلياً'), trailing: Text(fmtNum(m.issuedColorQuantity))),
            ListTile(title: const Text('أنشئت بواسطة'), trailing: Text(m.createdBy)),
            ListTile(title: const Text('آخر تعديل بواسطة'), trailing: Text(m.updatedBy)),
            if (audits.isNotEmpty) ...[
              const Divider(),
              const Text('سجل التعديلات على هذه العملية',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              ...audits.map((a) => ListTile(
                    dense: true,
                    title: Text('${a.action} — ${a.userName}'),
                    subtitle: Text('${a.at} ${a.details}'),
                  )),
            ],
            const SizedBox(height: 16),
            Wrap(spacing: 8, children: [
              if (store.can('mixing.edit'))
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _openForm(m);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('تعديل'),
                ),
              if (store.can('mixing.approve') && !m.stockIssued)
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _issue(m);
                  },
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('اعتماد الصرف'),
                ),
              OutlinedButton.icon(
                onPressed: () async {
                  final p = await ExportService(store).exportSingleMixing(m);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم التصدير: $p')));
                },
                icon: const Icon(Icons.download_outlined),
                label: const Text('تصدير العملية'),
              ),
            ]),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final records = _filtered;
        return Scaffold(
          appBar: AppBar(
            title: const Text('سجل عمليات الخلط'),
            actions: [
              IconButton(icon: const Icon(Icons.print_outlined), tooltip: 'طباعة السجل', onPressed: _print),
              IconButton(icon: const Icon(Icons.download_outlined), tooltip: 'تصدير Excel', onPressed: _export),
            ],
          ),
          floatingActionButton: store.can('mixing.create')
              ? FloatingActionButton.extended(
                  onPressed: () => _openForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('عملية خلط جديدة'),
                )
              : null,
          body: Column(children: [
            Card(
              margin: const EdgeInsets.all(12),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: LayoutBuilder(builder: (context, cons) {
                  final w = cons.maxWidth;
                  final fw = w >= 900 ? 210.0 : (w >= 560 ? 200.0 : w);
                  Widget sized(Widget ch) => SizedBox(width: fw, child: ch);
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      sized(TextField(
                        controller: _query,
                        decoration: const InputDecoration(
                          labelText: 'بحث برقم الدفعة / RNF / العميل / المنتج / الزيت / الباركود',
                          prefixIcon: Icon(Icons.search),
                        ),
                        onChanged: (_) => setState(() {}),
                      )),
                      sized(RefDropdown(
                        label: 'العميل',
                        valueId: customerId,
                        items: store.byKind(RefKind.customer, activeOnly: false),
                        onChanged: (v) => setState(() => customerId = v),
                      )),
                      sized(RefDropdown(
                        label: 'المنتج / الصنف',
                        valueId: itemId,
                        items: store.byKind(RefKind.item, activeOnly: false),
                        onChanged: (v) => setState(() => itemId = v),
                      )),
                      sized(RefDropdown(
                        label: 'الزيت',
                        valueId: oilId,
                        items: store.byKind(RefKind.oil, activeOnly: false),
                        onChanged: (v) => setState(() => oilId = v),
                      )),
                      sized(RefDropdown(
                        label: 'المستودع',
                        valueId: warehouseId,
                        items: store.byKind(RefKind.warehouse, activeOnly: false),
                        onChanged: (v) => setState(() => warehouseId = v),
                      )),
                      sized(RefDropdown(
                        label: 'الخزان',
                        valueId: tankId,
                        items: store.byKind(RefKind.tank, activeOnly: false),
                        onChanged: (v) => setState(() => tankId = v),
                      )),
                      sized(StringDropdown(
                        label: 'الحالة',
                        value: status,
                        options: kMixingStatuses,
                        onChanged: (v) => setState(() => status = v),
                      )),
                      sized(TextField(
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
                      )),
                      sized(TextField(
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
                      )),
                    ],
                  );
                }),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('النتائج: ${records.length} عملية'),
              ),
            ),
            Expanded(
              child: records.isEmpty
                  ? const EmptyState(icon: Icons.science_outlined, text: 'لا توجد عمليات مطابقة للتصفية')
                  : SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: DataTable(
                          headingRowColor: WidgetStateProperty.all(
                            Theme.of(context).colorScheme.primary.withValues(alpha: 0.10),
                          ),
                          columns: const [
                            DataColumn(label: Text('RNF')),
                            DataColumn(label: Text('PATCH NUMBER')),
                            DataColumn(label: Text('العميل')),
                            DataColumn(label: Text('الصنف')),
                            DataColumn(label: Text('اسم الزيت')),
                            DataColumn(label: Text('تاريخ الخلط')),
                            DataColumn(label: Text('الخزان')),
                            DataColumn(label: Text('الكمية')),
                            DataColumn(label: Text('الحالة')),
                            DataColumn(label: Text('إجراءات')),
                          ],
                          rows: records.map((m) {
                            return DataRow(
                              onSelectChanged: (_) => _details(m),
                              cells: [
                                DataCell(Text(m.rnf)),
                                DataCell(Text(m.patchNumber)),
                                DataCell(Text(m.customer)),
                                DataCell(Text(m.item)),
                                DataCell(Text(m.oilName)),
                                DataCell(Text(m.mixingDate)),
                                DataCell(Text(m.tankNumber)),
                                DataCell(Text('${fmtNum(m.mixedQuantity)} ${m.quantityUnit}')),
                                DataCell(Chip(
                                  label: Text('${m.status}${m.isDemo ? ' • تجريبي' : ''}'),
                                  visualDensity: VisualDensity.compact,
                                )),
                                DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
                                  IconButton(
                                    icon: const Icon(Icons.visibility_outlined),
                                    tooltip: 'التفاصيل',
                                    onPressed: () => _details(m),
                                  ),
                                  if (store.can('mixing.edit'))
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined),
                                      tooltip: 'تعديل',
                                      onPressed: () => _openForm(m),
                                    ),
                                  if (store.can('mixing.approve') && !m.stockIssued)
                                    IconButton(
                                      icon: const Icon(Icons.inventory_2_outlined),
                                      tooltip: 'اعتماد الصرف',
                                      onPressed: () => _issue(m),
                                    ),
                                  if (store.can('mixing.edit'))
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                                      tooltip: 'حذف',
                                      onPressed: () => _delete(m),
                                    ),
                                ])),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ),
            ),
          ]),
        );
      },
    );
  }
}
