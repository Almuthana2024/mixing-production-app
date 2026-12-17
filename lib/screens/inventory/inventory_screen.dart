import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../services/export_service.dart';
import '../../widgets/common_widgets.dart';

/// شاشة مخزون واحدة بتبويبات: نظرة عامة، الخزانات، الزيوت والمواد، الحركات.
/// (لا شاشات منفصلة للخزانات أو الزيوت أو المواد.)
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  String tab = 'overview';
  String query = '';
  AppStore get store => widget.store;

  String _kindOf(RefEntity e) => e.kind == RefKind.oil ? 'oil' : 'material';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('المخزون'),
          actions: [
            IconButton(
              tooltip: 'تصدير الأرصدة Excel',
              icon: const Icon(Icons.download_rounded),
              onPressed: () async {
                final rows = store.stockRefs().map((e) => <Object?>[
                      e.name,
                      e.kind == RefKind.oil ? 'زيت عطري' : e.type,
                      e.code,
                      fmtNum(store.balanceOf(_kindOf(e), e.id)),
                      e.unit,
                      fmtNum(e.exNum('minStock')),
                    ]).toList();
                final p = await ExportService(store).exportTable(
                  'تقرير أرصدة المواد',
                  ['المادة', 'النوع', 'الكود', 'الرصيد الحالي', 'الوحدة', 'الحد الأدنى'],
                  rows,
                );
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('تم التصدير: $p')));
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'overview', label: Text('الأرصدة'), icon: Icon(Icons.pie_chart_rounded)),
                ButtonSegment(value: 'tanks', label: Text('الخزانات'), icon: Icon(Icons.storage_rounded)),
                ButtonSegment(value: 'items', label: Text('الزيوت والمواد'), icon: Icon(Icons.opacity_rounded)),
                ButtonSegment(value: 'moves', label: Text('الحركات'), icon: Icon(Icons.swap_horiz_rounded)),
              ],
              selected: {tab},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => tab = v.first),
            ),
            const SizedBox(height: 14),
            if (tab == 'overview') _overview(),
            if (tab == 'tanks') _tanks(),
            if (tab == 'items') _items(),
            if (tab == 'moves') _moves(),
          ],
        ),
      ),
    );
  }

  Widget _overview() {
    final refs = store.stockRefs();
    final low = refs.where((e) {
      final min = e.exNum('minStock');
      return min > 0 && store.balanceOf(_kindOf(e), e.id) <= min;
    }).toList();
    if (refs.isEmpty) {
      return const EmptyState(icon: Icons.inventory_2_outlined, text: 'لا توجد مواد أو زيوت بعد\nأضفها من تبويب «الزيوت والمواد»');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (low.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.red),
              const SizedBox(width: 10),
              Expanded(child: Text('${low.length} مادة وصلت للحد الأدنى أو دونه')),
            ]),
          ),
        ...refs.map((e) {
          final bal = store.balanceOf(_kindOf(e), e.id);
          final isLow = e.exNum('minStock') > 0 && bal <= e.exNum('minStock');
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: e.kind == RefKind.oil
                      ? AppColors.goldGradient
                      : AppColors.tealGradient,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                    e.kind == RefKind.oil
                        ? Icons.opacity_rounded
                        : Icons.inventory_2_rounded,
                    color: Colors.white,
                    size: 19),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                        '${e.kind == RefKind.oil ? 'زيت عطري' : e.type} • ${e.code}',
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.55))),
                  ],
                ),
              ),
              Text('${fmtNum(bal)} ${e.unit}',
                  style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: isLow ? Colors.red : null)),
            ]),
          );
        }),
      ],
    );
  }

  Widget _tanks() {
    final tanks = store.byKind(RefKind.tank, activeOnly: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(
              child: Text('خزانات المصنع',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (store.can('master.edit'))
            FilledButton.icon(
              onPressed: () => _tankDialog(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('خزان جديد'),
            ),
        ]),
        const SizedBox(height: 12),
        if (tanks.isEmpty) const Text('لا توجد خزانات مسجلة بعد'),
        ...tanks.map((t) {
          var used = 0.0;
          var count = 0;
          for (final m in store.activeMixings) {
            if (m.tankId == t.id || m.tankNumber == t.name || m.tankNumber == t.code) {
              used += m.mixedQuantity;
              count++;
            }
          }
          final cap = t.exNum('capacity');
          final ratio = cap > 0 ? (used / cap).clamp(0.0, 1.0) : 0.0;
          final wh = t.ex('warehouse').isNotEmpty
              ? t.ex('warehouse')
              : store.refName(t.ex('warehouseId'));
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              // مقياس خزان بصري
              Container(
                width: 42,
                height: 84,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.45),
                      width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      height: 80 * ratio,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [AppColors.emeraldBright, AppColors.goldLight],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(t.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(
                        '${t.code} • السعة ${fmtNum(cap)} ${t.unit}${wh.isEmpty ? '' : ' • $wh'}',
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.55))),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(8),
                      color: AppColors.gold,
                    ),
                    const SizedBox(height: 4),
                    Text('$count عملية • استغلال ${fmtNum(ratio * 100)}%',
                        style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
              if (store.can('master.edit')) ...[
                IconButton(
                    icon: const Icon(Icons.edit_rounded),
                    onPressed: () => _tankDialog(entity: t)),
                IconButton(
                  icon: const Icon(Icons.delete_rounded, color: Colors.red),
                  onPressed: () {
                    final err = store.deleteRef(t);
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(err ?? 'تم حذف الخزان')));
                  },
                ),
              ],
            ]),
          );
        }),
      ],
    );
  }

  Widget _items() {
    final refs = store.stockRefs().where((e) =>
        query.isEmpty || e.name.contains(query)).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SearchPill(
          hint: 'ابحث في الزيوت والمواد…',
          onChanged: (v) => setState(() => query = v.trim()),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Expanded(
              child: Text('الزيوت العطرية والمواد الخام',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (store.can('master.edit'))
            FilledButton.icon(
              onPressed: () => _itemDialog(),
              icon: const Icon(Icons.add_rounded),
              label: const Text('إضافة'),
            ),
        ]),
        const SizedBox(height: 12),
        if (refs.isEmpty) const Text('لا توجد عناصر مطابقة'),
        ...refs.map((e) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                CircleAvatar(
                  backgroundColor: (e.kind == RefKind.oil
                          ? AppColors.gold
                          : AppColors.emeraldBright)
                      .withValues(alpha: 0.16),
                  child: Icon(
                      e.kind == RefKind.oil
                          ? Icons.opacity_rounded
                          : Icons.inventory_2_rounded,
                      color: e.kind == RefKind.oil
                          ? AppColors.gold
                          : AppColors.emeraldBright),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(e.name,
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                          '${e.kind == RefKind.oil ? 'زيت عطري' : e.type} • الرصيد ${fmtNum(store.balanceOf(_kindOf(e), e.id))} ${e.unit}',
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.55))),
                    ],
                  ),
                ),
                if (store.can('master.edit')) ...[
                  IconButton(
                      icon: const Icon(Icons.edit_rounded),
                      onPressed: () => _itemDialog(entity: e)),
                  IconButton(
                    icon: const Icon(Icons.delete_rounded, color: Colors.red),
                    onPressed: () {
                      final err = store.deleteRef(e);
                      if (!mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(err ?? 'تم الحذف')));
                    },
                  ),
                ],
              ]),
            )),
      ],
    );
  }

  Widget _moves() {
    final moves = store.sortedMovements();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Expanded(
              child: Text('حركات المخزون',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
          if (store.can('inventory.edit'))
            FilledButton.icon(
              onPressed: _addMovement,
              icon: const Icon(Icons.add_rounded),
              label: const Text('حركة يدوية'),
            ),
        ]),
        const SizedBox(height: 6),
        const Text(
          'حركات صرف الخلط تُنشأ فقط عند اعتماد الصرف من سجل الخلط.',
          style: TextStyle(fontSize: 12, color: Colors.black54),
        ),
        const SizedBox(height: 12),
        if (moves.isEmpty) const Text('لا توجد حركات بعد'),
        ...moves.map((mv) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: (mv.type == 'إضافة' ? Colors.green : Colors.orange)
                        .withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                      mv.type == 'إضافة'
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded,
                      color: mv.type == 'إضافة' ? Colors.green : Colors.orange,
                      size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${mv.type}: ${mv.refName}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text(
                          [
                            mv.date,
                            if (mv.reason.isNotEmpty) mv.reason,
                            if (mv.mixingRef.isNotEmpty) 'عملية ${mv.mixingRef}',
                            if (mv.isDemo) 'تجريبي',
                          ].join(' • '),
                          style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurface
                                  .withValues(alpha: 0.55))),
                    ],
                  ),
                ),
                Text('${mv.type == 'إضافة' ? '+' : '−'}${fmtNum(mv.quantity)} ${mv.unit}',
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ]),
            )),
      ],
    );
  }

  // ───────────────────────── حوارات الإضافة/التعديل ─────────────────────────

  Future<void> _addMovement() async {
    final mv = await showDialog<StockMovement>(
      context: context,
      builder: (_) => _MovementDialog(store: store),
    );
    if (mv != null) store.addMovement(mv);
  }

  Future<void> _tankDialog({RefEntity? entity}) async {
    final name = TextEditingController(text: entity?.name ?? '');
    final code = TextEditingController(text: entity?.code ?? '');
    final cap = TextEditingController(
        text: entity == null || entity.exNum('capacity') == 0
            ? ''
            : fmtNum(entity.exNum('capacity')));
    final wh = TextEditingController(
        text: entity?.ex('warehouse') ??
            (entity == null ? '' : store.refName(entity.ex('warehouseId'))));
    var unit = entity?.unit.isNotEmpty == true ? entity!.unit : 'لتر';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(entity == null ? 'خزان جديد' : 'تعديل خزان'),
          content: SizedBox(
            width: 420,
            child: ListView(shrinkWrap: true, children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'اسم الخزان')),
              const SizedBox(height: 10),
              TextField(controller: code, decoration: const InputDecoration(labelText: 'رقم الخزان')),
              const SizedBox(height: 10),
              TextField(
                  controller: cap,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'السعة')),
              const SizedBox(height: 10),
              StringDropdown(
                label: 'وحدة السعة',
                value: unit,
                options: const ['لتر', 'مل', 'كيلوجرام', 'جرام'],
                allowEmpty: false,
                onChanged: (v) => setS(() => unit = v),
              ),
              const SizedBox(height: 10),
              TextField(controller: wh, decoration: const InputDecoration(labelText: 'المستودع / الموقع')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final e = entity?.copy() ?? RefEntity(id: newId(), kind: RefKind.tank);
    e.name = name.text.trim();
    e.code = code.text.trim();
    e.unit = unit;
    e.setEx('capacity', cap.text.trim());
    e.setEx('warehouse', wh.text.trim());
    e.setEx('warehouseId', '');
    if (entity == null) {
      store.addRef(e);
    } else {
      store.updateRef(e);
    }
  }

  Future<void> _itemDialog({RefEntity? entity}) async {
    final isOilExisting = entity?.kind == RefKind.oil;
    var kindChoice = entity == null
        ? 'زيت عطري'
        : (isOilExisting ? 'زيت عطري' : (entity.type.isEmpty ? 'أخرى' : entity.type));
    final name = TextEditingController(text: entity?.name ?? '');
    final code = TextEditingController(text: entity?.code ?? '');
    final barcode = TextEditingController(text: entity?.barcode ?? '');
    final opening = TextEditingController(
        text: entity == null || entity.exNum('openingBalance') == 0
            ? ''
            : fmtNum(entity.exNum('openingBalance')));
    final minStock = TextEditingController(
        text: entity == null || entity.exNum('minStock') == 0
            ? ''
            : fmtNum(entity.exNum('minStock')));
    var unit = entity?.unit.isNotEmpty == true ? entity!.unit : 'لتر';
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(entity == null ? 'إضافة زيت / مادة' : 'تعديل'),
          content: SizedBox(
            width: 420,
            child: ListView(shrinkWrap: true, children: [
              StringDropdown(
                label: 'النوع',
                value: kindChoice,
                options: kMaterialTypes,
                allowEmpty: false,
                onChanged: (v) => setS(() => kindChoice = v),
              ),
              const SizedBox(height: 10),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
              const SizedBox(height: 10),
              TextField(controller: code, decoration: const InputDecoration(labelText: 'الكود')),
              const SizedBox(height: 10),
              TextField(controller: barcode, decoration: const InputDecoration(labelText: 'الباركود')),
              const SizedBox(height: 10),
              StringDropdown(
                label: 'وحدة القياس',
                value: unit,
                options: const ['لتر', 'مل', 'كيلوجرام', 'جرام', 'عبوة'],
                allowEmpty: false,
                onChanged: (v) => setS(() => unit = v),
              ),
              const SizedBox(height: 10),
              TextField(
                  controller: opening,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'الرصيد الافتتاحي')),
              const SizedBox(height: 10),
              TextField(
                  controller: minStock,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'الحد الأدنى للتنبيه')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
          ],
        ),
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final asOil = kindChoice == 'زيت عطري';
    final e = entity?.copy() ??
        RefEntity(id: newId(), kind: asOil ? RefKind.oil : RefKind.material);
    e.name = name.text.trim();
    e.code = code.text.trim();
    e.barcode = barcode.text.trim();
    e.unit = unit;
    e.type = asOil ? 'زيت عطري' : kindChoice;
    e.setEx('openingBalance', opening.text.trim());
    e.setEx('minStock', minStock.text.trim());
    if (entity == null) {
      store.addRef(e);
    } else {
      store.updateRef(e);
    }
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
        width: 440,
        child: ListView(shrinkWrap: true, children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'إضافة', label: Text('استلام'), icon: Icon(Icons.add_rounded)),
              ButtonSegment(value: 'صرف', label: Text('صرف'), icon: Icon(Icons.remove_rounded)),
            ],
            selected: {type},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => type = v.first),
          ),
          const SizedBox(height: 14),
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
            decoration: InputDecoration(labelText: 'الكمية', suffixText: ref?.unit ?? ''),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: date,
            decoration: InputDecoration(
              labelText: 'التاريخ',
              suffixIcon: IconButton(
                icon: const Icon(Icons.calendar_month_rounded),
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
                  const SnackBar(content: Text('أدخل مادة وكمية صحيحة')));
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
