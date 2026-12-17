import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import '../../widgets/common_widgets.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.store});
  final AppStore store;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'صباح الخير';
    if (h < 18) return 'نهارك سعيد';
    return 'مساء الخير';
  }

  @override
  Widget build(BuildContext context) {
    final s = store;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final low = s.stockRefs().where((e) {
      final min = e.exNum('minStock');
      return min > 0 &&
          s.balanceOf(e.kind == RefKind.oil ? 'oil' : 'material', e.id) <= min;
    }).toList();

    final now = DateTime.now();
    var monthQty = 0.0;
    var monthCount = 0;
    for (final m in s.activeMixings) {
      final d = parseDate(m.mixingDate);
      if (d != null && d.year == now.year && d.month == now.month) {
        monthQty += m.mixedQuantity;
        monthCount++;
      }
    }
    final customersCount = s.activeMixings
        .map((m) => m.customer.trim())
        .where((c) => c.isNotEmpty)
        .toSet()
        .length;

    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Scaffold(
        appBar: AppBar(
          title: const Text('لوحة التحكم'),
          actions: [
            IconButton(
              tooltip: dark ? 'الوضع الفاتح' : 'الوضع الداكن',
              icon: Icon(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: () {
                s.settings['themeMode'] = dark ? 'light' : 'dark';
                s.audit('تغيير المظهر', 'الإعدادات', dark ? 'فاتح' : 'داكن', '');
                s.persist();
              },
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            // ── البطاقة الرئيسية المتدرجة ──────────────────────
            Container(
              decoration: BoxDecoration(
                gradient: AppColors.heroGradient,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.emeraldDeep.withValues(alpha: 0.35),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('$_greeting، ${s.currentUser?.name ?? ''}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(s.factoryName,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 13)),
                          Text(fmtDate(now),
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: const BoxDecoration(
                        gradient: AppColors.goldGradient,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.science_rounded,
                          color: Colors.white, size: 30),
                    ),
                  ]),
                  const SizedBox(height: 20),
                  Row(children: [
                    _heroStat('${fmtNum(s.totalMixedQuantity)} لتر',
                        'إجمالي المخلوط'),
                    _heroDivider(),
                    _heroStat('${s.activeMixings.length}', 'عملية خلط'),
                    _heroDivider(),
                    _heroStat('${fmtNum(monthQty)} لتر', 'هذا الشهر'),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // ── بطاقات المؤشرات ────────────────────────────────
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 1000 ? 4 : 2;
              Widget card(Widget w) => w;
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: cols == 4 ? 1.65 : 1.55,
                children: [
                  card(StatCard(
                    title: 'عمليات الخلط',
                    value: '${s.activeMixings.length}',
                    subtitle: '${s.approvedCount} معتمدة',
                    icon: Icons.science_rounded,
                    color: AppColors.emeraldBright,
                  )),
                  card(StatCard(
                    title: 'الكحول المستخدم',
                    value: '${fmtNum(s.totalUsedAlcohol)} لتر',
                    icon: Icons.bubble_chart_rounded,
                    color: AppColors.sky,
                  )),
                  card(StatCard(
                    title: 'الماء المستخدم',
                    value: '${fmtNum(s.totalUsedWater)} لتر',
                    icon: Icons.water_drop_rounded,
                    color: const Color(0xFF3A86FF),
                  )),
                  card(StatCard(
                    title: 'الزيوت المصروفة فعلياً',
                    value: '${fmtNum(s.totalIssuedOil)} لتر',
                    subtitle: 'صرف معتمد',
                    icon: Icons.opacity_rounded,
                    color: AppColors.gold,
                  )),
                  card(StatCard(
                    title: 'العملاء',
                    value: '$customersCount',
                    icon: Icons.people_rounded,
                    color: AppColors.violet,
                  )),
                  card(StatCard(
                    title: 'هذا الشهر',
                    value: '$monthCount عملية',
                    subtitle: '${fmtNum(monthQty)} لتر',
                    icon: Icons.calendar_month_rounded,
                    color: AppColors.rose,
                  )),
                  card(StatCard(
                    title: 'تنبيهات المخزون',
                    value: '${low.length}',
                    icon: Icons.warning_amber_rounded,
                    color: low.isEmpty ? AppColors.emeraldBright : Colors.red,
                  )),
                  card(StatCard(
                    title: 'سجل التدقيق',
                    value: '${s.audits.length}',
                    subtitle: 'عملية موثّقة',
                    icon: Icons.fact_check_rounded,
                    color: AppColors.emeraldDeep,
                  )),
                ],
              );
            }),
            const SizedBox(height: 16),

            // ── الرسم البياني للإنتاج الشهري ───────────────────
            SectionCard(
              title: 'الإنتاج الشهري',
              subtitle: 'آخر 6 أشهر — الكمية المخلوطة باللتر',
              icon: Icons.bar_chart_rounded,
              child: _MonthlyChart(store: s),
            ),

            // ── مقاييس الخزانات ────────────────────────────────
            SectionCard(
              title: 'استغلال الخزانات',
              subtitle: 'إجمالي المخلوط في كل خزان مقارنة بسعته',
              icon: Icons.storage_rounded,
              child: _TankGauges(store: s),
            ),

            if (low.isNotEmpty)
              SectionCard(
                title: 'مواد تحتاج إعادة طلب',
                subtitle: 'وصلت للحد الأدنى أو دونه',
                icon: Icons.warning_amber_rounded,
                color: Colors.red,
                child: Column(
                  children: [
                    for (final e in low)
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.error_rounded,
                            color: Colors.red),
                        title: Text(e.name),
                        trailing: Text(
                          '${fmtNum(s.balanceOf(e.kind == RefKind.oil ? 'oil' : 'material', e.id))} ${e.unit}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                  ],
                ),
              ),

            // ── أحدث العمليات ──────────────────────────────────
            SectionCard(
              title: 'أحدث عمليات الخلط',
              icon: Icons.history_rounded,
              child: s.sortedMixings.isEmpty
                  ? const Text('لا توجد عمليات بعد')
                  : Column(
                      children: [
                        for (final m in s.sortedMixings.take(5))
                          Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surface
                                  .withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  gradient: AppColors.tealGradient,
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: const Icon(Icons.science_rounded,
                                    color: Colors.white, size: 19),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                        '${m.rnf} ${m.patchNumber}'.trim().isEmpty
                                            ? 'عملية خلط'
                                            : '${m.rnf} / ${m.patchNumber}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(
                                        '${m.customer} • ${m.item} • ${m.mixingDate}${m.isDemo ? ' • تجريبي' : ''}',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurface
                                                .withValues(alpha: 0.55))),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text('${fmtNum(m.mixedQuantity)} ${m.quantityUnit}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w800)),
                                  const SizedBox(height: 4),
                                  StatusPill(status: m.status),
                                ],
                              ),
                            ]),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _heroDivider() => Container(
        width: 1,
        height: 36,
        margin: const EdgeInsets.symmetric(horizontal: 12),
        color: Colors.white.withValues(alpha: 0.22),
      );
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final data = store.monthlyProduction();
    final maxQty = data.fold<double>(
        0, (m, r) => (r[1] as num).toDouble() > m ? (r[1] as num).toDouble() : m);
    return SizedBox(
      height: 170,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (final r in data)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(fmtNum((r[1] as num).toDouble()),
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeOutCubic,
                    height: maxQty == 0
                        ? 4
                        : 8 + 104 * ((r[1] as num).toDouble() / maxQty),
                    margin: const EdgeInsets.symmetric(horizontal: 7),
                    decoration: BoxDecoration(
                      gradient: AppColors.tealGradient,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('${r[0]}'.substring(5),
                      style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.55))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TankGauges extends StatelessWidget {
  const _TankGauges({required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final tanks = store.byKind(RefKind.tank, activeOnly: false);
    if (tanks.isEmpty) return const Text('لا توجد خزانات مسجلة');
    return SizedBox(
      height: 172,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: tanks.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final t = tanks[i];
          final cap = t.exNum('capacity');
          var used = 0.0;
          var count = 0;
          for (final m in store.activeMixings) {
            if (m.tankId == t.id ||
                m.tankNumber == t.name ||
                m.tankNumber == t.code) {
              used += m.mixedQuantity;
              count++;
            }
          }
          final ratio = cap > 0 ? (used / cap).clamp(0.0, 1.0) : 0.0;
          return Container(
            width: 128,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .surface
                  .withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(children: [
              // خزان بصري بمستوى امتلاء
              Container(
                width: 46,
                height: 78,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.45),
                      width: 2),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      height: 74 * ratio,
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            AppColors.emeraldBright,
                            AppColors.goldLight
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(t.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                  overflow: TextOverflow.ellipsis),
              Text(
                  cap > 0
                      ? '${fmtNum(used)} / ${fmtNum(cap)} ${t.unit} • $count عملية'
                      : '$count عملية',
                  style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.55))),
            ]),
          );
        },
      ),
    );
  }
}
