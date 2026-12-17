import 'package:flutter/material.dart';

import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final s = store;
    final low = s.stockRefs().where((e) {
      final min = e.exNum('minStock');
      return min > 0 && s.balanceOf(e.kind == RefKind.oil ? 'oil' : 'material', e.id) <= min;
    }).toList();

    final monthly = s.monthlyProduction();
    final maxQty = monthly.fold<double>(0, (m, r) => r[1] is num && (r[1] as num).toDouble() > m ? (r[1] as num).toDouble() : m);

    final tankStats = s.tankUsage();

    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'لوحة التحكم — ${s.factoryName}',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'مرحباً ${s.currentUser?.name ?? ''} (${s.currentUser?.role ?? ''})',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, c) {
            final cols = c.maxWidth >= 1000 ? 4 : (c.maxWidth >= 600 ? 2 : 1);
            final cards = <Widget>[
              StatCard(
                title: 'إجمالي عمليات الخلط',
                value: '${s.activeMixings.length}',
                subtitle: '${s.approvedCount} عملية معتمدة',
                icon: Icons.science_outlined,
              ),
              StatCard(
                title: 'إجمالي الكميات المخلوطة',
                value: fmtNum(s.totalMixedQuantity),
                unit: 'لتر',
                icon: Icons.local_drink_outlined,
                color: Colors.indigo,
              ),
              StatCard(
                title: 'كمية الكحول المستخدمة',
                value: fmtNum(s.totalUsedAlcohol),
                unit: 'لتر',
                icon: Icons.bubble_chart_outlined,
                color: Colors.teal,
              ),
              StatCard(
                title: 'كمية الماء المستخدمة',
                value: fmtNum(s.totalUsedWater),
                unit: 'لتر',
                icon: Icons.water_drop_outlined,
                color: Colors.blue,
              ),
              StatCard(
                title: 'زيوت مصروفة فعلياً (صرف معتمد)',
                value: fmtNum(s.totalIssuedOil),
                unit: 'لتر',
                icon: Icons.opacity_outlined,
                color: Colors.deepOrange,
                subtitle: 'من حركات الصرف المرتبطة بعمليات معتمدة فقط',
              ),
              StatCard(
                title: 'عدد العملاء',
                value: '${s.byKind(RefKind.customer).length}',
                icon: Icons.people_outline,
                color: Colors.purple,
              ),
              StatCard(
                title: 'عدد الأصناف / المنتجات',
                value: '${s.byKind(RefKind.item).length}',
                icon: Icons.category_outlined,
                color: Colors.brown,
              ),
              StatCard(
                title: 'تنبيهات انخفاض المخزون',
                value: '${low.length}',
                icon: Icons.warning_amber_outlined,
                color: low.isEmpty ? Colors.green : Colors.red,
              ),
            ];
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: cols == 1 ? 2.6 : 1.9,
              children: cards,
            );
          }),
          const SizedBox(height: 16),
          SectionCard(
            title: 'الإنتاج الشهري (آخر 6 أشهر)',
            icon: Icons.bar_chart_outlined,
            child: Column(
              children: [
                for (final r in monthly)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(children: [
                      SizedBox(width: 84, child: Text('${r[0]}')),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: maxQty == 0 ? 0 : (r[1] as num).toDouble() / maxQty,
                          minHeight: 14,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text('${fmtNum((r[1] as num).toDouble())} لتر (${r[2]} عملية)'),
                    ]),
                  ),
              ],
            ),
          ),
          SectionCard(
            title: 'إحصائيات استخدام الخزانات',
            icon: Icons.storage_outlined,
            child: tankStats.isEmpty
                ? const Text('لا توجد عمليات مسجلة بعد')
                : Column(
                    children: [
                      for (final t in tankStats)
                        ListTile(
                          leading: const Icon(Icons.storage_outlined),
                          title: Text(t.label),
                          trailing: Text('${t.count} عملية • ${fmtNum(t.totalQty)} لتر'),
                        ),
                    ],
                  ),
          ),
          if (low.isNotEmpty)
            SectionCard(
              title: 'مواد تحتاج إعادة طلب',
              icon: Icons.warning_amber_outlined,
              child: Column(
                children: [
                  for (final e in low)
                    ListTile(
                      leading: const Icon(Icons.error_outline, color: Colors.red),
                      title: Text(e.name),
                      trailing: Text(
                          'الرصيد ${fmtNum(s.balanceOf(e.kind == RefKind.oil ? 'oil' : 'material', e.id))} ${e.unit}'),
                    ),
                ],
              ),
            ),
          SectionCard(
            title: 'أحدث عمليات الخلط',
            icon: Icons.history_outlined,
            child: s.sortedMixings.isEmpty
                ? const Text('لا توجد عمليات بعد — ابدأ من «تسجيل عملية خلط»')
                : Column(
                    children: [
                      for (final m in s.sortedMixings.take(5))
                        ListTile(
                          leading: const Icon(Icons.science_outlined),
                          title: Text(
                              '${m.rnf} ${m.patchNumber}'.trim().isEmpty ? 'عملية خلط' : '${m.rnf} / ${m.patchNumber}'),
                          subtitle: Text('${m.customer} • ${m.item} • ${m.mixingDate} • ${m.status}${m.isDemo ? ' • تجريبي' : ''}'),
                          trailing: Text('${fmtNum(m.mixedQuantity)} ${m.quantityUnit}'),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
