import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../widgets/common_widgets.dart';

/// نموذج عملية خلط جديد — الحقول الـ24 الأصلية نفسها، بواجهة مبسطة:
/// العميل والصنف والزيت حقول ذكية باقتراحات من البيانات السابقة،
/// والخزان يُختار بشرائح من خزانات المخزون، والألوان بلوحة ألوان بصرية.
class MixingFormScreen extends StatefulWidget {
  const MixingFormScreen({super.key, required this.store, this.existing});
  final AppStore store;
  final MixingRecord? existing;

  @override
  State<MixingFormScreen> createState() => _MixingFormScreenState();
}

const _palette = <List<dynamic>>[
  ['ذهبي', Color(0xFFC99A3C)],
  ['أحمر', Color(0xFFC0392B)],
  ['أزرق', Color(0xFF2E86AB)],
  ['أخضر', Color(0xFF12947A)],
  ['وردي', Color(0xFFE58AA5)],
  ['بنفسجي', Color(0xFF6C5CE7)],
  ['أسود', Color(0xFF222222)],
  ['شفاف', Color(0xFFD9E2E0)],
];

const _glassSizes = ['50 مل', '100 مل', '200 مل', '250 مل', '500 مل', '1 لتر'];
const _units = ['لتر', 'مل', 'كيلوجرام', 'جرام'];

