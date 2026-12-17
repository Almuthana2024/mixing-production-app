import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import 'master_form_screen.dart';
import 'master_descriptors.dart';

/// شاشة قائمة مستقلة لنوع واحد من البيانات المرجعية.
class MasterListScreen extends StatefulWidget {
  const MasterListScreen({super.key, required this.store, required this.kind});
  final AppStore store;
  final RefKind kind;

  @override
  State<MasterListScreen> createState() => _MasterListScreenState();
}

class _MasterListScreenState extends State<MasterListScreen> {
  String query = '';
  bool showInactive = false;

  @override
  Widget build(BuildContext context) {
    final all = widget.store
        .byKind(widget.kind, activeOnly: false)
        .where((e) => showInactive || e.isActive)
        .where((e) =>
            query.isEmpty ||
            e.name.contains(query) ||
            e.code.contains(query) ||
            e.barcode.contains(query))
        .toList();
    final canEdit = widget.store.can('master.edit');

    return Scaffold(
      appBar: AppBar(title: Text('إدارة ${widget.kind.title}')),
      floatingActionButton: canEdit
          ? FloatingActionButton.extended(
              onPressed: () => _open(),
              icon: const Icon(Icons.add),
              label: Text('إضافة ${widget.kind.singular}'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'بحث بالاسم أو الكود أو الباركود…',
            ),
            onChanged: (v) => setState(() => query = v.trim()),
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('عرض غير المفعّل أيضاً'),
            value: showInactive,
            onChanged: (v) => setState(() => showInactive = v),
          ),
          if (all.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 48),
              child: Center(child: Text('لا توجد سجلات مطابقة')),
            ),
          ...all.map((e) => Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(e.name.isEmpty ? '؟' : e.name[0])),
                  title: Text(e.name),
                  subtitle: Text(
                    [subtitleFor(e), e.isActive ? '' : 'غير مفعّل'].where((s) => s.isNotEmpty).join(' • '),
                  ),
                  trailing: Wrap(spacing: 4, children: [
                    if (canEdit)
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'تعديل',
                        onPressed: () => _open(entity: e),
                      ),
                    if (canEdit)
                      IconButton(
                        icon: Icon(e.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
                        tooltip: e.isActive ? 'إيقاف التفعيل' : 'تفعيل',
                        onPressed: () {
                          final c = e.copy();
                          c.isActive = !c.isActive;
                          widget.store.updateRef(c);
                          setState(() {});
                        },
                      ),
                    if (canEdit)
                      IconButton(
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
                        tooltip: 'حذف نهائي',
                        onPressed: () => _delete(e),
                      ),
                  ]),
                ),
              )),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Future<void> _open({RefEntity? entity}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MasterFormScreen(
          store: widget.store,
          kind: widget.kind,
          entity: entity,
        ),
      ),
    );
    setState(() {});
  }

  Future<void> _delete(RefEntity e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف نهائي؟'),
        content: Text('سيتم حذف «${e.name}» نهائياً إن لم يكن مرتبطاً بعمليات سابقة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final err = widget.store.deleteRef(e);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(err ?? 'تم الحذف')),
    );
    setState(() {});
  }
}
