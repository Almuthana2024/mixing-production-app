import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/utils.dart';
import 'model/master_data.dart';
import 'model/mixing.dart';
import 'storage_service.dart';

class IssueLine {
  IssueLine({
    this.component = '',
    this.refKind = 'material',
    this.refId = '',
    this.refName = '',
    this.quantity = 0,
    this.unit = '',
    this.batch = '',
  });
  String component; // oil | alcohol | water | color
  String refKind; // oil | material
  String refId;
  String refName;
  double quantity;
  String unit;
  String batch;
}

class TankUsage {
  TankUsage(this.label, this.count, this.totalQty);
  final String label;
  final int count;
  final double totalQty;
}

class AppStore extends ChangeNotifier {
  AppStore(this.storage);

  final StorageService storage;

  List<RefEntity> refs = [];
  List<MixingRecord> mixings = [];
  List<StockMovement> movements = [];
  List<AuditEntry> audits = [];
  List<AppUser> users = [];
  Map<String, String> settings = {
    'factoryName': 'مصنع خلط الزيوت والعطور',
    'defaultUnit': 'لتر',
  };

  AppUser? currentUser;
  bool loaded = false;
  String loadError = '';

  String get factoryName => settings['factoryName'] ?? 'مصنع خلط الزيوت والعطور';

  // ─────────────────────────────── الصلاحيات ───────────────────────────────
  bool can(String action) {
    final role = currentUser?.role ?? '';
    if (role == 'مدير النظام') return true;
    switch (role) {
      case 'مسؤول الإنتاج':
        return const {
          'mixing.create',
          'mixing.edit',
          'mixing.approve',
          'mixing.view',
          'reports.view',
          'inventory.view',
          'master.view',
          'dashboard.view',
        }.contains(action);
      case 'مسؤول المستودع':
        return const {
          'inventory.edit',
          'inventory.view',
          'master.edit',
          'master.view',
          'mixing.view',
          'reports.view',
          'dashboard.view',
        }.contains(action);
      case 'مدخل البيانات':
        return const {
          'mixing.create',
          'mixing.edit',
          'mixing.view',
          'master.edit',
          'master.view',
          'dashboard.view',
        }.contains(action);
      case 'مستخدم التقارير':
        return const {
          'reports.view',
          'mixing.view',
          'inventory.view',
          'master.view',
          'dashboard.view',
          'audit.view',
        }.contains(action);
    }
    return false;
  }

  bool get isAdmin => currentUser?.role == 'مدير النظام';

  // ─────────────────────────────── التحميل والحفظ ─────────────────────────
  Future<void> init() async {
    final raw = await storage.load();
    if (raw != null && raw.isNotEmpty) {
      try {
        importData(jsonDecode(raw) as Map<String, dynamic>);
      } catch (e) {
        loadError = 'تعذر قراءة البيانات المحفوظة: $e';
      }
    }
    if (refs.isEmpty && mixings.isEmpty && users.isEmpty) {
      seedDemo();
    }
    loaded = true;
    await save();
    notifyListeners();
  }

  Map<String, dynamic> serialize() => {
        'version': 1,
        'settings': settings,
        'refs': refs.map((e) => e.toJson()).toList(),
        'mixings': mixings.map((e) => e.toJson()).toList(),
        'movements': movements.map((e) => e.toJson()).toList(),
        'audits': audits.map((e) => e.toJson()).toList(),
        'users': users.map((e) => e.toJson()).toList(),
      };

