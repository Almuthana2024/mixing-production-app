import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../widgets/common_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final factoryCtrl = TextEditingController(text: widget.store.factoryName);
  late final unitCtrl = TextEditingController(text: widget.store.settings['defaultUnit'] ?? 'لتر');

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
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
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
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('الإعدادات')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              title: 'بيانات المنشأة',
              icon: Icons.factory_outlined,
              child: Column(children: [
                fieldsGrid(context, [
                  TextField(
                    controller: factoryCtrl,
                    enabled: isAdmin,
                    decoration: fieldDecoration('اسم المنشأة / المصنع'),
                  ),
                  TextField(
                    controller: unitCtrl,
                    enabled: isAdmin,
                    decoration: fieldDecoration('الوحدة الافتراضية للكميات'),
                  ),
                ]),
                const SizedBox(height: 12),
                if (isAdmin)
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      onPressed: () {
                        store.settings['factoryName'] = factoryCtrl.text.trim();
                        store.settings['defaultUnit'] = unitCtrl.text.trim();
                        store.audit('تعديل إعدادات', 'الإعدادات', factoryCtrl.text.trim(), '');
                        store.persist();
                        _msg('تم حفظ الإعدادات');
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('حفظ الإعدادات'),
                    ),
                  )
                else
                  const Text('تعديل الإعدادات لمدير النظام فقط'),
              ]),
            ),
            SectionCard(
              title: 'البيانات والنسخ الاحتياطي',
              icon: Icons.backup_outlined,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text(
                  'تُحفظ البيانات محلياً في قاعدة JSON داخل مجلد مستندات التطبيق. '
                  'النسخة الاحتياطية ملف JSON كامل يمكن استعادته من القائمة التالية.',
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 10, runSpacing: 10, children: [
                  FilledButton.icon(
                    onPressed: isAdmin
                        ? () async {
                            final p = await store.backupNow();
                            _msg('تم إنشاء النسخة الاحتياطية: $p');
                          }
                        : null,
                    icon: const Icon(Icons.backup_outlined),
                    label: const Text('إنشاء نسخة احتياطية الآن'),
                  ),
                  OutlinedButton.icon(
                    onPressed: isAdmin ? _restore : null,
                    icon: const Icon(Icons.restore_outlined),
                    label: const Text('استعادة نسخة احتياطية'),
                  ),
                ]),
                const SizedBox(height: 16),
                const Text(
                  'تظهر النسخ الاحتياطية المتاحة عند اختيار «استعادة نسخة احتياطية».',
                  style: TextStyle(color: Colors.black54),
                ),
              ]),
            ),
            SectionCard(
              title: 'البيانات التجريبية',
              icon: Icons.science_outlined,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text(
                  'عند أول تشغيل تُنشأ بيانات تجريبية مُميّزة بوضوح (شارات «تجريبي») لاختبار النظام. '
                  'لا تُخلط بالبيانات الحقيقية ويمكن حذفها من هنا في أي وقت. '
                  'المستخدمون التجريبيون: admin / production / warehouse / entry / reports وكلمة المرور 1234 — غيّرها فوراً بعد الإنتاج.',
                ),
                const SizedBox(height: 12),
                Wrap(spacing: 10, children: [
                  OutlinedButton.icon(
                    onPressed: isAdmin
                        ? () async {
                            if (await _confirm(
                              'حذف البيانات التجريبية؟',
                              'سيتم حذف كل السجلات المميّزة كتجريبية نهائياً، ولن تتأثر البيانات الحقيقية.',
                            )) {
                              store.clearDemo();
                              _msg('تم حذف البيانات التجريبية');
                            }
                          }
                        : null,
                    icon: const Icon(Icons.cleaning_services_outlined),
                    label: const Text('حذف البيانات التجريبية'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    onPressed: isAdmin
                        ? () async {
                            if (await _confirm(
                              'إعادة تهيئة النظام؟',
                              'سيتم حذف كل البيانات الحالية وإعادة إنشاء البيانات التجريبية فقط!',
                            )) {
                              store.resetAll();
                              _msg('تمت إعادة التهيئة — سجّل الدخول بـ admin / 1234');
                            }
                          }
                        : null,
                    icon: const Icon(Icons.restart_alt),
                    label: const Text('إعادة تهيئة (خطر)'),
                  ),
                ]),
              ]),
            ),
            SectionCard(
              title: 'حول النظام',
              icon: Icons.info_outline,
              child: Text(
                'نظام إدارة الخلط والإنتاج — نسخة 1.0.0\n'
                'يحفظ جميع أعمدة سجل الخلط الأصلي (24 حقلاً) دون حذف أو دمج، '
                'ويدير المستودعات والزيوت والعملاء والخزانات والأصناف والألوان والموردين والمواد ووحدات القياس والعبوات والمستخدمين. '
                'صرف المخزون لا يتم تلقائياً من نسب التركيز، بل عند اعتماد الصرف صراحة.\n'
                'عدد السجلات الحالي: ${store.refs.length} مرجعي، ${store.mixings.length} عملية خلط، '
                '${store.movements.length} حركة مخزون، ${store.audits.length} سجل تدقيق.',
              ),
            ),
            const SizedBox(height: 24),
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
        title: const Text('اختر نسخة احتياطية للاستعادة'),
        content: SizedBox(
          width: 520,
          child: ListView(
            shrinkWrap: true,
            children: files
                .map((p) => ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: Text(p.split('\\').last),
                      subtitle: Text(p),
                      onTap: () => Navigator.pop(context, p),
                    ))
                .toList(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        ],
      ),
    );
    if (chosen == null) return;
    final ok = await _confirm(
      'استعادة النسخة؟',
      'سيتم استبدال البيانات الحالية بمحتوى النسخة الاحتياطية المختارة.',
    );
    if (!ok) return;
    final done = await store.restoreFromFile(chosen);
    _msg(done ? 'تمت الاستعادة بنجاح' : 'فشلت الاستعادة: الملف تالف أو غير متوافق');
  }
}
