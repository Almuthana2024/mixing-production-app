import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../data/model/master_data.dart';

/// بطاقة قسم حديثة: أيقونة داخل مربع ملوّن ناعم + عنوان واضح.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.title,
    required this.icon,
    required this.child,
    this.subtitle = '',
    this.color,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final String subtitle;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.emerald;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: c, size: 21),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  if (subtitle.isNotEmpty)
                    Text(subtitle,
                        style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.55))),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

/// بطاقة مؤشر بتدرّج لوني وأيقونة مضيئة.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.title,
    required this.value,
    this.unit = '',
    required this.icon,
    this.color,
    this.subtitle = '',
  });
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color? color;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.emeraldBright;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [c, c.withValues(alpha: 0.72)],
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: c.withValues(alpha: 0.28),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 20),
            ),
            const Spacer(),
            if (subtitle.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(subtitle,
                    style: const TextStyle(color: Colors.white, fontSize: 11)),
              ),
          ]),
          const SizedBox(height: 10),
          Text(
            unit.isEmpty || unit == subtitle
                ? value
                : '$value $unit',
            style: const TextStyle(
                color: Colors.white,
                fontSize: 25,
                fontWeight: FontWeight.w800,
                height: 1.1),
          ),
          Text(title,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85), fontSize: 13)),
          if (unit.isNotEmpty && subtitle.isEmpty)
            Text('بوحدة $unit',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65), fontSize: 11)),
        ],
      ),
    );
  }
}

/// شارة حالة ملوّنة حسب نص الحالة.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.status});
  final String status;

  Color _color() {
    switch (status) {
      case 'معتمدة':
        return AppColors.emeraldBright;
      case 'بانتظار الاعتماد':
        return AppColors.gold;
      case 'ملغاة':
        return const Color(0xFFC0392B);
      default:
        return AppColors.sky;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = _color();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status,
          style: TextStyle(
              color: c, fontSize: 12, fontWeight: FontWeight.w700)),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.all(36),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 42, color: c.withValues(alpha: 0.65)),
          ),
          const SizedBox(height: 14),
          Text(text,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.55))),
        ]),
      ),
    );
  }
}

/// حقل بحث كبسولي حديث.
class SearchPill extends StatelessWidget {
  const SearchPill({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
  });
  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search_rounded),
          hintText: hint,
          filled: true,
          fillColor: Theme.of(context).cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }
}

/// قائمة منسدلة مرتبطة ببيانات مرجعية مسجلة مسبقاً.
class RefDropdown extends StatelessWidget {
  const RefDropdown({
    super.key,
    required this.label,
    required this.valueId,
    required this.items,
    required this.onChanged,
    this.allowEmpty = true,
    this.hint = 'غير محدد',
  });
  final String label;
  final String valueId;
  final List<RefEntity> items;
  final ValueChanged<String> onChanged;
  final bool allowEmpty;
  final String hint;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return TextField(
        enabled: false,
        decoration:
            InputDecoration(labelText: label, hintText: 'لا توجد بيانات مسجلة بعد'),
      );
    }
    final has = items.any((e) => e.id == valueId);
    return DropdownButtonFormField<String>(
      value: has ? valueId : (allowEmpty ? '' : items.first.id),
      decoration: InputDecoration(labelText: label),
      items: [
        if (allowEmpty) DropdownMenuItem(value: '', child: Text(hint)),
        ...items.map((e) => DropdownMenuItem(
              value: e.id,
              child: Text(e.name, overflow: TextOverflow.ellipsis),
            )),
      ],
      onChanged: (v) => onChanged(v ?? ''),
    );
  }
}

class StringDropdown extends StatelessWidget {
  const StringDropdown({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.allowEmpty = true,
  });
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String> onChanged;
  final bool allowEmpty;

  @override
  Widget build(BuildContext context) {
    final vals = allowEmpty ? ['', ...options] : options;
    final v = vals.contains(value) ? value : '';
    return DropdownButtonFormField<String>(
      value: v,
      decoration: InputDecoration(labelText: label),
      items: vals
          .map((o) =>
              DropdownMenuItem(value: o, child: Text(o.isEmpty ? 'غير محدد' : o)))
          .toList(),
      onChanged: (x) => onChanged(x ?? ''),
    );
  }
}

Future<void> pickDateField(
  BuildContext context,
  TextEditingController controller,
) async {
  final initial = parseDate(controller.text) ?? DateTime.now();
  final picked = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
    locale: const Locale('ar'),
  );
  if (picked != null) controller.text = toDateKey(picked);
}

InputDecoration fieldDecoration(String label, {String? hint, IconData? icon}) =>
    InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon == null ? null : Icon(icon),
    );

/// شبكة حقول متجاوبة: عمود واحد على الصغير وثلاثة على الكبير.
Widget fieldsGrid(BuildContext context, List<Widget> children) {
  final w = MediaQuery.of(context).size.width;
  final cols = w >= 1100 ? 3 : (w >= 650 ? 2 : 1);
  return GridView.count(
    crossAxisCount: cols,
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
    childAspectRatio: cols == 1 ? 3.2 : (cols == 2 ? 3.0 : 2.7),
    children: children,
  );
}
