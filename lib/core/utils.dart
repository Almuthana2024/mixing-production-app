import 'dart:math';

const kRoles = <String>[
  'مدير النظام',
  'مسؤول الإنتاج',
  'مسؤول المستودع',
  'مدخل البيانات',
  'مستخدم التقارير',
];

const kMixingStatuses = <String>['مسودة', 'بانتظار الاعتماد', 'معتمدة', 'ملغاة'];

const kMaterialTypes = <String>['زيت عطري', 'كحول', 'ماء', 'لون', 'أخرى'];

const kDefaultUnits = <List<String>>[
  ['لتر', 'L'],
  ['مل', 'ml'],
  ['كيلوجرام', 'kg'],
  ['جرام', 'g'],
  ['عبوة', 'pcs'],
];

String newId() {
  final r = Random();
  final t = DateTime.now().millisecondsSinceEpoch.toRadixString(16);
  final s = List.generate(6, (_) => r.nextInt(16).toRadixString(16)).join();
  return '$t$s';
}

String fmtNum(double v) {
  if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
  var s = v.toStringAsFixed(3);
  while (s.contains('.') && s.endsWith('0')) {
    s = s.substring(0, s.length - 1);
  }
  if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  return s;
}

double parseNum(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString().replaceAll(',', '.')) ?? 0;
}

String fmtDate(DateTime? d) {
  if (d == null) return '—';
  final dd = d.day.toString().padLeft(2, '0');
  final mm = d.month.toString().padLeft(2, '0');
  return '${d.year}-$mm-$dd';
}

String fmtDateTime(DateTime? d) {
  if (d == null) return '—';
  final hh = d.hour.toString().padLeft(2, '0');
  final mi = d.minute.toString().padLeft(2, '0');
  return '${fmtDate(d)} $hh:$mi';
}

DateTime? parseDate(String? s) {
  if (s == null || s.isEmpty) return null;
  final d = DateTime.tryParse(s);
  if (d != null) return d;
  final parts = s.split('/');
  if (parts.length == 3) {
    final day = int.tryParse(parts[0]);
    final mon = int.tryParse(parts[1]);
    final yr = int.tryParse(parts[2]);
    if (day != null && mon != null && yr != null) return DateTime(yr, mon, day);
  }
  return null;
}

String toDateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String csvCell(Object? v) {
  final s = (v ?? '').toString();
  if (s.contains(',') || s.contains('"') || s.contains('\n')) {
    return '"${s.replaceAll('"', '""')}"';
  }
  return s;
}

String toCsv(List<List<Object?>> rows) {
  final buf = StringBuffer('\uFEFF');
  for (final r in rows) {
    buf.writeln(r.map(csvCell).join(','));
  }
  return buf.toString();
}

bool lowStock(double balance, double min) => min > 0 && balance <= min;
