import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../widgets/common_widgets.dart';
import 'master_descriptors.dart';

/// نموذج إضافة/تعديل سجل مرجعي، حقوله مولّدة من وصف النوع.
class MasterFormScreen extends StatefulWidget {
  const MasterFormScreen({
    super.key,
    required this.store,
    required this.kind,
    this.entity,
  });
  final AppStore store;
  final RefKind kind;
  final RefEntity? entity;

  @override
  State<MasterFormScreen> createState() => _MasterFormScreenState();
}

class _MasterFormScreenState extends State<MasterFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _dropdowns = {};
  bool _active = true;

  @override
  void initState() {
    super.initState();
    final e = widget.entity;
    _active = e?.isActive ?? true;
    for (final f in fieldsFor(widget.kind)) {
      final initial = e == null ? '' : _valueOf(e, f.key);
      if (f.kind == FieldKind.dropdownRef || f.kind == FieldKind.dropdownOptions) {
        _dropdowns[f.key] = initial;
      } else {
        _controllers[f.key] = TextEditingController(text: initial);
      }
    }
  }

  String _valueOf(RefEntity e, String key) {
    if (key.startsWith('extra.')) return e.ex(key.substring(6));
    switch (key) {
      case 'name':
        return e.name;
      case 'code':
        return e.code;
      case 'barcode':
        return e.barcode;
      case 'type':
        return e.type;
      case 'unit':
        // الوحدة مخزنة كنص اسم الوحدة، والقائمة تعرض الأسماء.
        return e.unit;
      case 'defaultConcentration':
        return e.defaultConcentration == 0 ? '' : fmtNum(e.defaultConcentration);
      default:
        return '';
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _text(String key) => _controllers[key]?.text.trim() ?? '';
  String _drop(String key) => _dropdowns[key] ?? '';

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final isNew = widget.entity == null;
    final e = widget.entity?.copy() ??
        RefEntity(id: newId(), kind: widget.kind);
    e.isActive = _active;
    for (final f in fieldsFor(widget.kind)) {
      final v = (f.kind == FieldKind.dropdownRef || f.kind == FieldKind.dropdownOptions)
          ? _drop(f.key)
          : _text(f.key);
      if (f.key.startsWith('extra.')) {
        e.setEx(f.key.substring(6), v);
      } else if (f.key == 'name') {
        e.name = v;
      } else if (f.key == 'code') {
        e.code = v;
      } else if (f.key == 'barcode') {
        e.barcode = v;
      } else if (f.key == 'type') {
        e.type = v;
      } else if (f.key == 'unit') {
        e.unit = v;
      } else if (f.key == 'defaultConcentration') {
        e.defaultConcentration = parseNum(v);
      }
    }
    if (isNew) {
      widget.store.addRef(e);
    } else {
      widget.store.updateRef(e);
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final fields = fieldsFor(widget.kind);
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.entity == null ? 'إضافة' : 'تعديل'} ${widget.kind.singular}'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            fieldsGrid(context, [
              for (final f in fields) _fieldWidget(f),
            ]),
            const SizedBox(height: 12),
            SwitchListTile(
              title: const Text('مفعّل'),
              subtitle: const Text('السجلات غير المفعّلة لا تظهر في قوائم الخلط'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldWidget(MasterFieldDef f) {
    if (f.kind == FieldKind.dropdownOptions) {
      return StringDropdown(
        label: f.label,
        value: _drop(f.key),
        options: f.options,
        onChanged: (v) => setState(() => _dropdowns[f.key] = v),
      );
    }
    if (f.kind == FieldKind.dropdownRef) {
      final rk = f.refKind!;
      final items = widget.store.byKind(rk, activeOnly: false);
      // حقول الوحدة والwarehouseId: قيمتها اسم/معرف بحسب النوع.
      // warehouseId مخزن كمعرف، والوحدة مخزنة كاسم الوحدة.
      if (f.key == 'unit') {
        final names = items.map((e) => e.name).toList();
        return StringDropdown(
          label: f.label,
          value: _drop(f.key),
          options: names,
          onChanged: (v) => setState(() => _dropdowns[f.key] = v),
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RefDropdown(
            label: f.label,
            valueId: _drop(f.key),
            items: items,
            onChanged: (v) => setState(() => _dropdowns[f.key] = v),
          ),
        ],
      );
    }
    return TextFormField(
      controller: _controllers[f.key],
      keyboardType: f.kind == FieldKind.number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: f.label),
      validator: (v) {
        if (f.required && (v == null || v.trim().isEmpty)) {
          return 'حقل مطلوب';
        }
        return null;
      },
    );
  }
}