class _MixingFormScreenState extends State<MixingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> c = {};
  String tankId = '';
  String quantityUnit = 'لتر';
  String status = 'مسودة';
  double conc = 0;
  double alcConc = 0;
  double watConc = 0;

  AppStore get store => widget.store;
  bool get isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    void t(String k, String v) {
      c[k] = TextEditingController(text: v);
    }

    t('rnf', e?.rnf ?? '');
    t('patchNumber', e?.patchNumber ?? '');
    t('customer', e?.customer ?? '');
    t('jobOrderCustomer', e?.jobOrderCustomer ?? '');
    t('item', e?.item ?? '');
    t('oilName', e?.oilName ?? '');
    t('barcode', e?.barcode ?? '');
    t('mixingDate', e?.mixingDate ?? toDateKey(DateTime.now()));
    t('tankNumber', e?.tankNumber ?? '');
    t('mixedQuantity', e == null || e.mixedQuantity == 0 ? '' : fmtNum(e.mixedQuantity));
    t('operationStartDate', e?.operationStartDate ?? toDateKey(DateTime.now()));
    t('ethanolBatch', e?.ethanolBatch ?? '');
    t('waterBatch', e?.waterBatch ?? '');
    t('fragranceOilBatch', e?.fragranceOilBatch ?? '');
    t('colorBatch', e?.colorBatch ?? '');
    t('glassSize', e?.glassSize ?? '');
    t('concentration', e == null || e.concentration == 0 ? '' : fmtNum(e.concentration));
    t('usedOil', e?.usedOil ?? '');
    t('alcoholConcentration', e == null || e.alcoholConcentration == 0 ? '' : fmtNum(e.alcoholConcentration));
    t('usedAlcoholQuantity', e == null || e.usedAlcoholQuantity == 0 ? '' : fmtNum(e.usedAlcoholQuantity));
    t('waterConcentration', e == null || e.waterConcentration == 0 ? '' : fmtNum(e.waterConcentration));
    t('usedWaterQuantity', e == null || e.usedWaterQuantity == 0 ? '' : fmtNum(e.usedWaterQuantity));
    t('color', e?.color ?? '');
    t('color2', e?.color2 ?? '');

    conc = e?.concentration ?? 0;
    alcConc = e?.alcoholConcentration ?? 0;
    watConc = e?.waterConcentration ?? 0;
    quantityUnit = e?.quantityUnit.isNotEmpty == true
        ? e!.quantityUnit
        : (store.settings['defaultUnit'] ?? 'لتر');
    status = e?.status ?? 'مسودة';
    tankId = _matchTank(e);
  }

  String _matchTank(MixingRecord? e) {
    if (e == null) return '';
    if (e.tankId.isNotEmpty && store.refById(e.tankId) != null) return e.tankId;
    for (final x in store.byKind(RefKind.tank, activeOnly: false)) {
      if (x.name == e.tankNumber || x.code == e.tankNumber) return x.id;
    }
    return '';
  }

  @override
  void dispose() {
    for (final x in c.values) {
      x.dispose();
    }
    super.dispose();
  }

  String val(String k) => c[k]?.text.trim() ?? '';
  double numVal(String k) => parseNum(c[k]?.text);

  String _matchByName(RefKind kind, String name) {
    for (final x in store.byKind(kind, activeOnly: false)) {
      if (x.name == name) return x.id;
    }
    return '';
  }

  List<String> get _customerOptions {
    final s = <String>{};
    for (final x in store.byKind(RefKind.customer)) s.add(x.name);
    for (final m in store.mixings) {
      if (m.customer.isNotEmpty) s.add(m.customer);
    }
    return s.toList();
  }

  List<String> get _itemOptions {
    final s = <String>{};
    for (final m in store.mixings) {
      if (m.item.isNotEmpty) s.add(m.item);
    }
    return s.toList();
  }

  List<String> get _oilOptions {
    final s = <String>{};
    for (final x in store.byKind(RefKind.oil)) s.add(x.name);
    for (final m in store.mixings) {
      if (m.oilName.isNotEmpty) s.add(m.oilName);
      if (m.usedOil.isNotEmpty) s.add(m.usedOil);
    }
    return s.toList();
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (val('rnf').isEmpty && val('patchNumber').isEmpty) {
      _msg('أدخل على الأقل RNF أو رقم الدفعة PATCH NUMBER');
      return;
    }
    if (store.mixingRefExists(
        val('rnf'), val('patchNumber'), widget.existing?.id ?? '')) {
      _msg('هذا الرقم (RNF / PATCH NUMBER) مسجل لعملية أخرى');
      return;
    }
    if (status == 'معتمدة' && !store.can('mixing.approve')) {
      _msg('اعتماد العملية يتطلب صلاحية مسؤول الإنتاج أو مدير النظام');
      return;
    }

    final tank = store.refById(tankId);
    final nowIso = DateTime.now().toIso8601String();
    final user = store.currentUser?.name ?? '';
    final old = widget.existing;

    String keepId(String oldId, String oldText, String key, RefKind kind) {
      final v = val(key);
      if (v.isEmpty) return '';
      if (oldId.isNotEmpty && v == oldText) return oldId;
      return _matchByName(kind, v);
    }

    final tankText = val('tankNumber');
    final tankLinked = tank != null &&
        (tankText.isEmpty ||
            tankText == tank.name ||
            tankText == tank.code ||
            tankText == (tank.code.isNotEmpty ? tank.code : tank.name));

    final rec = MixingRecord(
      id: old?.id ?? newId(),
      rnf: val('rnf'),
      patchNumber: val('patchNumber'),
      customer: val('customer'),
      jobOrderCustomer: val('jobOrderCustomer'),
      item: val('item'),
      oilName: val('oilName'),
      barcode: val('barcode'),
      mixingDate: val('mixingDate'),
      tankNumber: tankText,
      mixedQuantity: numVal('mixedQuantity'),
      operationStartDate: val('operationStartDate'),
      ethanolBatch: val('ethanolBatch'),
      waterBatch: val('waterBatch'),
      fragranceOilBatch: val('fragranceOilBatch'),
      colorBatch: val('colorBatch'),
      glassSize: val('glassSize'),
      concentration: parseNum(c['concentration']?.text),
      usedOil: val('usedOil'),
      alcoholConcentration: parseNum(c['alcoholConcentration']?.text),
      usedAlcoholQuantity: numVal('usedAlcoholQuantity'),
      waterConcentration: parseNum(c['waterConcentration']?.text),
      usedWaterQuantity: numVal('usedWaterQuantity'),
      color: val('color'),
      color2: val('color2'),
      customerId: keepId(old?.customerId ?? '', old?.customer ?? '', 'customer', RefKind.customer),
      itemId: old != null && val('item') == old.item ? old.itemId : '',
      oilId: keepId(old?.oilId ?? '', old?.oilName ?? '', 'oilName', RefKind.oil),
      tankId: tankLinked ? tank.id : '',
      warehouseId: tank?.ex('warehouseId') ?? old?.warehouseId ?? '',
      usedOilId: keepId(old?.usedOilId ?? '', old?.usedOil ?? '', 'usedOil', RefKind.oil),
      colorId: keepId(old?.colorId ?? '', old?.color ?? '', 'color', RefKind.color),
      color2Id: keepId(old?.color2Id ?? '', old?.color2 ?? '', 'color2', RefKind.color),
      quantityUnit: quantityUnit,
      status: status,
      stockIssued: old?.stockIssued ?? false,
      issuedOilQuantity: old?.issuedOilQuantity ?? 0,
      issuedAlcoholQuantity: old?.issuedAlcoholQuantity ?? 0,
      issuedWaterQuantity: old?.issuedWaterQuantity ?? 0,
      issuedColorQuantity: old?.issuedColorQuantity ?? 0,
      issuedBy: old?.issuedBy ?? '',
      issuedAt: old?.issuedAt ?? '',
      createdBy: old?.createdBy ?? user,
      createdAt: old?.createdAt ?? nowIso,
      updatedBy: user,
      updatedAt: nowIso,
      isDemo: old?.isDemo ?? false,
    );
    if (isEdit) {
      store.updateMixing(old!, rec);
    } else {
      store.addMixing(rec);
    }
    Navigator.pop(context, true);
  }

  // ───────────────────────── عناصر الحقول ─────────────────────────

  Widget _field(String key, String label, {bool number = false, String? hint, IconData? icon}) {
    return TextFormField(
      controller: c[key],
      keyboardType:
          number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(labelText: label, hintText: hint, prefixIcon: icon == null ? null : Icon(icon)),
    );
  }

  Widget _suggest(String key, String label, List<String> options, {IconData? icon}) {
    return Autocomplete<String>(
      textEditingController: c[key],
      optionsBuilder: (tv) {
        final q = tv.text.trim();
        if (q.isEmpty) return options.take(8);
        return options.where((o) => o.contains(q)).take(8);
      },
      fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
        return TextFormField(
          controller: controller,
          focusNode: focusNode,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: icon == null ? null : Icon(icon),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topRight,
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, maxWidth: 340),
              child: ListView.builder(
                padding: const EdgeInsets.all(8),
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (_, i) => ListTile(
                  dense: true,
                  leading: const Icon(Icons.history_rounded, size: 18),
                  title: Text(options.elementAt(i)),
                  onTap: () => onSelected(options.elementAt(i)),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _dateField(String key, String label) {
    return TextFormField(
      controller: c[key],
      decoration: InputDecoration(
        labelText: label,
        hintText: 'YYYY-MM-DD',
        prefixIcon: const Icon(Icons.calendar_month_rounded),
        suffixIcon: IconButton(
          icon: const Icon(Icons.today_rounded),
          tooltip: 'اختر من التقويم',
          onPressed: () => pickDateField(context, c[key]!),
        ),
      ),
    );
  }

  Widget _concentration(String key, String label, double value, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: c[key],
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: '$label %',
            prefixIcon: const Icon(Icons.percent_rounded),
          ),
          onChanged: (v) => onChanged(parseNum(v).clamp(0, 100).toDouble()),
        ),
        Slider(
          value: value.clamp(0, 100).toDouble(),
          divisions: 100,
          label: '${fmtNum(value)}%',
          onChanged: (v) {
            onChanged(v);
            c[key]!.text = fmtNum(v);
          },
        ),
      ],
    );
  }

  Widget _chipsRow(String label, List<String> options, String selected, ValueChanged<String> onTap) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6))),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final o in options)
              ChoiceChip(
                label: Text(o),
                selected: selected == o,
                onSelected: (_) => onTap(o),
              ),
          ],
        ),
      ],
    );
  }

  Widget _colorField(String key, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(key, label, icon: Icons.palette_rounded),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in _palette)
              InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => setState(() => c[key]!.text = p[0] as String),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: (p[1] as Color).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: val(key) == p[0]
                            ? (p[1] as Color)
                            : Colors.transparent,
                        width: 1.6),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: p[1] as Color,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1.4),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text('${p[0]}', style: const TextStyle(fontSize: 12)),
                  ]),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _rowWrap(List<Widget> children) {
    return LayoutBuilder(builder: (context, cons) {
      final w = cons.maxWidth;
      final cols = w >= 1000 ? 3 : (w >= 620 ? 2 : 1);
      final itemW = (w - 12 * (cols - 1)) / cols;
      return Wrap(
        spacing: 12,
        runSpacing: 14,
        children: children.map((ch) => SizedBox(width: itemW, child: ch)).toList(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = isEdit ? store.can('mixing.edit') : store.can('mixing.create');
    final tank = store.refById(tankId);
    final warehouseName = tank == null ? '' : store.refName(tank.ex('warehouseId'));
    final tanks = store.byKind(RefKind.tank);

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'تعديل عملية الخلط' : 'خلطة جديدة')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            if (!canEdit)
              const Card(
                color: Color(0xFFFFF3CD),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text('صلاحيتك لا تسمح بتعديل عمليات الخلط — العرض فقط.'),
                ),
              ),
            SectionCard(
              title: 'بيانات الطلب والمنتج',
              subtitle: 'الخطوة 1 من 4',
              icon: Icons.receipt_long_rounded,
              child: _rowWrap([
                _field('rnf', 'RNF', icon: Icons.tag_rounded),
                _field('patchNumber', 'PATCH NUMBER – رقم الدفعة', icon: Icons.numbers_rounded),
                _suggest('customer', 'العميل', _customerOptions, icon: Icons.person_rounded),
                _field('jobOrderCustomer', 'JOB ORDER CUSTOMER', icon: Icons.assignment_rounded),
                _suggest('item', 'الصنف', _itemOptions, icon: Icons.category_rounded),
                _suggest('oilName', 'اسم الزيت', _oilOptions, icon: Icons.opacity_rounded),
                _field('barcode', 'الباركود', icon: Icons.qr_code_scanner_rounded, hint: 'امسح أو أدخل الباركود'),
              ]),
            ),
            SectionCard(
              title: 'بيانات عملية التشغيل',
              subtitle: 'الخطوة 2 من 4',
              icon: Icons.factory_rounded,
              child: _rowWrap([
                _dateField('mixingDate', 'تاريخ الخلط'),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('اختر الخزان',
                        style: TextStyle(fontSize: 12, color: Colors.black54)),
                    const SizedBox(height: 6),
                    if (tanks.isEmpty)
                      const Text('لا توجد خزانات — أضفها من تبويب المخزون',
                          style: TextStyle(fontSize: 12, color: Colors.orange))
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final t in tanks)
                            ChoiceChip(
                              label: Text(t.code.isNotEmpty ? t.code : t.name),
                              selected: tankId == t.id,
                              onSelected: (_) => setState(() {
                                tankId = t.id;
                                c['tankNumber']!.text =
                                    t.code.isNotEmpty ? t.code : t.name;
                              }),
                            ),
                        ],
                      ),
                    const SizedBox(height: 8),
                    _field('tankNumber', 'رقم الخزان', icon: Icons.storage_rounded),
                  ],
                ),
                _field('mixedQuantity', 'الكمية المخلوطة', number: true, icon: Icons.local_drink_rounded),
                _chipsRow('وحدة الكمية', _units.contains(quantityUnit) ? _units : [quantityUnit, ..._units], quantityUnit,
                    (v) => setState(() => quantityUnit = v)),
                _dateField('operationStartDate', 'تاريخ بدء التشغيل'),
                if (warehouseName.isNotEmpty)
                  InputDecorator(
                    decoration: const InputDecoration(labelText: 'المستودع (من الخزان)'),
                    child: Text(warehouseName),
                  ),
              ]),
            ),
            SectionCard(
              title: 'تشغيلات المكونات BATCH',
              subtitle: 'الخطوة 3 من 4',
              icon: Icons.qr_code_2_rounded,
              color: AppColors.gold,
              child: _rowWrap([
                _batchField('ethanolBatch', 'ETHANOL – الكحول', AppColors.sky),
                _batchField('waterBatch', 'WATER – الماء', const Color(0xFF3A86FF)),
                _batchField('fragranceOilBatch', 'fragrance oil – زيت العطر', AppColors.emeraldBright),
                _batchField('colorBatch', 'color – اللون', AppColors.rose),
              ]),
            ),
            SectionCard(
              title: 'تفاصيل ومواصفات الخلطة',
              subtitle: 'الخطوة 4 من 4',
              icon: Icons.science_rounded,
              color: AppColors.violet,
              child: _rowWrap([
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field('glassSize', 'حجم الزجاج', icon: Icons.wine_bar_rounded, hint: 'مثال: 100 مل'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in _glassSizes)
                          ChoiceChip(
                            label: Text(s),
                            selected: val('glassSize') == s,
                            onSelected: (_) => setState(() => c['glassSize']!.text = s),
                          ),
                      ],
                    ),
                  ],
                ),
                _concentration('concentration', 'التركيز', conc, (v) => setState(() => conc = v)),
                _suggest('usedOil', 'الزيت المستخدم', _oilOptions, icon: Icons.opacity_rounded),
                _concentration('alcoholConcentration', 'تركيز الكحول', alcConc, (v) => setState(() => alcConc = v)),
                _field('usedAlcoholQuantity', 'كمية الكحول المستخدمة', number: true, icon: Icons.bubble_chart_rounded),
                _concentration('waterConcentration', 'تركيز الماء', watConc, (v) => setState(() => watConc = v)),
                _field('usedWaterQuantity', 'كمية الماء', number: true, icon: Icons.water_drop_rounded),
                _colorField('color', 'اللون'),
                _colorField('color2', 'اللون الثاني'),
              ]),
            ),
            SectionCard(
              title: 'الحالة',
              icon: Icons.verified_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      for (final s in kMixingStatuses)
                        ButtonSegment(
                            value: s,
                            label: Text(s == 'بانتظار الاعتماد' ? 'انتظار' : s)),
                    ],
                    selected: {status},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => setState(() => status = v.first),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'صرف المخزون لا يتم تلقائياً — يتم من «اعتماد الصرف» في سجل الخلط بالكميات الفعلية.',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
      bottomNavigationBar: canEdit
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton.icon(
                  onPressed: _save,
                  icon: const Icon(Icons.save_rounded),
                  label: Text(isEdit ? 'حفظ التعديلات' : 'حفظ عملية الخلط',
                      style: const TextStyle(fontSize: 16)),
                ),
              ),
            )
          : null,
    );
  }

  Widget _batchField(String key, String label, Color dot) {
    return TextFormField(
      controller: c[key],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(Icons.circle, color: dot, size: 14),
      ),
    );
  }
}
