import '../../core/utils.dart';

/// سجل عملية خلط واحد — مطابق حرفياً لأعمدة «سجل الخلط» الأصلي (24 حقلاً).
///
/// ترتيب الحقول هنا هو ترتيب السجل الأصلي نفسه، والحقلان الأخيران
/// (`color` و`color2`) عمودا «اللون» كما يظهران في الأصل، دون حذف أو دمج.
///
/// حقول الربط والاعتماد (المعرّفات، الحالة، كميات الصرف الفعلية)
/// حقول نظام لا تغيّر معنى أي حقل أصلي: كميات الصرف لا تُشتق
/// تلقائياً من التركيزات، بل يدخلها المسئول عند اعتماد الصرف.
class MixingRecord {
  MixingRecord({
    required this.id,
    this.rnf = '',
    this.patchNumber = '',
    this.customer = '',
    this.jobOrderCustomer = '',
    this.item = '',
    this.oilName = '',
    this.barcode = '',
    this.mixingDate = '',
    this.tankNumber = '',
    this.mixedQuantity = 0,
    this.operationStartDate = '',
    this.ethanolBatch = '',
    this.waterBatch = '',
    this.fragranceOilBatch = '',
    this.colorBatch = '',
    this.glassSize = '',
    this.concentration = 0,
    this.usedOil = '',
    this.alcoholConcentration = 0,
    this.usedAlcoholQuantity = 0,
    this.waterConcentration = 0,
    this.usedWaterQuantity = 0,
    this.color = '',
    this.color2 = '',
    this.customerId = '',
    this.itemId = '',
    this.oilId = '',
    this.tankId = '',
    this.warehouseId = '',
    this.usedOilId = '',
    this.colorId = '',
    this.color2Id = '',
    this.quantityUnit = '',
    this.status = 'مسودة',
    this.stockIssued = false,
    this.issuedOilQuantity = 0,
    this.issuedAlcoholQuantity = 0,
    this.issuedWaterQuantity = 0,
    this.issuedColorQuantity = 0,
    this.issuedBy = '',
    this.issuedAt = '',
    this.createdBy = '',
    this.createdAt = '',
    this.updatedBy = '',
    this.updatedAt = '',
    this.isDemo = false,
  });

  final String id;

  // ── بيانات الطلب والمنتج (1–7) ──────────────────────────────
  String rnf; // 1 RNF
  String patchNumber; // 2 PATCH NUMBER – رقم الدفعة
  String customer; // 3 CUSTOMER – العميل
  String jobOrderCustomer; // 4 JOB ORDER CUSTOMER
  String item; // 5 الصنف
  String oilName; // 6 اسم الزيت
  String barcode; // 7 الباركود

  // ── بيانات عملية الخلط (8–11) ───────────────────────────────
  String mixingDate; // 8 تاريخ الخلط
  String tankNumber; // 9 رقم الخزان
  double mixedQuantity; // 10 الكمية المخلوطة
  String operationStartDate; // 11 تاريخ بدء التشغيل

  // ── بيانات BACH ومكوناته (12–15) ────────────────────────────
  String ethanolBatch; // 12 ETHANOL – الكحول
  String waterBatch; // 13 WATER – الماء
  String fragranceOilBatch; // 14 fragrance oil – زيت العطر
  String colorBatch; // 15 color – اللون

  // ── تفاصيل ومواصفات الخلطة (16–24) ──────────────────────────
  String glassSize; // 16 حجم الزجاج
  double concentration; // 17 التركيز
  String usedOil; // 18 الزيت المستخدم
  double alcoholConcentration; // 19 تركيز الكحول
  double usedAlcoholQuantity; // 20 كمية الكحول المستخدمة
  double waterConcentration; // 21 تركيز الماء
  double usedWaterQuantity; // 22 كمية الماء
  String color; // 23 اللون
  String color2; // 24 اللون (الثاني، كما في السجل الأصلي)

  // ── ربط بالبيانات المرجعية (حقول نظام) ─────────────────────
  String customerId;
  String itemId;
  String oilId;
  String tankId; String warehouseId; // المستودع مشتق من الخزان
  String usedOilId;
  String colorId;
  String color2Id;
  String quantityUnit;

  // ── اعتماد الصرف والتدقيق (حقول نظام) ──────────────────────
  String status; // مسودة / بانتظار الاعتماد / معتمدة / ملغاة
  bool stockIssued; // هل تم اعتماد الصرف وتوليد حركات المخزون
  double issuedOilQuantity;
  double issuedAlcoholQuantity;
  double issuedWaterQuantity;
  double issuedColorQuantity;
  String issuedBy;
  String issuedAt;
  String createdBy;
  String createdAt;
  String updatedBy;
  String updatedAt;
  bool isDemo;

