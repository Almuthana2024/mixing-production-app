import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../widgets/common_widgets.dart';

/// الإعدادات — تجمع إدارة العملاء والمستخدمين والتدقيق والمظهر والنسخ الاحتياطي
/// في شاشة واحدة دون شاشات فرعية منفصلة.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final factoryCtrl =
      TextEditingController(text: widget.store.factoryName);
  late final unitCtrl =
      TextEditingController(text: widget.store.settings['defaultUnit'] ?? 'لتر');

  AppStore get store => widget.store;

  @override
  void dispose() {
    factoryCtrl.dispose();
    unitCtrl.dispose();
    super.dispose();
  }

  void _msg(String m) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));

  Future<bool> _confirm(String title, String body) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = store.can('settings.manage');
    final themeMode = store.settings['themeMode'] ?? 'light';
    final customers = store.byKind(RefKind.customer, activeOnly: false);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            // المستخدم الحالي
            Container(
              decoration: const BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.all(Radius.circular(24)),
              ),
              padding: const EdgeInsets.all(18),
              margin: const EdgeInsets.only(bottom: 16),
              child: Row(children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: Colors.white.withValues(alpha: 0.2),
                  child: Text(
                      store.currentUser?.name.isEmpty == true
                          ? '؟'
                          : store.currentUser!.name[0],
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(store.currentUser?.name ?? '',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800)),
                      Text(store.currentUser?.role ?? '',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75))),
                      Text('@${store.currentUser?.username ?? ''}',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.55),
                              fontSize: 12)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'تسجيل الخروج',
                  icon: const Icon(Icons.logout_rounded, color: Colors.white),
                  onPressed: () => store.logout(),
                ),
              ]),
            ),

            SectionCard(
              title: 'المظهر',
              subtitle: 'ثيم فاتح فاخر أو داكن زمردي',
              icon: Icons.palette_rounded,
              color: AppColors.gold,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                      value: 'light',
                      label: Text('فاتح'),
                      icon: Icon(Icons.light_mode_rounded)),
                  ButtonSegment(
                      value: 'dark',
                      label: Text('داكن'),
                      icon: Icon(Icons.dark_mode_rounded)),
                  ButtonSegment(
                      value: 'system',
                      label: Text('تلقائي'),
                      icon: Icon(Icons.settings_suggest_rounded)),
                ],
                selected: {themeMode},
                showSelectedIcon: false,
                onSelectionChanged: (v) {
                  store.settings['themeMode'] = v.first;
                  store.persist();
                },
              ),
            ),

            SectionCard(
              title: 'بيانات المنشأة',
              icon: Icons.factory_rounded,
              child: Column(children: [
                TextField(
                  controller: factoryCtrl,
                  enabled: isAdmin,
                  decoration: fieldDecoration('اسم المنشأة / المصنع'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: unitCtrl,
                  enabled: isAdmin,
                  decoration: fieldDecoration('الوحدة الافتراضية للكميات'),
                ),
                if (isAdmin) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () {
                        store.settings['factoryName'] = factoryCtrl.text.trim();
                        store.settings['defaultUnit'] = unitCtrl.text.trim();
                        store.audit(
                            'تعديل إعدادات', 'الإعدادات', factoryCtrl.text.trim(), '');
                        store.persist();
                        _msg('تم حفظ الإعدادات');
                      },
                      icon: const Icon(Icons.save_rounded),
                      label: const Text('حفظ'),
                    ),
                  ),
                ],
              ]),
            ),

            // العملاء — داخل الإعدادات، دون شاشة مستقلة
            SectionCard(
              title: 'العملاء',
              subtitle: 'تظهر أسماؤهم كاقتراحات في نموذج الخلط',
              icon: Icons.people_rounded,
              color: AppColors.violet,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (customers.isEmpty)
                    const Text('لا يوجد عملاء مسجلون بعد'),
                  ...customers.map((cu) => ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          child: Text(cu.name.isEmpty ? '؟' : cu.name[0]),
                        ),
                        title: Text(cu.name),
                        subtitle: Text([
                          cu.ex('phone'),
                          cu.ex('email'),
                        ].where((s) => s.isNotEmpty).join(' • ')),
                        trailing: store.can('master.edit')
                            ? Wrap(spacing: 4, children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded),
                                  onPressed: () => _customerDialog(cu),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_rounded,
                                      color: Colors.red),
                                  onPressed: () {
                                    final err = store.deleteRef(cu);
                                    _msg(err ?? 'تم حذف العميل');
                                  },
                                ),
                              ])
                            : null,
                      )),
                  if (store.can('master.edit'))
                    TextButton.icon(
                      onPressed: () => _customerDialog(null),
                      icon: const Icon(Icons.person_add_rounded),
                      label: const Text('إضافة عميل'),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'الأصناف لا تُدار من هنا: حقل الصنف في نموذج الخلط حرّ مع اقتراحات من العمليات السابقة.',
                    style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.55)),
                  ),
                ],
              ),
            ),

            // المستخدمون والصلاحيات
            SectionCard(
              title: 'المستخدمون والصلاحيات',
              subtitle: 'مدير النظام • مسؤول الإنتاج • مسؤول المستودع • مدخل البيانات • مستخدم التقارير',
              icon: Icons.admin_panel_settings_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ...store.users.map((u) => ListTile(
                        dense: true,
                        leading: CircleAvatar(
                          child: Text(u.name.isEmpty ? '؟' : u.name[0]),
                        ),
                        title: Text(u.name),
                        subtitle: Text(
                            '${u.username} • ${u.role}${u.isActive ? '' : ' • غير مفعّل'}${u.isDemo ? ' • تجريبي' : ''}'),
                        trailing: isAdmin
                            ? Wrap(spacing: 4, children: [
                                IconButton(
                                  icon: const Icon(Icons.edit_rounded),
                                  onPressed: () => _userDialog(u),
                                ),
                                IconButton(
                                  icon: Icon(u.isActive
                                      ? Icons.pause_circle_rounded
                                      : Icons.play_circle_rounded),
                                  onPressed: () {
                                    final cp = u.copy();
                                    cp.isActive = !cp.isActive;
                                    final i = store.users
                                        .indexWhere((x) => x.id == u.id);
                                    store.users[i] = cp;
                                    store.audit(cp.isActive
                                        ? 'تفعيل مستخدم'
                                        : 'إيقاف مستخدم',
                                        'المستخدمون', cp.name, cp.role);
                                    store.persist();
                                  },
                                ),
                              ])
                            : null,
                      )),
                  if (isAdmin)
                    TextButton.icon(
                      onPressed: () => _userDialog(null),
                      icon: const Icon(Icons.person_add_rounded),
                      label: const Text('إضافة مستخدم'),
                    ),
                ],
              ),
            ),

            SectionCard(
              title: 'البيانات والنسخ الاحتياطي',
              icon: Icons.backup_rounded,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      'تُحفظ البيانات محلياً في قاعدة JSON بمجلد مستندات التطبيق، ويمكن إنشاء نسخة احتياطية كاملة واستعادتها من هنا.'),
                  const SizedBox(height: 12),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    FilledButton.icon(
                      onPressed: isAdmin
                          ? () async {
                              final p = await store.backupNow();
                              _msg('تم إنشاء النسخة الاحتياطية: $p');
                            }
                          : null,
                      icon: const Icon(Icons.backup_rounded),
                      label: const Text('نسخ احتياطي الآن'),
                    ),
                    OutlinedButton.icon(
                      onPressed: isAdmin ? _restore : null,
                      icon: const Icon(Icons.restore_rounded),
                      label: const Text('استعادة نسخة'),
                    ),
                  ]),
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 8),
                  Wrap(spacing: 10, runSpacing: 10, children: [
                    OutlinedButton.icon(
                      onPressed: isAdmin
                          ? () async {
                              if (await _confirm(
                                'حذف البيانات التجريبية؟',
                                'سيتم حذف كل السجلات المميّزة كتجريبية نهائياً.',
                              )) {
                                store.clearDemo();
                                _msg('تم حذف البيانات التجريبية');
                              }
                            }
                          : null,
                      icon: const Icon(Icons.cleaning_services_rounded),
                      label: const Text('حذف البيانات التجريبية'),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.red),
                      onPressed: isAdmin
                          ? () async {
                              if (await _confirm(
                                'إعادة تهيئة النظام؟',
                                'سيتم حذف كل البيانات الحالية وإعادة إنشاء التجريبية فقط!',
                              )) {
                                store.resetAll();
                                _msg('تمت إعادة التهيئة — admin / 1234');
                              }
                            }
                          : null,
                      icon: const Icon(Icons.restart_alt_rounded),
                      label: const Text('إعادة تهيئة (خطر)'),
                    ),
                  ]),
                ],
              ),
            ),

            SectionCard(
              title: 'أحدث سجلات التدقيق',
              subtitle: 'آخر العمليات الموثّقة بالنظام',
              icon: Icons.fact_check_rounded,
              child: store.audits.isEmpty
                  ? const Text('لا توجد سجلات بعد')
                  : Column(
                      children: [
                        for (final a in store.audits.take(8))
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.fact_check_rounded),
                            title: Text('${a.action} • ${a.entityRef}'),
                            subtitle: Text(
                                '${a.userName} • ${a.at.substring(0, a.at.length > 19 ? 19 : a.at.length)}'),
                          ),
                      ],
                    ),
            ),

            SectionCard(
              title: 'حول النظام',
              icon: Icons.info_rounded,
              child: Text(
                'نظام إدارة الخلط والإنتاج — نسخة 2.0\n'
                'يحفظ جميع أعمدة سجل الخلط الأصلي (24 حقلاً) دون حذف أو دمج.\n'
                'السجلات الحالية: ${store.mixings.length} عملية خلط، '
                '${store.movements.length} حركة مخزون، ${store.users.length} مستخدم.',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _customerDialog(RefEntity? existing) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final phone = TextEditingController(text: existing?.ex('phone') ?? '');
    final email = TextEditingController(text: existing?.ex('email') ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(existing == null ? 'عميل جديد' : 'تعديل عميل'),
        content: SizedBox(
          width: 400,
          child: ListView(shrinkWrap: true, children: [
            TextField(
                controller: name,
                decoration: const InputDecoration(labelText: 'اسم العميل')),
            const SizedBox(height: 10),
            TextField(
                controller: phone,
                decoration: const InputDecoration(labelText: 'الهاتف')),
            const SizedBox(height: 10),
            TextField(
                controller: email,
                decoration: const InputDecoration(labelText: 'البريد الإلكتروني')),
          ]),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حفظ')),
        ],
      ),
    );
    if (ok != true || name.text.trim().isEmpty) return;
    final e = existing?.copy() ??
        RefEntity(id: newId(), kind: RefKind.customer);
    e.name = name.text.trim();
    e.setEx('phone', phone.text.trim());
    e.setEx('email', email.text.trim());
    if (existing == null) {
      store.addRef(e);
    } else {
      store.updateRef(e);
    }
  }

  Future<void> _userDialog(AppUser? existing) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final username = TextEditingController(text: existing?.username ?? '');
    final password = TextEditingController();
    var role = existing?.role ?? 'مدخل البيانات';
    var active = existing?.isActive ?? true;
    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setS) => AlertDialog(
          title: Text(existing == null ? 'مستخدم جديد' : 'تعديل مستخدم'),
          content: SizedBox(
            width: 400,
            child: ListView(shrinkWrap: true, children: [
              TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'الاسم الكامل')),
              const SizedBox(height: 10),
              TextField(
                  controller: username,
                  decoration: const InputDecoration(labelText: 'اسم المستخدم')),
              const SizedBox(height: 10),
              TextField(
                controller: password,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: existing == null
                      ? 'كلمة المرور'
                      : 'كلمة مرور جديدة (اتركها فارغة للإبقاء)',
                ),
              ),
              const SizedBox(height: 10),
              StringDropdown(
                label: 'الصلاحية',
                value: role,
                options: kRoles,
                allowEmpty: false,
                onChanged: (v) => setS(() => role = v),
              ),
              SwitchListTile(
                title: const Text('مفعّل'),
                value: active,
                onChanged: (v) => setS(() => active = v),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                if (name.text.trim().isEmpty ||
                    username.text.trim().isEmpty) {
                  _msg('الاسم واسم المستخدم مطلوبان');
                  return;
                }
                final isNew = existing == null;
                final u = existing?.copy() ??
                    AppUser(id: newId(), name: '', username: '', password: '');
                u.name = name.text.trim();
                u.username = username.text.trim();
                if (password.text.isNotEmpty) u.password = password.text;
                if (isNew && u.password.isEmpty) u.password = '1234';
                u.role = role;
                u.isActive = active;
                if (isNew) {
                  store.users.add(u);
                  store.audit('إضافة مستخدم', 'المستخدمون', u.name, u.role);
                } else {
                  final i = store.users.indexWhere((x) => x.id == u.id);
                  store.users[i] = u;
                  store.audit('تعديل مستخدم', 'المستخدمون', u.name, u.role);
                }
                store.persist();
                Navigator.pop(context);
              },
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore() async {
    final files = await store.backupFiles();
    if (!mounted) return;
    if (files.isEmpty) {
      _msg('لا توجد نسخ احتياطية محفوظة بعد');
      return;
    }
    final chosen = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('اختر نسخة احتياطية'),
        content: SizedBox(
          width: 520,
          child: ListView(
            shrinkWrap: true,
            children: files
                .map((p) => ListTile(
                      leading: const Icon(Icons.backup_rounded),
                      title: Text(p.split('\\').last),
                      subtitle: Text(p),
                      onTap: () => Navigator.pop(context, p),
                    ))
                .toList(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إلغاء')),
        ],
      ),
    );
    if (chosen == null) return;
    if (!await _confirm('استعادة النسخة؟',
        'سيتم استبدال البيانات الحالية بمحتوى النسخة المختارة.')) {
      return;
    }
    final done = await store.restoreFromFile(chosen);
    _msg(done ? 'تمت الاستعادة بنجاح' : 'فشلت الاستعادة');
  }
}
