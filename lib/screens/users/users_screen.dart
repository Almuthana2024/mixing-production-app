import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../widgets/common_widgets.dart';

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    if (!store.can('users.manage')) {
      return Scaffold(
        appBar: AppBar(title: const Text('المستخدمون والصلاحيات')),
        body: const EmptyState(icon: Icons.lock_outline, text: 'إدارة المستخدمين لمدير النظام فقط'),
      );
    }
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('المستخدمون والصلاحيات')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _open(context),
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('مستخدم جديد'),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'الأدوار: مدير النظام • مسؤول الإنتاج • مسؤول المستودع • مدخل البيانات • مستخدم التقارير. '
              'جميع عمليات الإضافة والتعديل والحذف والاعتماد تُسجَّل في سجل التدقيق باسم المستخدم الحالي.',
              style: TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            ...store.users.map((u) => Card(
                  child: ListTile(
                    leading: CircleAvatar(child: Text(u.name.isEmpty ? '؟' : u.name[0])),
                    title: Text(u.name),
                    subtitle: Text('${u.username} • ${u.role}${u.isActive ? '' : ' • غير مفعّل'}${u.isDemo ? ' • تجريبي' : ''}'),
                    trailing: Wrap(spacing: 4, children: [
                      IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () => _open(context, user: u),
                      ),
                      IconButton(
                        icon: Icon(u.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
                        onPressed: () {
                          final c = u.copy();
                          c.isActive = !c.isActive;
                          final i = store.users.indexWhere((x) => x.id == u.id);
                          store.users[i] = c;
                          store.audit(c.isActive ? 'تفعيل مستخدم' : 'إيقاف مستخدم', 'المستخدمون', c.name, c.role);
                          store.persist();
                        },
                      ),
                    ]),
                  ),
                )),
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, {AppUser? user}) async {
    await showDialog(
      context: context,
      builder: (_) => _UserDialog(store: store, user: user),
    );
  }
}

class _UserDialog extends StatefulWidget {
  const _UserDialog({required this.store, this.user});
  final AppStore store;
  final AppUser? user;
  @override
  State<_UserDialog> createState() => _UserDialogState();
}

class _UserDialogState extends State<_UserDialog> {
  late final name = TextEditingController(text: widget.user?.name ?? '');
  late final username = TextEditingController(text: widget.user?.username ?? '');
  final password = TextEditingController();
  String role = 'مدخل البيانات';
  bool active = true;

  @override
  void initState() {
    super.initState();
    role = widget.user?.role ?? role;
    active = widget.user?.isActive ?? true;
  }

  @override
  void dispose() {
    name.dispose();
    username.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.user == null ? 'مستخدم جديد' : 'تعديل مستخدم'),
      content: SizedBox(
        width: 420,
        child: ListView(shrinkWrap: true, children: [
          TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم الكامل')),
          const SizedBox(height: 10),
          TextField(controller: username, decoration: const InputDecoration(labelText: 'اسم المستخدم')),
          const SizedBox(height: 10),
          TextField(
            controller: password,
            obscureText: true,
            decoration: InputDecoration(
              labelText: widget.user == null ? 'كلمة المرور' : 'كلمة مرور جديدة (اتركها فارغة للإبقاء)',
            ),
          ),
          const SizedBox(height: 10),
          StringDropdown(
            label: 'الصلاحية',
            value: role,
            options: kRoles,
            allowEmpty: false,
            onChanged: (v) => setState(() => role = v),
          ),
          SwitchListTile(
            title: const Text('مفعّل'),
            value: active,
            onChanged: (v) => setState(() => active = v),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            if (name.text.trim().isEmpty || username.text.trim().isEmpty) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('الاسم واسم المستخدم مطلوبان')),
              );
              return;
            }
            final isNew = widget.user == null;
            final u = widget.user?.copy() ??
                AppUser(id: newId(), name: '', username: '', password: '');
            u.name = name.text.trim();
            u.username = username.text.trim();
            if (password.text.isNotEmpty) u.password = password.text;
            if (isNew && u.password.isEmpty) u.password = '1234';
            u.role = role;
            u.isActive = active;
            if (isNew) {
              widget.store.users.add(u);
              widget.store.audit('إضافة مستخدم', 'المستخدمون', u.name, u.role);
            } else {
              final i = widget.store.users.indexWhere((x) => x.id == u.id);
              widget.store.users[i] = u;
              widget.store.audit('تعديل مستخدم', 'المستخدمون', u.name, u.role);
            }
            widget.store.persist();
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    );
  }
}