  void importData(Map<String, dynamic> data) {
    settings = (data['settings'] as Map?)?.map(
              (k, v) => MapEntry(k.toString(), v?.toString() ?? ''),
            ) ??
        settings;
    refs = ((data['refs'] as List?) ?? [])
        .map((e) => RefEntity.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    mixings = ((data['mixings'] as List?) ?? [])
        .map((e) => MixingRecord.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    movements = ((data['movements'] as List?) ?? [])
        .map((e) => StockMovement.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    audits = ((data['audits'] as List?) ?? [])
        .map((e) => AuditEntry.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    users = ((data['users'] as List?) ?? [])
        .map((e) => AppUser.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> save() async {
    try {
      await storage.save(jsonEncode(serialize()));
    } catch (_) {}
  }

  void persist() {
    unawaited(save());
    notifyListeners();
  }

  // ─────────────────────────────── التدقيق ───────────────────────────────
  void audit(String action, String entity, String ref, String details) {
    audits.insert(
      0,
      AuditEntry(
        id: newId(),
        at: DateTime.now().toIso8601String(),
        userName: currentUser?.name ?? 'بدون مستخدم',
        userRole: currentUser?.role ?? '',
        action: action,
        entity: entity,
        entityRef: ref,
        details: details,
      ),
    );
    if (audits.length > 5000) audits = audits.sublist(0, 5000);
  }

  // ─────────────────────────────── المستخدمون ───────────────────────────────
  String? login(String username, String password) {
    final u = users.where(
      (e) => e.username.trim() == username.trim() && e.isActive,
    );
    if (u.isEmpty) return 'اسم المستخدم غير موجود أو غير مفعّل';
    final user = u.first;
    if (user.password != password) return 'كلمة المرور غير صحيحة';
    currentUser = user;
    audit('تسجيل دخول', 'المستخدمون', user.name, 'دخول: ${user.role}');
    persist();
    return null;
  }

  void logout() {
    if (currentUser != null) {
      audit('تسجيل خروج', 'المستخدمون', currentUser!.name, '');
    }
    currentUser = null;
    persist();
  }

  // ─────────────────────────────── البيانات المرجعية ───────────────────────────────
  List<RefEntity> byKind(RefKind kind, {bool activeOnly = true}) {
    final list = refs
        .where((e) => e.kind == kind && (!activeOnly || e.isActive))
        .toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  RefEntity? refById(String id) {
    if (id.isEmpty) return null;
    for (final e in refs) {
      if (e.id == id) return e;
    }
    return null;
  }

  String refName(String id) => refById(id)?.name ?? '';

  void addRef(RefEntity e) {
    refs.add(e);
    audit('إضافة', e.kind.title, e.name, 'الكود: ${e.code}');
    persist();
  }

  void updateRef(RefEntity e) {
    final i = refs.indexWhere((x) => x.id == e.id);
    if (i >= 0) refs[i] = e;
    audit('تعديل', e.kind.title, e.name, 'الكود: ${e.code}');
    persist();
  }

  /// يمنع الحذف النهائي إذا كان السجل مرتبطاً بعمليات فعلية.
  String? deleteRef(RefEntity e) {
    bool linkedToMixing = mixings.any((m) =>
        m.customerId == e.id ||
        m.itemId == e.id ||
        m.oilId == e.id ||
        m.tankId == e.id ||
        m.usedOilId == e.id ||
        m.colorId == e.id ||
        m.color2Id == e.id ||
        m.warehouseId == e.id);
    bool linkedToTank = e.kind == RefKind.warehouse &&
        refs.any((x) => x.kind == RefKind.tank && x.ex('warehouseId') == e.id);
    bool linkedToStock = movements.any((x) => x.refId == e.id);
    if (linkedToMixing || linkedToTank || linkedToStock) {
      return 'لا يمكن الحذف النهائي: هذا السجل مرتبط بعمليات أو حركات سابقة. '
          'يمكن إيقاف تفعيله بدلاً من حذفه.';
    }
    refs.removeWhere((x) => x.id == e.id);
    audit('حذف', e.kind.title, e.name, 'الكود: ${e.code}');
    persist();
    return null;
  }

  // ─────────────────────────────── عمليات الخلط ───────────────────────────────
  List<MixingRecord> get sortedMixings {
    final list = [...mixings];
    list.sort((a, b) {
      final c = b.mixingDate.compareTo(a.mixingDate);
      return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
    });
    return list;
  }

  bool mixingRefExists(String rnf, String patch, String excludeId) {
    final r = rnf.trim();
    final p = patch.trim();
    return mixings.any((m) =>
        m.id != excludeId &&
        ((r.isNotEmpty && m.rnf.trim() == r) ||
            (p.isNotEmpty && m.patchNumber.trim() == p)));
  }

  void addMixing(MixingRecord m) {
    mixings.add(m);
    audit('إضافة', 'عمليات الخلط', mixingRef(m), m.customer);
    persist();
  }

  void updateMixing(MixingRecord oldM, MixingRecord newM) {
    final i = mixings.indexWhere((x) => x.id == oldM.id);
    if (i < 0) return;
    final om = oldM.toFieldMap();
    final nm = newM.toFieldMap();
    final changes = <String>[];
    om.forEach((k, v) {
      if (nm[k] != v) changes.add('$k: $v ← ${nm[k] ?? ''}');
    });
    mixings[i] = newM;
    audit('تعديل', 'عمليات الخلط', mixingRef(newM),
        changes.isEmpty ? 'بدون تغيير' : changes.join('؛ '));
    persist();
  }

  String? deleteMixing(MixingRecord m) {
    if (m.status == 'معتمدة' && !isAdmin) {
      return 'لا يمكن حذف عملية معتمدة إلا بصلاحية مدير النظام';
    }
    if (m.stockIssued) {
      return 'هذه العملية لها حركات صرف مخزون مرتبطة، ولا يمكن حذفها دون إلغاء الصرف أولاً';
    }
    mixings.removeWhere((x) => x.id == m.id);
    audit('حذف', 'عمليات الخلط', mixingRef(m), m.customer);
    persist();
    return null;
  }

  String mixingRef(MixingRecord m) =>
      [m.rnf, m.patchNumber].where((s) => s.trim().isNotEmpty).join(' / ');

  /// اعتماد الصرف: يولّد حركات صرف فعلية بالكميات التي أدخلها المسئول.
  /// لا يُشتق أي مقدار من نسب التركيز هنا.
  List<StockMovement> issueMixing(MixingRecord m, List<IssueLine> lines) {
    final created = <StockMovement>[];
    for (final l in lines) {
      if (l.quantity <= 0 || l.refId.isEmpty) continue;
      final mv = StockMovement(
        id: newId(),
        date: toDateKey(DateTime.now()),
        refKind: l.refKind,
        refId: l.refId,
        refName: l.refName,
        type: 'صرف',
        quantity: l.quantity,
        unit: l.unit,
        batch: l.batch,
        reason: 'صرف لعملية خلط ${mixingRef(m)}',
        mixingId: m.id,
        mixingRef: mixingRef(m),
        userName: currentUser?.name ?? '',
        isDemo: m.isDemo,
      );
      movements.add(mv);
      created.add(mv);
      switch (l.component) {
        case 'oil':
          m.issuedOilQuantity += l.quantity;
          break;
        case 'alcohol':
          m.issuedAlcoholQuantity += l.quantity;
          break;
        case 'water':
          m.issuedWaterQuantity += l.quantity;
          break;
        case 'color':
          m.issuedColorQuantity += l.quantity;
          break;
      }
    }
    m.stockIssued = created.isNotEmpty;
    if (created.isNotEmpty) m.status = 'معتمدة';
    m.issuedBy = currentUser?.name ?? '';
    m.issuedAt = DateTime.now().toIso8601String();
    m.updatedBy = currentUser?.name ?? '';
    m.updatedAt = DateTime.now().toIso8601String();
    audit('اعتماد صرف', 'عمليات الخلط', mixingRef(m),
        created.map((c) => '${c.refName}: ${fmtNum(c.quantity)} ${c.unit}').join('؛ '));
    persist();
    return created;
  }

  List<MixingRecord> filterMixings({
    String query = '',
    DateTime? from,
    DateTime? to,
    String customer = '',
    String item = '',
    String oil = '',
    String tankId = '',
    String warehouseId = '',
    String status = '',
  }) {
    final q = query.trim();
    return sortedMixings.where((m) {
      if (status.isNotEmpty && m.status != status) return false;
      if (customer.isNotEmpty && m.customer != customer && m.customerId != customer) {
        return false;
      }
      if (item.isNotEmpty && m.item != item && m.itemId != item) return false;
      if (oil.isNotEmpty &&
          m.oilName != oil &&
          m.usedOil != oil &&
          m.oilId != oil &&
          m.usedOilId != oil) {
        return false;
      }
      if (tankId.isNotEmpty && m.tankId != tankId && m.tankNumber != tankId) {
        return false;
      }
      if (warehouseId.isNotEmpty && m.warehouseId != warehouseId) return false;
      final d = parseDate(m.mixingDate);
      if (from != null && d != null && d.isBefore(DateTime(from.year, from.month, from.day))) {
        return false;
      }
      if (to != null && d != null && d.isAfter(DateTime(to.year, to.month, to.day, 23, 59))) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay = [
          m.rnf, m.patchNumber, m.customer, m.jobOrderCustomer, m.item,
          m.oilName, m.usedOil, m.barcode, m.tankNumber,
        ].join(' ').toLowerCase();
        if (!hay.contains(q.toLowerCase())) return false;
      }
      return true;
    }).toList();
  }

  // ─────────────────────────────── المخزون ───────────────────────────────
  double balanceOf(String kind, String refId) {
    final e = refById(refId);
    var bal = e?.exNum('openingBalance') ?? 0;
    for (final mv in movements) {
      if (mv.refId == refId && mv.refKind == kind) {
        bal += mv.type == 'إضافة' ? mv.quantity : -mv.quantity;
      }
    }
    return bal;
  }

  List<RefEntity> stockRefs() {
    final list = refs
        .where((e) => e.kind == RefKind.oil || e.kind == RefKind.material)
        .toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  void addMovement(StockMovement mv) {
    movements.insert(0, mv);
    audit(mv.type == 'إضافة' ? 'استلام مخزون' : 'صرف مخزون',
        'المخزون', mv.refName, '${fmtNum(mv.quantity)} ${mv.unit}');
    persist();
  }

  List<StockMovement> sortedMovements() {
    final list = [...movements];
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  // ─────────────────────────────── مؤشرات لوحة التحكم ───────────────────────────────
  List<MixingRecord> get activeMixings =>
      mixings.where((m) => m.status != 'ملغاة').toList();

  double get totalMixedQuantity =>
      activeMixings.fold(0.0, (s, m) => s + m.mixedQuantity);

  double get totalUsedAlcohol =>
      activeMixings.fold(0.0, (s, m) => s + m.usedAlcoholQuantity);

  double get totalUsedWater =>
      activeMixings.fold(0.0, (s, m) => s + m.usedWaterQuantity);

  double get totalIssuedOil => movements
      .where((mv) => mv.type == 'صرف' && mv.refKind == 'oil')
      .fold(0.0, (s, mv) => s + mv.quantity);

  int get approvedCount => mixings.where((m) => m.status == 'معتمدة').length;

  List<TankUsage> tankUsage() {
    final map = <String, TankUsage>{};
    for (final m in activeMixings) {
      final key = m.tankNumber.trim().isEmpty ? 'بدون خزان' : m.tankNumber;
      final prev = map[key];
      map[key] = TankUsage(
        key,
        (prev?.count ?? 0) + 1,
        (prev?.totalQty ?? 0) + m.mixedQuantity,
      );
    }
    final list = map.values.toList();
    list.sort((a, b) => b.totalQty.compareTo(a.totalQty));
    return list;
  }

  /// إنتاج آخر 6 أشهر: [عنوان الشهر، الكمية، العدد]
  List<List<Object?>> monthlyProduction() {
    final now = DateTime.now();
    final out = <List<Object?>>[];
    for (var i = 5; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final label = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      var qty = 0.0;
      var cnt = 0;
      for (final m in activeMixings) {
        final md = parseDate(m.mixingDate);
        if (md != null && md.year == d.year && md.month == d.month) {
          qty += m.mixedQuantity;
          cnt++;
        }
      }
      out.add([label, qty, cnt]);
    }
    return out;
  }

  Map<String, double> consumptionByOil() {
    final map = <String, double>{};
    for (final mv in movements) {
      if (mv.type == 'صرف' && mv.refKind == 'oil') {
        map[mv.refName] = (map[mv.refName] ?? 0) + mv.quantity;
      }
    }
    return map;
  }

  // ─────────────────────────────── النسخ الاحتياطي ───────────────────────────────
  Future<String> backupNow() async {
    audit('نسخ احتياطي', 'الإعدادات', factoryName, '');
    final path = await storage.createBackup(jsonEncode(serialize()));
    await save();
    notifyListeners();
    return path;
  }

  Future<List<String>> backupFiles() async =>
      (await storage.listBackups()).map((f) => f.path).toList();

  Future<bool> restoreFromFile(String path) async {
    try {
      final f = await File(path).readAsString();
      importData(jsonDecode(f) as Map<String, dynamic>);
      audit('استعادة نسخة احتياطية', 'الإعدادات', path, '');
      persist();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ─────────────────────────────── البيانات التجريبية ───────────────────────────────
  void clearDemo() {
    refs.removeWhere((e) => e.isDemo);
    mixings.removeWhere((e) => e.isDemo);
    movements.removeWhere((e) => e.isDemo);
    // إبقاء مستخدم واحد على الأقل (المسئول الحالي أو إنشاء مدير)
    users.removeWhere((e) => e.isDemo && e.id != currentUser?.id);
    if (users.isEmpty) {
      users.add(AppUser(
        id: newId(),
        name: 'مدير النظام',
        username: 'admin',
        password: '1234',
        role: 'مدير النظام',
      ));
    }
    audit('حذف البيانات التجريبية', 'الإعدادات', factoryName, '');
    persist();
  }

  void resetAll() {
    refs = [];
    mixings = [];
    movements = [];
    users = [];
    audits = [];
    currentUser = null;
    seedDemo();
    audit('إعادة تهيئة النظام', 'الإعدادات', factoryName, '');
    persist();
  }

  void seedDemo() {
    RefEntity r(
      RefKind kind,
      String name, {
      String code = '',
      String barcode = '',
      String type = '',
      String unit = '',
      double conc = 0,
      Map<String, String>? extra,
    }) {
      final e = RefEntity(
        id: newId(),
        kind: kind,
        name: name,
        code: code,
        barcode: barcode,
        type: type,
        unit: unit,
        defaultConcentration: conc,
        isDemo: true,
        extra: extra,
      );
      refs.add(e);
      return e;
    }

    for (final u in kDefaultUnits) {
      r(RefKind.unit, u[0], code: u[1], extra: {'symbol': u[1]});
    }
    final pkgSizes = ['50 مل', '100 مل', '200 مل', '250 مل', '500 مل', '1 لتر'];
    for (final s in pkgSizes) {
      r(RefKind.packaging, 'زجاجة $s', code: 'PKG-$s', extra: {'size': s});
    }
    final wh1 = r(RefKind.warehouse, 'المستودع الرئيسي',
        code: 'WH-01', extra: {'location': 'المصنع – الدور الأرضي'});
    r(RefKind.warehouse, 'مستودع الخامات', code: 'WH-02', extra: {'location': 'المصنع – مبنى B'});

    final oil1 = r(RefKind.oil, 'مسك الطهارة', code: 'OIL-001', barcode: '6281001', type: 'زيت عطري', unit: 'لتر', conc: 20, extra: {'openingBalance': '50'});
    final oil2 = r(RefKind.oil, 'عود ملكي', code: 'OIL-002', barcode: '6281002', type: 'زيت عطري', unit: 'لتر', conc: 25, extra: {'openingBalance': '30'});
    r(RefKind.oil, 'لافندر فرنسي', code: 'OIL-003', barcode: '6281003', type: 'زيت عطري', unit: 'لتر', conc: 15, extra: {'openingBalance': '20'});

    r(RefKind.customer, 'شركة النور للعطور', code: 'CUS-001', extra: {'phone': '01000000001', 'email': 'info@alnoor.example', 'address': 'القاهرة'});
    r(RefKind.customer, 'مؤسسة الخليج التجارية', code: 'CUS-002', extra: {'phone': '01000000002', 'email': 'sales@khaleej.example', 'address': 'الرياض'});

    r(RefKind.tank, 'خزان 1', code: 'T-1', unit: 'لتر', extra: {'capacity': '500', 'warehouseId': wh1.id});
    r(RefKind.tank, 'خزان 2', code: 'T-2', unit: 'لتر', extra: {'capacity': '1000', 'warehouseId': wh1.id});
    r(RefKind.tank, 'خزان 3', code: 'T-3', unit: 'لتر', extra: {'capacity': '300', 'warehouseId': wh1.id});
    final t1 = refs.firstWhere((e) => e.code == 'T-1');

    final item1 = r(RefKind.item, 'عطر الليل 100 مل', code: 'ITM-001', barcode: '6282001', type: 'عطر', extra: {'packaging': 'زجاجة 100 مل'});
    r(RefKind.item, 'مسك الطهارة 250 مل', code: 'ITM-002', barcode: '6282002', type: 'مسك', extra: {'packaging': 'زجاجة 250 مل'});

    r(RefKind.color, 'أحمر', code: 'CLR-RED');
    r(RefKind.color, 'ذهبي', code: 'CLR-GLD');
    r(RefKind.color, 'أزرق', code: 'CLR-BLU');

    r(RefKind.supplier, 'شركة الخامات الحديثة', code: 'SUP-001', extra: {'phone': '0222222222', 'contactPerson': 'أحمد سامي'});

    r(RefKind.material, 'إيثانول 96%', code: 'MAT-ETH', type: 'كحول', unit: 'لتر', extra: {'openingBalance': '800', 'minStock': '100'});
    r(RefKind.material, 'ماء مقطر', code: 'MAT-WAT', type: 'ماء', unit: 'لتر', extra: {'openingBalance': '600', 'minStock': '50'});
    r(RefKind.material, 'صبغة حمراء مركزة', code: 'MAT-CLR', type: 'لون', unit: 'لتر', extra: {'openingBalance': '25', 'minStock': '5'});

    void usr(String name, String un, String role) {
      users.add(AppUser(
        id: newId(),
        name: name,
        username: un,
        password: '1234',
        role: role,
        isDemo: true,
      ));
    }
    usr('مدير النظام', 'admin', 'مدير النظام');
    usr('مسؤول الإنتاج', 'production', 'مسؤول الإنتاج');
    usr('مسؤول المستودع', 'warehouse', 'مسؤول المستودع');
    usr('مدخل البيانات', 'entry', 'مدخل البيانات');
    usr('مستخدم التقارير', 'reports', 'مستخدم التقارير');

    final now = DateTime.now();
    String d(int daysAgo) => toDateKey(now.subtract(Duration(days: daysAgo)));

    final m1 = MixingRecord(
      id: newId(),
      rnf: 'RNF-1001',
      patchNumber: 'BATCH-2026-001',
      customer: 'شركة النور للعطور',
      jobOrderCustomer: 'JO-501',
      item: 'عطر الليل 100 مل',
      oilName: 'مسك الطهارة',
      barcode: '6282001',
      mixingDate: d(2),
      tankNumber: 'خزان 1',
      mixedQuantity: 200,
      operationStartDate: d(2),
      ethanolBatch: 'ETH-88',
      waterBatch: 'WAT-41',
      fragranceOilBatch: 'FRG-17',
      colorBatch: 'COL-09',
      glassSize: '100 مل',
      concentration: 20,
      usedOil: 'مسك الطهارة',
      alcoholConcentration: 70,
      usedAlcoholQuantity: 140,
      waterConcentration: 10,
      usedWaterQuantity: 20,
      color: 'ذهبي',
      color2: '',
      tankId: t1.id,
      warehouseId: wh1.id,
      oilId: oil1.id,
      usedOilId: oil1.id,
      itemId: item1.id,
      quantityUnit: 'لتر',
      status: 'معتمدة',
      stockIssued: true,
      issuedOilQuantity: 40,
      issuedAlcoholQuantity: 140,
      issuedWaterQuantity: 20,
      issuedBy: 'مسؤول الإنتاج',
      createdBy: 'مدير النظام (تجريبي)',
      createdAt: now.toIso8601String(),
      updatedAt: now.toIso8601String(),
      isDemo: true,
    );
    mixings.add(m1);
    movements.addAll([
      StockMovement(id: newId(), date: d(2), refKind: 'oil', refId: oil1.id, refName: oil1.name, type: 'صرف', quantity: 40, unit: 'لتر', batch: 'FRG-17', reason: 'صرف لعملية خلط RNF-1001', mixingId: m1.id, mixingRef: 'RNF-1001', userName: 'مسؤول الإنتاج', isDemo: true),
      StockMovement(id: newId(), date: d(20), refKind: 'material', refId: refs.firstWhere((e) => e.code == 'MAT-ETH').id, refName: 'إيثانول 96%', type: 'إضافة', quantity: 200, unit: 'لتر', reason: 'استلام توريد', userName: 'مسؤول المستودع', isDemo: true),
    ]);

    mixings.add(MixingRecord(
      id: newId(),
      rnf: 'RNF-1002',
      patchNumber: 'BATCH-2026-002',
      customer: 'مؤسسة الخليج التجارية',
      jobOrderCustomer: 'JO-502',
      item: 'مسك الطهارة 250 مل',
      oilName: 'عود ملكي',
      barcode: '6282002',
      mixingDate: d(5),
      tankNumber: 'خزان 2',
      mixedQuantity: 150,
      operationStartDate: d(5),
      ethanolBatch: 'ETH-88',
      waterBatch: 'WAT-41',
      fragranceOilBatch: 'FRG-22',
      colorBatch: '',
      glassSize: '250 مل',
      concentration: 25,
      usedOil: 'عود ملكي',
      alcoholConcentration: 65,
      usedAlcoholQuantity: 97.5,
      waterConcentration: 10,
      usedWaterQuantity: 15,
      color: 'أحمر',
      color2: 'ذهبي',
      usedOilId: oil2.id,
      oilId: oil2.id,
      quantityUnit: 'لتر',
      status: 'مسودة',
      createdBy: 'مدخل البيانات (تجريبي)',
      createdAt: now.toIso8601String(),
      isDemo: true,
    ));

    mixings.add(MixingRecord(
      id: newId(),
      rnf: 'RNF-1003',
      patchNumber: 'BATCH-2026-003',
      customer: 'شركة النور للعطور',
      jobOrderCustomer: 'JO-503',
      item: 'عطر الليل 100 مل',
      oilName: 'لافندر فرنسي',
      barcode: '6282001',
      mixingDate: d(35),
      tankNumber: 'خزان 1',
      mixedQuantity: 300,
      operationStartDate: d(35),
      ethanolBatch: 'ETH-77',
      waterBatch: 'WAT-30',
      fragranceOilBatch: 'FRG-05',
      colorBatch: 'COL-03',
      glassSize: '100 مل',
      concentration: 15,
      usedOil: 'لافندر فرنسي',
      alcoholConcentration: 75,
      usedAlcoholQuantity: 225,
      waterConcentration: 10,
      usedWaterQuantity: 30,
      color: 'أزرق',
      quantityUnit: 'لتر',
      status: 'بانتظار الاعتماد',
      createdBy: 'مدخل البيانات (تجريبي)',
      createdAt: now.toIso8601String(),
      isDemo: true,
    ));
  }
}