  /// عناوين أعمدة السجل الأصلي بالترتيب، لاستخدامها في الطباعة والتصدير.
  static const List<String> columnLabels = [
    'RNF',
    'PATCH NUMBER',
    'CUSTOMER – العميل',
    'JOB ORDER CUSTOMER',
    'الصنف',
    'اسم الزيت',
    'الباركود',
    'تاريخ الخلط',
    'رقم الخزان',
    'الكمية المخلوطة',
    'تاريخ بدء التشغيل',
    'ETHANOL – الكحول',
    'WATER – الماء',
    'fragrance oil – زيت العطر',
    'color – اللون',
    'حجم الزجاج',
    'التركيز',
    'الزيت المستخدم',
    'تركيز الكحول',
    'كمية الكحول المستخدمة',
    'تركيز الماء',
    'كمية الماء',
    'اللون',
    'اللون',
  ];

  List<Object?> toRow() => [
        rnf,
        patchNumber,
        customer,
        jobOrderCustomer,
        item,
        oilName,
        barcode,
        mixingDate,
        tankNumber,
        mixedQuantity == 0 ? '' : fmtNum(mixedQuantity),
        operationStartDate,
        ethanolBatch,
        waterBatch,
        fragranceOilBatch,
        colorBatch,
        glassSize,
        concentration == 0 ? '' : fmtNum(concentration),
        usedOil,
        alcoholConcentration == 0 ? '' : fmtNum(alcoholConcentration),
        usedAlcoholQuantity == 0 ? '' : fmtNum(usedAlcoholQuantity),
        waterConcentration == 0 ? '' : fmtNum(waterConcentration),
        usedWaterQuantity == 0 ? '' : fmtNum(usedWaterQuantity),
        color,
        color2,
      ];

  Map<String, String> toFieldMap() => {
        'RNF': rnf,
        'PATCH NUMBER': patchNumber,
        'العميل': customer,
        'JOB ORDER CUSTOMER': jobOrderCustomer,
        'الصنف': item,
        'اسم الزيت': oilName,
        'الباركود': barcode,
        'تاريخ الخلط': mixingDate,
        'رقم الخزان': tankNumber,
        'الكمية المخلوطة': fmtNum(mixedQuantity),
        'تاريخ بدء التشغيل': operationStartDate,
        'ETHANOL': ethanolBatch,
        'WATER': waterBatch,
        'fragrance oil': fragranceOilBatch,
        'color': colorBatch,
        'حجم الزجاج': glassSize,
        'التركيز': fmtNum(concentration),
        'الزيت المستخدم': usedOil,
        'تركيز الكحول': fmtNum(alcoholConcentration),
        'كمية الكحول المستخدمة': fmtNum(usedAlcoholQuantity),
        'تركيز الماء': fmtNum(waterConcentration),
        'كمية الماء': fmtNum(usedWaterQuantity),
        'اللون': color,
        'اللون الثاني': color2,
      };

  MixingRecord copy() => MixingRecord.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'id': id,
        'rnf': rnf,
        'patchNumber': patchNumber,
        'customer': customer,
        'jobOrderCustomer': jobOrderCustomer,
        'item': item,
        'oilName': oilName,
        'barcode': barcode,
        'mixingDate': mixingDate,
        'tankNumber': tankNumber,
        'mixedQuantity': mixedQuantity,
        'operationStartDate': operationStartDate,
        'ethanolBatch': ethanolBatch,
        'waterBatch': waterBatch,
        'fragranceOilBatch': fragranceOilBatch,
        'colorBatch': colorBatch,
        'glassSize': glassSize,
        'concentration': concentration,
        'usedOil': usedOil,
        'alcoholConcentration': alcoholConcentration,
        'usedAlcoholQuantity': usedAlcoholQuantity,
        'waterConcentration': waterConcentration,
        'usedWaterQuantity': usedWaterQuantity,
        'color': color,
        'color2': color2,
        'customerId': customerId,
        'itemId': itemId,
        'oilId': oilId,
        'tankId': tankId,
        'warehouseId': warehouseId,
        'usedOilId': usedOilId,
        'colorId': colorId,
        'color2Id': color2Id,
        'quantityUnit': quantityUnit,
        'status': status,
        'stockIssued': stockIssued,
        'issuedOilQuantity': issuedOilQuantity,
        'issuedAlcoholQuantity': issuedAlcoholQuantity,
        'issuedWaterQuantity': issuedWaterQuantity,
        'issuedColorQuantity': issuedColorQuantity,
        'issuedBy': issuedBy,
        'issuedAt': issuedAt,
        'createdBy': createdBy,
        'createdAt': createdAt,
        'updatedBy': updatedBy,
        'updatedAt': updatedAt,
        'isDemo': isDemo,
      };

  factory MixingRecord.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k]?.toString() ?? '';
    double n(String k) => (j[k] as num?)?.toDouble() ?? parseNum(j[k]);
    return MixingRecord(
      id: s('id'),
      rnf: s('rnf'),
      patchNumber: s('patchNumber'),
      customer: s('customer'),
      jobOrderCustomer: s('jobOrderCustomer'),
      item: s('item'),
      oilName: s('oilName'),
      barcode: s('barcode'),
      mixingDate: s('mixingDate'),
      tankNumber: s('tankNumber'),
      mixedQuantity: n('mixedQuantity'),
      operationStartDate: s('operationStartDate'),
      ethanolBatch: s('ethanolBatch'),
      waterBatch: s('waterBatch'),
      fragranceOilBatch: s('fragranceOilBatch'),
      colorBatch: s('colorBatch'),
      glassSize: s('glassSize'),
      concentration: n('concentration'),
      usedOil: s('usedOil'),
      alcoholConcentration: n('alcoholConcentration'),
      usedAlcoholQuantity: n('usedAlcoholQuantity'),
      waterConcentration: n('waterConcentration'),
      usedWaterQuantity: n('usedWaterQuantity'),
      color: s('color'),
      color2: s('color2'),
      customerId: s('customerId'),
      itemId: s('itemId'),
      oilId: s('oilId'),
      tankId: s('tankId'),
      warehouseId: s('warehouseId'),
      usedOilId: s('usedOilId'),
      colorId: s('colorId'),
      color2Id: s('color2Id'),
      quantityUnit: s('quantityUnit'),
      status: s('status').isEmpty ? 'مسودة' : s('status'),
      stockIssued: j['stockIssued'] == true,
      issuedOilQuantity: n('issuedOilQuantity'),
      issuedAlcoholQuantity: n('issuedAlcoholQuantity'),
      issuedWaterQuantity: n('issuedWaterQuantity'),
      issuedColorQuantity: n('issuedColorQuantity'),
      issuedBy: s('issuedBy'),
      issuedAt: s('issuedAt'),
      createdBy: s('createdBy'),
      createdAt: s('createdAt'),
      updatedBy: s('updatedBy'),
      updatedAt: s('updatedAt'),
      isDemo: j['isDemo'] == true,
    );
  }
}

