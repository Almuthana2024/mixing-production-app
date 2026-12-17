import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../data/app_store.dart';
import '../../data/model/mixing.dart';
import '../../services/export_service.dart';
import '../../widgets/common_widgets.dart';
import 'issue_dialog.dart';
import 'mixing_form_screen.dart';
import 'mixing_print_preview.dart';

class MixingLogScreen extends StatefulWidget {
  const MixingLogScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<MixingLogScreen> createState() => _MixingLogScreenState();
}

class _MixingLogScreenState extends State<MixingLogScreen> {
  String query = '';
  String status = '';
  AppStore get store => widget.store;

  List<MixingRecord> get _filtered =>
      store.filterMixings(query: query, status: status);

  Future<void> _openForm([MixingRecord? m]) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => MixingFormScreen(store: store, existing: m)),
    );
    if (changed == true && mounted) setState(() {});
  }

  Future<void> _issue(MixingRecord m) async {
    await showIssueDialog(context, store, m);
    if (mounted) setState(() {});
  }

  Future<void> _delete(MixingRecord m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('حذف العملية؟'),
        content: Text('حذف عملية ${store.mixingRef(m)}؟'),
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
    final err = store.deleteMixing(m);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'تم حذف العملية')));
    setState(() {});
  }

  void _details(MixingRecord m) {
    final audits = store.audits
        .where((a) => a.entity == 'عمليات الخلط' && a.entityRef == store.mixingRef(m))
        .toList();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        builder: (context, scroll) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: ListView(
            controller: scroll,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: Text('عملية ${store.mixingRef(m)}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                ),
                StatusPill(status: m.status),
                if (m.isDemo) ...[
                  const SizedBox(width: 8),
                  const Chip(label: Text('تجريبي'), backgroundColor: Colors.amber),
                ],
              ]),
              const SizedBox(height: 14),
              ...m.toFieldMap().entries.map((e) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(children: [
                      Expanded(child: Text(e.key)),
                      Text(e.value.isEmpty ? '—' : e.value,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ]),
                  )),
              const SizedBox(height: 6),
              Text(
                'المصروف فعلياً: زيت ${fmtNum(m.issuedOilQuantity)} • كحول ${fmtNum(m.issuedAlcoholQuantity)} • ماء ${fmtNum(m.issuedWaterQuantity)} • لون ${fmtNum(m.issuedColorQuantity)}',
                style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.6)),
              ),
              Text(
                'أنشئت بواسطة ${m.createdBy} • آخر تعديل ${m.updatedBy}',
                style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45)),
              ),
              if (audits.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text('سجل التعديلات',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ...audits.map((a) => ListTile(
                      dense: true,
                      title: Text('${a.action} — ${a.userName}'),
                      subtitle: Text('${a.at} ${a.details}'),
                    )),
              ],
              const SizedBox(height: 18),
              Wrap(spacing: 10, runSpacing: 10, children: [
                if (store.can('mixing.edit'))
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _openForm(m);
                    },
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('تعديل'),
                  ),
                if (store.can('mixing.approve') && !m.stockIssued)
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _issue(m);
                    },
                    icon: const Icon(Icons.inventory_2_rounded),
                    label: const Text('اعتماد الصرف'),
                  ),
                if (store.can('mixing.edit'))
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _delete(m);
                    },
                    icon: const Icon(Icons.delete_rounded, color: Colors.red),
                    label: const Text('حذف', style: TextStyle(color: Colors.red)),
                  ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await ExportService(store).exportSingleMixing(m);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('تم التصدير: $p')));
                  },
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('تصدير العملية'),
                ),
              ]),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final records = _filtered;
        return Scaffold(
          appBar: AppBar(
            title: const Text('سجل الخلط'),
            actions: [
              IconButton(
                tooltip: 'معاينة طباعة السجل',
                icon: const Icon(Icons.print_rounded),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        MixingPrintPreview(store: store, records: records),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'تصدير Excel',
                icon: const Icon(Icons.download_rounded),
                onPressed: () async {
                  final p = await ExportService(store).exportMixingLog(records, '');
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('تم تصدير السجل: $p')));
                },
              ),
            ],
          ),
          floatingActionButton: store.can('mixing.create')
              ? FloatingActionButton.extended(
                  onPressed: () => _openForm(),
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('خلطة جديدة',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                )
              : null,
          body: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
              child: SearchPill(
                hint: 'ابحث برقم الدفعة أو العميل أو الزيت أو الباركود…',
                onChanged: (v) => setState(() => query = v.trim()),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: kMixingStatuses.length + 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final s = i == 0 ? '' : kMixingStatuses[i - 1];
                  final label = i == 0 ? 'الكل' : s;
                  final selected = status == s;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setState(() => status = s),
                    labelStyle: TextStyle(
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('${records.length} عملية',
                    style: TextStyle(
                        color: Theme.of(context)
                            .colorScheme
                            .onSurface
                            .withValues(alpha: 0.5))),
              ),
            ),
            Expanded(
              child: records.isEmpty
                  ? const EmptyState(
                      icon: Icons.science_outlined,
                      text: 'لا توجد عمليات مطابقة\nجرّب تغيير البحث أو التصفية')
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                      itemCount: records.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, i) {
                        final m = records[i];
                        return _MixingCard(
                          mixing: m,
                          onTap: () => _details(m),
                        );
                      },
                    ),
            ),
          ]),
        );
      },
    );
  }
}

class _MixingCard extends StatelessWidget {
  const _MixingCard({required this.mixing, required this.onTap});
  final MixingRecord mixing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final m = mixing;
    final title = m.oilName.isNotEmpty ? m.oilName : m.item;
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: const BoxDecoration(
                    gradient: AppColors.tealGradient,
                    borderRadius: BorderRadius.all(Radius.circular(14)),
                  ),
                  child: const Icon(Icons.science_rounded,
                      color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title.isEmpty ? 'عملية خلط' : title,
                          style: const TextStyle(
                              fontWeight: FontWeight.w800, fontSize: 16)),
                      Text(
                          '${m.customer} • ${m.item}'.replaceAll(' • •', ' •'),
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
                    StatusPill(status: '${m.status}${m.isDemo ? ' (تجريبي)' : ''}'),
                  ],
                ),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                _infoChip(Icons.tag_rounded,
                    '${m.rnf} / ${m.patchNumber}'.trim()),
                _infoChip(Icons.calendar_month_rounded, m.mixingDate),
                _infoChip(Icons.storage_rounded, m.tankNumber),
                _infoChip(Icons.local_drink_rounded,
                    '${fmtNum(m.mixedQuantity)} ${m.quantityUnit}'),
                if (m.stockIssued)
                  _infoChip(Icons.inventory_2_rounded, 'تم الصرف'),
              ]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(IconData icon, String text) {
    if (text.trim().isEmpty || text == '/') return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.emerald.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: AppColors.emerald),
        const SizedBox(width: 5),
        Text(text, style: const TextStyle(fontSize: 12)),
      ]),
    );
  }
}
