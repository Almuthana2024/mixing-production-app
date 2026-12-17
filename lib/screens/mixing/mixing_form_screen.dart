import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../data/model/mixing.dart';
import '../../widgets/common_widgets.dart';

/// شاشة تسجيل / تعديل عملية خلط.
/// تحتوي الحقول الـ24 الأصلية بالترتيب نفسه، والقوائم المنسدلة مرتبطة
/// بالبيانات المرجعية المسجلة مسبقاً مع إبقاء النص المسجل تاريخياً.
class MixingFormScreen extends StatefulWidget {
  const MixingFormScreen({super.key, required this.store, this.existing});
  final AppStore store;
  final MixingRecord? existing;

  @override
  State<MixingFormScreen> createState() => _MixingFormScreenState();
}

class _MixingFormScreenState extends State<MixingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> c = {};
  String customerId = '';
  String itemId = '';
  String oilId = '';
  String tankId = '';
  String usedOilId = '';
  String colorId = '';
  String color2Id = '';
  String quantityUnit = 'لتر';
  String status = 'مسودة';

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

    quantityUnit = e?.quantityUnit.isNotEmpty == true ? e!.quantityUnit : (store.settings['defaultUnit'] ?? 'لتر');
    status = e?.status ?? 'مسودة';

    customerId = _matchId(e?.customerId ?? '', e?.customer ?? '', RefKind.customer);
    itemId = _matchId(e?.itemId ?? '', e?.item ?? '', RefKind.item);
    oilId = _matchId(e?.oilId ?? '', e?.oilName ?? '', RefKind.oil);
    usedOilId = _matchId(e?.usedOilId ?? '', e?.usedOil ?? '', RefKind.oil);
    colorId = _matchId(e?.colorId ?? '', e?.color ?? '', RefKind.color);
    color2Id = _matchId(e?.color2Id ?? '', e?.color2 ?? '', RefKind.color);
    tankId = _matchTank(e);
  }

  String _matchId(String id, String text, RefKind kind) {
    if (id.isNotEmpty && store.refById(id) != null) return id;
    for (final x in store.byKind(kind, activeOnly: false)) {
      if (x.name == text) return x.id;
    }
    return '';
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

  String _snapshot(String controllerKey, String id) {
    final txt = val(controllerKey);
    if (txt.isNotEmpty) return txt;
    return store.refName(id);
  }

  String _linkId(String controllerKey, String id) {
    final txt = val(controllerKey);
    final name = store.refName(id);
    if (name.isEmpty) return '';
    if (txt.isEmpty || txt == name) return id;
    // نص حر مختلف عن القائمة: يُحفظ كنص تاريخي دون ربط.
    return '';
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    if (val('rnf').isEmpty && val('patchNumber').isEmpty) {
      _msg('أدخل على الأقل RNF أو رقم الدفعة PATCH NUMBER');
      return;
    }
    if (store.mixingRefExists(val('rnf'), val('patchNumber'), widget.existing?.id ?? '')) {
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
    final rec = MixingRecord(
      id: old?.id ?? newId(),
      rnf: val('rnf'),
      patchNumber: val('patchNumber'),
      customer: _snapshot('customer', customerId),
      jobOrderCustomer: val('jobOrderCustomer'),
      item: _snapshot('item', itemId),
      oilName: _snapshot('oilName', oilId),
      barcode: val('barcode'),
      mixingDate: val('mixingDate'),
      tankNumber: _snapshot('tankNumber', tankId),
      mixedQuantity: numVal('mixedQuantity'),
      operationStartDate: val('operationStartDate'),
      ethanolBatch: val('ethanolBatch'),
      waterBatch: val('waterBatch'),
      fragranceOilBatch: val('fragranceOilBatch'),
      colorBatch: val('colorBatch'),
      glassSize: val('glassSize'),
      concentration: numVal('concentration'),
      usedOil: _snapshot('usedOil', usedOilId),
      alcoholConcentration: numVal('alcoholConcentration'),
      usedAlcoholQuantity: numVal('usedAlcoholQuantity'),
      waterConcentration: numVal('waterConcentration'),
      usedWaterQuantity: numVal('usedWaterQuantity'),
      color: _snapshot('color', colorId),
      color2: _snapshot('color2', color2Id),
      customerId: _linkId('customer', customerId),
      itemId: _linkId('item', itemId),
      oilId: _linkId('oilName', oilId),
      tankId: tank == null
          ? ''
          : (val('tankNumber').isEmpty ||
                  val('tankNumber') == _tankLabel(tank) ||
                  val('tankNumber') == tank.name ||
                  val('tankNumber') == tank.code
              ? tank.id
              : ''),
      warehouseId: tank?.ex('warehouseId') ?? old?.warehouseId ?? '',
      usedOilId: _linkId('usedOil', usedOilId),
      colorId: _linkId('color', colorId),
      color2Id: _linkId('color2', color2Id),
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

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  String _tankLabel(RefEntity t) => t.code.isNotEmpty ? t.code : t.name;

  Widget _linked({
    required String label,
    required String id,
    required List<RefEntity> items,
    required String controllerKey,
    required ValueChanged<String> onDropdown,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RefDropdown(label: label, valueId: id, items: items, onChanged: onDropdown),
        const SizedBox(height: 6),
        TextFormField(
          controller: c[controllerKey],
          decoration: InputDecoration(labelText: '$label – النص المسجل'),
        ),
      ],
    );
  }

  Widget _field(String key, String label, {bool number = false, String? hint}) {
    return TextFormField(
      controller: c[key],
      keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }

  Widget _dateField(String key, String label) {
    return TextFormField(
      controller: c[key],
      decoration: InputDecoration(
        labelText: label,
        hintText: 'YYYY-MM-DD',
        suffixIcon: IconButton(
          icon: const Icon(Icons.calendar_month_outlined),
          onPressed: () => pickDateField(context, c[key]!),
        ),
      ),
    );
  }

  Widget _rowWrap(List<Widget> children) {
    return LayoutBuilder(builder: (context, cons) {
      final w = cons.maxWidth;
      final cols = w >= 1000 ? 3 : (w >= 620 ? 2 : 1);
      final itemW = (w - 12 * (cols - 1)) / cols;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: children.map((ch) => SizedBox(width: itemW, child: ch)).toList(),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = isEdit ? store.can('mixing.edit') : store.can('mixing.create');
    final tank = store.refById(tankId);
    final warehouseName = tank == null ? '' : store.refName(tank.ex('warehouseId'));
    final units = store.byKind(RefKind.unit).map((e) => e.name).toList();
    if (!units.contains(quantityUnit)) units.insert(0, quantityUnit);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'تعديل عملية خلط' : 'تسجيل عملية خلط جديدة'),
        actions: [
          if (widget.existing?.isDemo == true)
            const Chip(label: Text('تجريبي'), backgroundColor: Colors.amber),
          const SizedBox(width: 8),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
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
              icon: Icons.receipt_long_outlined,
              child: _rowWrap([
                _field('rnf', 'RNF'),
                _field('patchNumber', 'PATCH NUMBER – رقم الدفعة'),
                _linked(
                  label: 'CUSTOMER – العميل',
                  id: customerId,
                  items: store.byKind(RefKind.customer),
                  controllerKey: 'customer',
                  onDropdown: (v) => setState(() {
                    customerId = v;
                    c['customer']!.text = store.refName(v);
                  }),
                ),
                _field('jobOrderCustomer', 'JOB ORDER CUSTOMER'),
                _linked(
                  label: 'الصنف',
                  id: itemId,
                  items: store.byKind(RefKind.item),
                  controllerKey: 'item',
                  onDropdown: (v) => setState(() {
                    itemId = v;
                    c['item']!.text = store.refName(v);
                    final it = store.refById(v);
                    if (it != null && it.barcode.isNotEmpty && val('barcode').isEmpty) {
                      c['barcode']!.text = it.barcode;
                    }
                  }),
                ),
                _linked(
                  label: 'اسم الزيت',
                  id: oilId,
                  items: store.byKind(RefKind.oil),
                  controllerKey: 'oilName',
                  onDropdown: (v) => setState(() {
                    oilId = v;
                    c['oilName']!.text = store.refName(v);
                  }),
                ),
                _field('barcode', 'الباركود', hint: 'امسح أو أدخل الباركود'),
              ]),
            ),
            SectionCard(
              title: 'بيانات عملية الخلط',
              icon: Icons.factory_outlined,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _rowWrap([
                  _dateField('mixingDate', 'تاريخ الخلط'),
                  _linked(
                    label: 'رقم الخزان',
                    id: tankId,
                    items: store.byKind(RefKind.tank),
                    controllerKey: 'tankNumber',
                    onDropdown: (v) => setState(() {
                      tankId = v;
                      final t = store.refById(v);
                      c['tankNumber']!.text = t == null ? '' : _tankLabel(t);
                    }),
                  ),
                  _field('mixedQuantity', 'الكمية المخلوطة', number: true),
                  StringDropdown(
                    label: 'وحدة الكمية',
                    value: quantityUnit,
                    options: units,
                    onChanged: (v) => setState(() => quantityUnit = v),
                  ),
                  _dateField('operationStartDate', 'تاريخ بدء التشغيل'),
                  if (warehouseName.isNotEmpty)
                    InputDecorator(
                      decoration: const InputDecoration(labelText: 'المستودع (من الخزان)'),
                      child: Text(warehouseName),
                    ),
                ]),
              ]),
            ),
            SectionCard(
              title: 'بيانات BACH ومكوناته',
              icon: Icons.qr_code_2_outlined,
              child: _rowWrap([
                _field('ethanolBatch', 'ETHANOL – الكحول (BATCH)'),
                _field('waterBatch', 'WATER – الماء (BATCH)'),
                _field('fragranceOilBatch', 'fragrance oil – زيت العطر (BATCH)'),
                _field('colorBatch', 'color – اللون (BATCH)'),
              ]),
            ),
            SectionCard(
              title: 'تفاصيل ومواصفات الخلطة',
              icon: Icons.science_outlined,
              child: _rowWrap([
                _field('glassSize', 'حجم الزجاج', hint: 'مثال: 100 مل'),
                _field('concentration', 'التركيز', number: true),
                _linked(
                  label: 'الزيت المستخدم',
                  id: usedOilId,
                  items: store.byKind(RefKind.oil),
                  controllerKey: 'usedOil',
                  onDropdown: (v) => setState(() {
                    usedOilId = v;
                    c['usedOil']!.text = store.refName(v);
                  }),
                ),
                _field('alcoholConcentration', 'تركيز الكحول', number: true),
                _field('usedAlcoholQuantity', 'كمية الكحول المستخدمة', number: true),
                _field('waterConcentration', 'تركيز الماء', number: true),
                _field('usedWaterQuantity', 'كمية الماء', number: true),
                _linked(
                  label: 'اللون',
                  id: colorId,
                  items: store.byKind(RefKind.color),
                  controllerKey: 'color',
                  onDropdown: (v) => setState(() {
                    colorId = v;
                    c['color']!.text = store.refName(v);
                  }),
                ),
                _linked(
                  label: 'اللون الثاني',
                  id: color2Id,
                  items: store.byKind(RefKind.color),
                  controllerKey: 'color2',
                  onDropdown: (v) => setState(() {
                    color2Id = v;
                    c['color2']!.text = store.refName(v);
                  }),
                ),
              ]),
            ),
            SectionCard(
              title: 'الحالة والاعتماد',
              icon: Icons.verified_outlined,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                StringDropdown(
                  label: 'حالة العملية',
                  value: status,
                  options: kMixingStatuses,
                  allowEmpty: false,
                  onChanged: (v) => setState(() => status = v),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.existing?.stockIssued == true
                      ? 'تم اعتماد صرف هذه العملية وتوليد حركات مخزون مرتبطة بها.'
                      : 'صرف المخزون لا يتم تلقائياً من هذه الشاشة؛ يتم من «اعتماد الصرف» في سجل الخلط بالكميات الفعلية التي يدخلها المسئول.',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
                if (isEdit)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'أنشئت بواسطة ${widget.existing!.createdBy} • آخر تعديل بواسطة ${widget.existing!.updatedBy}',
                      style: const TextStyle(fontSize: 12, color: Colors.black38),
                    ),
                  ),
              ]),
            ),
            if (canEdit)
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: Text(isEdit ? 'حفظ التعديلات' : 'حفظ عملية الخلط'),
              ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
