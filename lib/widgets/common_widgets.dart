import 'package:flutter/material.dart';

import '../core/utils.dart';
import '../data/model/master_data.dart';

class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.title, required this.icon, required this.child});
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            ]),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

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
    final c = color ?? Theme.of(context).colorScheme.primary;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: c.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: c),
              ),
              const Spacer(),
            ]),
            const SizedBox(height: 10),
            Text('$value ${unit.isEmpty ? '' : unit}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            Text(title, style: const TextStyle(color: Colors.black54)),
            if (subtitle.isNotEmpty)
              Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black38)),
          ],
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 56, color: Colors.black26),
            const SizedBox(height: 12),
            Text(text, style: const TextStyle(color: Colors.black54)),
          ]),
        ),
      );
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
        decoration: InputDecoration(labelText: label, hintText: 'لا توجد بيانات مسجلة بعد'),
      );
    }
    final has = items.any((e) => e.id == valueId);
    return DropdownButtonFormField<String>(
      value: has ? valueId : (allowEmpty ? '' : (items.isNotEmpty ? items.first.id : '')),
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
          .map((o) => DropdownMenuItem(value: o, child: Text(o.isEmpty ? 'غير محدد' : o)))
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
    childAspectRatio: cols == 1 ? 3.4 : (cols == 2 ? 3.0 : 2.7),
    children: children,
  );
}
