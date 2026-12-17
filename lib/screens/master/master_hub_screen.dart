import 'package:flutter/material.dart';

import '../../data/app_store.dart';
import '../../data/model/master_data.dart';
import 'master_list_screen.dart';

/// مركز البيانات الأساسية: بطاقة مستقلة لكل نوع بيانات مرجعية.
class MasterHubScreen extends StatelessWidget {
  const MasterHubScreen({super.key, required this.store});
  final AppStore store;

  IconData _icon(RefKind k) {
    switch (k) {
      case RefKind.warehouse:
        return Icons.warehouse_outlined;
      case RefKind.oil:
        return Icons.opacity_outlined;
      case RefKind.customer:
        return Icons.people_outline;
      case RefKind.tank:
        return Icons.storage_outlined;
      case RefKind.item:
        return Icons.category_outlined;
      case RefKind.color:
        return Icons.palette_outlined;
      case RefKind.supplier:
        return Icons.local_shipping_outlined;
      case RefKind.material:
        return Icons.inventory_2_outlined;
      case RefKind.unit:
        return Icons.straighten_outlined;
      case RefKind.packaging:
        return Icons.wine_bar_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('البيانات الأساسية')),
        body: LayoutBuilder(builder: (context, cons) {
          final cols = cons.maxWidth >= 1000 ? 3 : (cons.maxWidth >= 600 ? 2 : 1);
          return GridView.count(
            crossAxisCount: cols,
            padding: const EdgeInsets.all(16),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: cols == 1 ? 3.2 : 2.2,
            children: [
              for (final kind in RefKind.values)
                Card(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MasterListScreen(store: store, kind: kind),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(children: [
                            Icon(_icon(kind),
                                size: 34,
                                color: Theme.of(context).colorScheme.primary),
                            const Spacer(),
                            Chip(
                              label: Text(
                                  '${store.byKind(kind, activeOnly: false).length} سجل'),
                            ),
                          ]),
                          const SizedBox(height: 10),
                          Text('إدارة ${kind.title}',
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const Text('اضغط للعرض والإضافة والتعديل',
                              style: TextStyle(color: Colors.black54, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      ),
    );
  }
}
