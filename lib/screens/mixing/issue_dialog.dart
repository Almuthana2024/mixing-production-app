import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../widgets/common_widgets.dart';

class _LineDraft {
  _LineDraft(this.component, this.label, this.items, this.kind, String defQty, String defBatch, String defId)
      : qty = TextEditingController(text: defQty),
        batch = TextEditingController(text: defBatch),
        selectedId = defId;
  final String component;
  final String label;
  final List<RefEntity> items;
  final String kind;
  final TextEditingController qty;
  final TextEditingController batch;
  String selectedId;
}

/// نافذة اعتماد صرف مواد عملية خلط واحدة.
/// الكميات هنا فعلية يدخلها المسئول (قابلة للتعديل)، ولا تُشتق
/// من نسب التركيز، وتولّد حركات مخزون مرتبطة بالعملية عند الاعتماد.
Future<void> showIssueDialog(BuildContext context, AppStore store, MixingRecord m) {
  return showDialog(
    context: context,
    builder: (_) => IssueDialog(store: store, mixing: m),
  );
}

class IssueDialog extends StatefulWidget {
  const IssueDialog({super.key, required this.store, required this.mixing});
  final AppStore store;
  final MixingRecord mixing;

  @override
  State<IssueDialog> createState() => _IssueDialogState();
}

class _IssueDialogState extends State<IssueDialog> {
  late final List<_LineDraft> lines;
  bool saving = false;

  AppStore get store => widget.store;
  MixingRecord get m => widget.mixing;

  @override
  void initState() {
    super.initState();
    List<RefEntity> byType(String t) =>
        store.byKind(RefKind.material).where((e) => e.type == t).toList();
    String matchOil(String used) {
      if (m.usedOilId.isNotEmpty) return m.usedOilId;
      for (final o in store.byKind(RefKind.oil)) {
        if (o.name == used) return o.id;
      }
      return store.byKind(RefKind.oil).isNotEmpty ? store.byKind(RefKind.oil).first.id : '';
    }

    lines = [
      _LineDraft('oil', 'زيت العطر المصروف', store.byKind(RefKind.oil), 'oil', '', m.fragranceOilBatch, matchOil(m.usedOil)),
      _LineDraft('alcohol', 'الكحول المصروف', byType('كحول'), 'material', m.usedAlcoholQuantity == 0 ? '' : fmtNum(m.usedAlcoholQuantity), m.ethanolBatch,
          byType('كحول').isNotEmpty ? byType('كحول').first.id : ''),
      _LineDraft('water', 'الماء المصروف', byType('ماء'), 'material', m.usedWaterQuantity == 0 ? '' : fmtNum(m.usedWaterQuantity), m.waterBatch,
          byType('ماء').isNotEmpty ? byType('ماء').first.id : ''),
      _LineDraft('color', 'اللون المصروف', byType('لون'), 'material', '', m.colorBatch,
          byType('لون').isNotEmpty ? byType('لون').first.id : ''),
    ];
  }

  @override
  void dispose() {
    for (final l in lines) {
      l.qty.dispose();
      l.batch.dispose();
    }
    super.dispose();
  }

  void _confirm() {
    final issueLines = <IssueLine>[];
    for (final l in lines) {
      final q = parseNum(l.qty.text);
      if (q <= 0) continue;
      final ref = store.refById(l.selectedId);
      if (ref == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('اختر المادة للمكوّن: ${l.label}')),
        );
        return;
      }
      issueLines.add(IssueLine(
        component: l.component,
        refKind: l.kind,
        refId: ref.id,
        refName: ref.name,
        quantity: q,
        unit: ref.unit,
        batch: l.batch.text.trim(),
      ));
    }
    if (issueLines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أدخل كمية فعلية واحدة على الأقل للاعتماد')),
      );
      return;
    }
    setState(() => saving = true);
    store.issueMixing(m, issueLines);
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('اعتماد صرف عملية ${store.mixingRef(m)}'),
      content: SizedBox(
        width: 560,
        child: ListView(
          shrinkWrap: true,
          children: [
            const Text(
              'أدخل الكميات الفعلية المصروفة من المخزون. لن يتم خصم أي كمية إلا بعد هذا الاعتماد.',
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
            const SizedBox(height: 12),
            for (final l in lines) ...[
              Text(l.label, style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              if (l.items.isEmpty)
                const Text('لا توجد مادة مسجلة من هذا النوع — أضفها من شاشة المواد أولاً',
                    style: TextStyle(color: Colors.red, fontSize: 12))
              else
                RefDropdown(
                  label: l.label,
                  valueId: l.selectedId,
                  items: l.items,
                  allowEmpty: false,
                  onChanged: (v) => setState(() => l.selectedId = v),
                ),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                  child: TextField(
                    controller: l.qty,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'الكمية الفعلية',
                      suffixText: store.refById(l.selectedId)?.unit ?? '',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: l.batch,
                    decoration: const InputDecoration(labelText: 'BATCH'),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: saving ? null : _confirm,
          child: const Text('اعتماد الصرف'),
        ),
      ],
    );
  }
}
