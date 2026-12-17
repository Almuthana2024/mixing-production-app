import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../services/export_service.dart';
import '../../widgets/common_widgets.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String query = '';
  AppStore get store => widget.store;

  String _kindOf(RefEntity e) => e.kind == RefKind.oil ? 'oil' : 'material';

  Future<void> _addMovement() async {
    final result = await showDialog<StockMovement>(
      context: context,
      builder: (_) => _MovementDialog(store: store),
    );
    if (result != null) {
      store.addMovement(result);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final refs = store.stockRefs().where((e) =>
            query.isEmpty || e.name.contains(query) || e.code.contains(query)).toList();
        final movements = store.sortedMovements();
        return Scaffold(
          appBar: AppBar(
            title: const Text('المخزون وحركات المواد'),
            actions: [
              IconButton(
                icon: const Icon(Icons.download_outlined),
                tooltip: 'تصدير الأرصدة Excel',
                onPressed: () async {
                  final rows = store.stockRefs().map((e) {
                    final k = _kindOf(e);
                    return <Object?>[
                      e.name,
                      e.kind == RefKind.oil ? 'زيت عطري' : e.type,
                      e.code,
                      fmtNum(store.balanceOf(k, e.id)),
                      e.unit,
                      fmtNum(e.exNum('minStock')),
                    ];
                  }).toList();
                  final p = await ExportService(store).exportTable(
                    'تقرير أرصدة المواد',
                    ['المادة', 'النوع', 'الكود', 'الرصيد الحالي', 'الوحدة', 'الحد الأدنى'],
                    rows,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('تم التصدير: $p')));
                },
              ),
            ],
          ),
          floatingActionButton: store.can('inventory.edit')
              ? FloatingActionButton.extended(
                  onPressed: _addMovement,
                  icon: const Icon(Icons.add),
                  label: const Text('حركة مخزون'),
                )
              : null,
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'بحث في المواد والزيوت…',
                ),
                onChanged: (v) => setState(() => query = v.trim()),
              ),
              const SizedBox(height: 16),
              const Text('الأرصدة الحالية',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (refs.isEmpty) const Text('لا توجد مواد أو زيوت مسجلة'),
              ...refs.map((e) {
                final k = _kindOf(e);
                final bal = store.balanceOf(k, e.id);
                final min = e.exNum('minStock');
                final isLow = min > 0 && bal <= min;
                return Card(
                  child: ListTile(
                    leading: Icon(
                      e.kind == RefKind.oil ? Icons.opacity_outlined : Icons.inventory_2_outlined,
                      color: isLow ? Colors.red : null,
                    ),
                    title: Text(e.name),
                    subtitle: Text(
                        '${e.kind == RefKind.oil ? 'زيت عطري' : e.type} • الكود: ${e.code}${isLow ? ' • تنبيه انخفاض' : ''}'),
                    trailing: Text(
                      '${fmtNum(bal)} ${e.unit}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isLow ? Colors.red : null,
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 20),
              const Text('حركات المخزون (استلام / صرف)',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text(
                'حركات الصرف المرتبطة بالخلط تُنشأ فقط عند «اعتماد الصرف» من سجل الخلط.',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              if (movements.isEmpty) const Text('لا توجد حركات بعد'),
              ...movements.map((mv) => Card(
                    child: ListTile(
                      leading: Icon(
                        mv.type == 'إضافة' ? Icons.arrow_downward : Icons.arrow_upward,
                        color: mv.type == 'إضافة' ? Colors.green : Colors.orange,
                      ),
                      title: Text('${mv.type}: ${mv.refName}'),
                      subtitle: Text([
                        mv.date,
                        if (mv.reason.isNotEmpty) mv.reason,
                        if (mv.mixingRef.isNotEmpty) 'عملية: ${mv.mixingRef}',
                        if (mv.batch.isNotEmpty) 'BATCH: ${mv.batch}',
                        if (mv.userName.isNotEmpty) mv.userName,
                        if (mv.isDemo) 'تجريبي',
                      ].join(' • ')),
                      trailing: Text(
                        '${mv.type == 'إضافة' ? '+' : '−'}${fmtNum(mv.quantity)} ${mv.unit}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  )),
              const SizedBox(height: 80),
            ],
          ),
        );
      },
    );
  }
}

class _MovementDialog extends StatefulWidget {
  const _MovementDialog({required this.store});
  final AppStore store;
  @override
  State<_MovementDialog> createState() => _MovementDialogState();
}

class _MovementDialogState extends State<_MovementDialog> {
  String type = 'إضافة';
  String refId = '';
  final qty = TextEditingController();
  final batch = TextEditingController();
  final reason = TextEditingController();
  final date = TextEditingController(text: toDateKey(DateTime.now()));

  @override
  void initState() {
    super.initState();
    final refs = widget.store.stockRefs();
    if (refs.isNotEmpty) refId = refs.first.id;
  }

  @override
  void dispose() {
    qty.dispose();
    batch.dispose();
    reason.dispose();
    date.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ref = widget.store.refById(refId);
    return AlertDialog(
      title: const Text('حركة مخزون يدوية'),
      content: SizedBox(
        width: 460,
        child: ListView(shrinkWrap: true, children: [
          StringDropdown(
            label: 'نوع الحركة',
            value: type,
            options: const ['إضافة', 'صرف'],
            allowEmpty: false,
            onChanged: (v) => setState(() => type = v),
          ),
          const SizedBox(height: 10),
          RefDropdown(
            label: 'المادة / الزيت',
            valueId: refId,
            items: widget.store.stockRefs(),
            allowEmpty: false,
            onChanged: (v) => setState(() => refId = v),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: qty,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'الكمية',
              suffixText: ref?.unit ?? '',
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: date,
            decoration: InputDecoration(
              labelText: 'التاريخ',
              suffixIcon: IconButton(
                icon: const Icon(Icons.calendar_month_outlined),
                onPressed: () => pickDateField(context, date),
              ),
            ),
          ),
          const SizedBox(height: 10),
          TextField(controller: batch, decoration: const InputDecoration(labelText: 'BATCH')),
          const SizedBox(height: 10),
          TextField(controller: reason, decoration: const InputDecoration(labelText: 'السبب / البيان')),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            final q = parseNum(qty.text);
            if (q <= 0 || ref == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('أدخل مادة وكمية صحيحة')),
              );
              return;
            }
            Navigator.pop(
              context,
              StockMovement(
                id: newId(),
                date: date.text.trim(),
                refKind: ref.kind == RefKind.oil ? 'oil' : 'material',
                refId: ref.id,
                refName: ref.name,
                type: type,
                quantity: q,
                unit: ref.unit,
                batch: batch.text.trim(),
                reason: reason.text.trim(),
                userName: widget.store.currentUser?.name ?? '',
              ),
            );
          },
          child: const Text('حفظ الحركة'),
        ),
      ],
    );
  }
}
