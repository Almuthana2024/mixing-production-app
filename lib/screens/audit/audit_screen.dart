import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../widgets/common_widgets.dart';

class AuditScreen extends StatefulWidget {
  const AuditScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<AuditScreen> createState() => _AuditScreenState();
}

class _AuditScreenState extends State<AuditScreen> {
  String query = '';
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    if (!store.can('audit.view')) {
      return Scaffold(
        appBar: AppBar(title: const Text('سجل التعديلات والتدقيق')),
        body: const EmptyState(icon: Icons.lock_outline, text: 'سجل التدقيق متاح لمدير النظام ومستخدم التقارير'),
      );
    }
    final list = store.audits.where((a) =>
        query.isEmpty ||
        a.userName.contains(query) ||
        a.action.contains(query) ||
        a.entityRef.contains(query) ||
        a.details.contains(query)).toList();
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('سجل التعديلات والتدقيق')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'بحث بالمستخدم أو الإجراء أو المرجع…',
              ),
              onChanged: (v) => setState(() => query = v.trim()),
            ),
            const SizedBox(height: 12),
            if (list.isEmpty) const Text('لا توجد سجلات مطابقة'),
            ...list.map((a) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.fact_check_outlined),
                    title: Text('${a.action} • ${a.entity} • ${a.entityRef}'),
                    subtitle: Text('${a.userName} (${a.userRole}) • ${a.at}\n${a.details}'),
                    isThreeLine: true,
                  ),
                )),
          ],
        ),
      ),
    );
  }
}
