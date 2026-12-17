/// أنواع البيانات المرجعية (شاشات البيانات الأساسية).
enum RefKind {
  warehouse,
  oil,
  customer,
  tank,
  item,
  color,
  supplier,
  material,
  unit,
  packaging,
}

extension RefKindX on RefKind {
  String get id => name;
  String get title {
    switch (this) {
      case RefKind.warehouse:
        return 'المستودعات';
      case RefKind.oil:
        return 'الزيوت والعطور';
      case RefKind.customer:
        return 'العملاء';
      case RefKind.tank:
        return 'الخزانات';
      case RefKind.item:
        return 'الأصناف والمنتجات';
      case RefKind.color:
        return 'الألوان';
      case RefKind.supplier:
        return 'الموردون';
      case RefKind.material:
        return 'المواد';
      case RefKind.unit:
        return 'وحدات القياس';
      case RefKind.packaging:
        return 'أنواع العبوات وأحجام الزجاجات';
    }
  }

  String get singular {
    switch (this) {
      case RefKind.warehouse:
        return 'مستودع';
      case RefKind.oil:
        return 'زيت / عطر';
      case RefKind.customer:
        return 'عميل';
      case RefKind.tank:
        return 'خزان';
      case RefKind.item:
        return 'صنف / منتج';
      case RefKind.color:
        return 'لون';
      case RefKind.supplier:
        return 'مورد';
      case RefKind.material:
        return 'مادة';
      case RefKind.unit:
        return 'وحدة قياس';
      case RefKind.packaging:
        return 'عبوة';
    }
  }
}

RefKind refKindFromId(String id) {
  for (final k in RefKind.values) {
    if (k.id == id) return k;
  }
  return RefKind.material;
}

/// سجل بيانات مرجعية واحد.
/// الحقول المشتركة مكتوبة صراحة، والحقول الخاصة بكل نوع في [extra]
/// (مثل: سعة الخزان، مستودع الخزان، بيانات تواصل العميل...).
class RefEntity {
  RefEntity({
    required this.id,
    required this.kind,
    this.name = '',
    this.code = '',
    this.barcode = '',
    this.type = '',
    this.unit = '',
    this.defaultConcentration = 0,
    this.isActive = true,
    this.isDemo = false,
    Map<String, String>? extra,
  }) : extra = extra ?? <String, String>{};

  final String id;
  final RefKind kind;
  String name;
  String code;
  String barcode;
  String type;
  String unit;
  double defaultConcentration;
  bool isActive;
  bool isDemo;
  final Map<String, String> extra;

  String ex(String key) => extra[key] ?? '';
  void setEx(String key, String value) => extra[key] = value;

  double exNum(String key) => double.tryParse(extra[key] ?? '') ?? 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.id,
        'name': name,
        'code': code,
        'barcode': barcode,
        'type': type,
        'unit': unit,
        'defaultConcentration': defaultConcentration,
        'isActive': isActive,
        'isDemo': isDemo,
        'extra': extra,
      };

  factory RefEntity.fromJson(Map<String, dynamic> j) => RefEntity(
        id: j['id']?.toString() ?? '',
        kind: refKindFromId(j['kind']?.toString() ?? ''),
        name: j['name']?.toString() ?? '',
        code: j['code']?.toString() ?? '',
        barcode: j['barcode']?.toString() ?? '',
        type: j['type']?.toString() ?? '',
        unit: j['unit']?.toString() ?? '',
        defaultConcentration: (j['defaultConcentration'] as num?)?.toDouble() ?? 0,
        isActive: j['isActive'] != false,
        isDemo: j['isDemo'] == true,
        extra: (j['extra'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
            ) ??
            <String, String>{},
      );

  RefEntity copy() => RefEntity.fromJson(toJson());
}

/// مستخدم النظام وصلاحيته (الاسم الدقيق للدور كما في المواصفات).
class AppUser {
  AppUser({
    required this.id,
    this.name = '',
    this.username = '',
    this.password = '',
    this.role = 'مدخل البيانات',
    this.isActive = true,
    this.isDemo = false,
  });

  final String id;
  String name;
  String username;
  String password;
  String role;
  bool isActive;
  bool isDemo;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'username': username,
        'password': password,
        'role': role,
        'isActive': isActive,
        'isDemo': isDemo,
      };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        username: j['username']?.toString() ?? '',
        password: j['password']?.toString() ?? '',
        role: j['role']?.toString() ?? 'مدخل البيانات',
        isActive: j['isActive'] != false,
        isDemo: j['isDemo'] == true,
      );

  AppUser copy() => AppUser.fromJson(toJson());
}
