import '../../core/utils.dart';
import '../../data/model/master_data.dart';

/// تعريف حقول شاشة كل نوع من البيانات المرجعية.
/// [key] يطابق خاصية في RefEntity، أو مفتاحاً داخل extra إن بدأ بـ extra.
class MasterFieldDef {
  const MasterFieldDef(
    this.key,
    this.label, {
    this.kind = FieldKind.text,
    this.required = false,
    this.refKind,
    this.options = const [],
  });
  final String key;
  final String label;
  final FieldKind kind;
  final bool required;
  final RefKind? refKind;
  final List<String> options;
}

enum FieldKind { text, number, dropdownRef, dropdownOptions }

List<MasterFieldDef> fieldsFor(RefKind kind) {
  switch (kind) {
    case RefKind.warehouse:
      return const [
        MasterFieldDef('name', 'اسم المستودع', required: true),
        MasterFieldDef('code', 'الكود', required: true),
        MasterFieldDef('extra.location', 'الموقع'),
      ];
    case RefKind.oil:
      return const [
        MasterFieldDef('name', 'اسم الزيت', required: true),
        MasterFieldDef('code', 'الكود'),
        MasterFieldDef('barcode', 'الباركود'),
        MasterFieldDef('type', 'النوع'),
        MasterFieldDef('defaultConcentration', 'التركيز الافتراضي %', kind: FieldKind.number),
        MasterFieldDef('unit', 'وحدة القياس', kind: FieldKind.dropdownRef, refKind: RefKind.unit),
        MasterFieldDef('extra.openingBalance', 'الرصيد الافتتاحي', kind: FieldKind.number),
        MasterFieldDef('extra.minStock', 'الحد الأدنى للتنبيه', kind: FieldKind.number),
      ];
    case RefKind.customer:
      return const [
        MasterFieldDef('name', 'اسم العميل', required: true),
        MasterFieldDef('code', 'الكود'),
        MasterFieldDef('extra.phone', 'رقم الهاتف / التواصل'),
        MasterFieldDef('extra.email', 'البريد الإلكتروني'),
        MasterFieldDef('extra.address', 'العنوان'),
        MasterFieldDef('extra.contactPerson', 'شخص التواصل'),
      ];
    case RefKind.tank:
      return const [
        MasterFieldDef('name', 'اسم الخزان', required: true),
        MasterFieldDef('code', 'رقم الخزان', required: true),
        MasterFieldDef('extra.capacity', 'السعة', kind: FieldKind.number, required: true),
        MasterFieldDef('unit', 'وحدة السعة', kind: FieldKind.dropdownRef, refKind: RefKind.unit),
        MasterFieldDef('extra.warehouseId', 'المستودع التابع له', kind: FieldKind.dropdownRef, refKind: RefKind.warehouse),
      ];
    case RefKind.item:
      return const [
        MasterFieldDef('name', 'اسم الصنف / المنتج', required: true),
        MasterFieldDef('code', 'الكود'),
        MasterFieldDef('barcode', 'الباركود'),
        MasterFieldDef('type', 'النوع / التصنيف'),
        MasterFieldDef('extra.packaging', 'حجم العبوة'),
      ];
    case RefKind.color:
      return const [
        MasterFieldDef('name', 'اسم اللون', required: true),
        MasterFieldDef('code', 'الكود'),
      ];
    case RefKind.supplier:
      return const [
        MasterFieldDef('name', 'اسم المورد', required: true),
        MasterFieldDef('code', 'الكود'),
        MasterFieldDef('extra.phone', 'رقم الهاتف / التواصل'),
        MasterFieldDef('extra.email', 'البريد الإلكتروني'),
        MasterFieldDef('extra.address', 'العنوان'),
        MasterFieldDef('extra.contactPerson', 'شخص التواصل'),
      ];
    case RefKind.material:
      return [
        const MasterFieldDef('name', 'اسم المادة', required: true),
        const MasterFieldDef('code', 'الكود'),
        MasterFieldDef('type', 'نوع المادة', kind: FieldKind.dropdownOptions, options: kMaterialTypes),
        const MasterFieldDef('unit', 'وحدة القياس', kind: FieldKind.dropdownRef, refKind: RefKind.unit),
        const MasterFieldDef('extra.openingBalance', 'الرصيد الافتتاحي', kind: FieldKind.number),
        const MasterFieldDef('extra.minStock', 'الحد الأدنى للتنبيه', kind: FieldKind.number),
      ];
    case RefKind.unit:
      return const [
        MasterFieldDef('name', 'اسم الوحدة', required: true),
        MasterFieldDef('code', 'الرمز (Code)'),
        MasterFieldDef('extra.symbol', 'الرمز المختصر'),
      ];
    case RefKind.packaging:
      return const [
        MasterFieldDef('name', 'نوع العبوة / الزجاجة', required: true),
        MasterFieldDef('code', 'الكود'),
        MasterFieldDef('extra.size', 'الحجم'),
        MasterFieldDef('unit', 'وحدة الحجم', kind: FieldKind.dropdownRef, refKind: RefKind.unit),
      ];
  }
}

/// سطر تفصيلي مختصر يظهر تحت اسم السجل في القوائم.
String subtitleFor(RefEntity e) {
  final parts = <String>[];
  void add(String s) {
    if (s.trim().isNotEmpty) parts.add(s.trim());
  }

  switch (e.kind) {
    case RefKind.warehouse:
      add(e.ex('location'));
      break;
    case RefKind.oil:
      if (e.type.isNotEmpty) add(e.type);
      if (e.defaultConcentration > 0) add('تركيز افتراضي ${fmtNum(e.defaultConcentration)}%');
      if (e.unit.isNotEmpty) add(e.unit);
      break;
    case RefKind.customer:
    case RefKind.supplier:
      add(e.ex('phone'));
      add(e.ex('contactPerson'));
      break;
    case RefKind.tank:
      if (e.exNum('capacity') > 0) add('السعة ${fmtNum(e.exNum('capacity'))} ${e.unit}');
      break;
    case RefKind.item:
      add(e.type);
      if (e.ex('packaging').isNotEmpty) add(e.ex('packaging'));
      break;
    case RefKind.material:
      add(e.type);
      add(e.unit);
      break;
    case RefKind.packaging:
      add(e.ex('size'));
      add(e.unit);
      break;
    default:
      break;
  }
  if (e.code.isNotEmpty) parts.insert(0, e.code);
  return parts.join(' • ');
}