/// حركة مخزون (استلام/صرف). لا تُولَّد من الخلط تلقائياً،
/// بل عند اعتماد الصرف صراحة أو بإدخال يدوي من شاشة المخزون.
class StockMovement {
  StockMovement({
    required this.id,
    this.date = '',
    this.refKind = 'material', // oil | material
    this.refId = '',
    this.refName = '',
    this.type = 'صرف', // إضافة | صرف
    this.quantity = 0,
    this.unit = '',
    this.batch = '',
    this.reason = '',
    this.mixingId = '',
    this.mixingRef = '',
    this.userName = '',
    this.isDemo = false,
  });

  final String id;
  String date;
  String refKind;
  String refId;
  String refName;
  String type;
  double quantity;
  String unit;
  String batch;
  String reason;
  String mixingId;
  String mixingRef;
  String userName;
  bool isDemo;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date,
        'refKind': refKind,
        'refId': refId,
        'refName': refName,
        'type': type,
        'quantity': quantity,
        'unit': unit,
        'batch': batch,
        'reason': reason,
        'mixingId': mixingId,
        'mixingRef': mixingRef,
        'userName': userName,
        'isDemo': isDemo,
      };

  factory StockMovement.fromJson(Map<String, dynamic> j) => StockMovement(
        id: j['id']?.toString() ?? '',
        date: j['date']?.toString() ?? '',
        refKind: j['refKind']?.toString() ?? 'material',
        refId: j['refId']?.toString() ?? '',
        refName: j['refName']?.toString() ?? '',
        type: j['type']?.toString() ?? 'صرف',
        quantity: (j['quantity'] as num?)?.toDouble() ?? parseNum(j['quantity']),
        unit: j['unit']?.toString() ?? '',
        batch: j['batch']?.toString() ?? '',
        reason: j['reason']?.toString() ?? '',
        mixingId: j['mixingId']?.toString() ?? '',
        mixingRef: j['mixingRef']?.toString() ?? '',
        userName: j['userName']?.toString() ?? '',
        isDemo: j['isDemo'] == true,
      );
}

/// سطر في سجل التدقيق (إضافة/تعديل/حذف/اعتماد).
class AuditEntry {
  AuditEntry({
    required this.id,
    this.at = '',
    this.userName = '',
    this.userRole = '',
    this.action = '',
    this.entity = '',
    this.entityRef = '',
    this.details = '',
  });

  final String id;
  String at;
  String userName;
  String userRole;
  String action;
  String entity;
  String entityRef;
  String details;

  Map<String, dynamic> toJson() => {
        'id': id,
        'at': at,
        'userName': userName,
        'userRole': userRole,
        'action': action,
        'entity': entity,
        'entityRef': entityRef,
        'details': details,
      };

  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
        id: j['id']?.toString() ?? '',
        at: j['at']?.toString() ?? '',
        userName: j['userName']?.toString() ?? '',
        userRole: j['userRole']?.toString() ?? '',
        action: j['action']?.toString() ?? '',
        entity: j['entity']?.toString() ?? '',
        entityRef: j['entityRef']?.toString() ?? '',
        details: j['details']?.toString() ?? '',
      );
}
