import 'package:flutter/material.dart';

import 'app.dart';
import 'data/app_store.dart';
import 'data/storage_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore(StorageService());
  runApp(MixingApp(store: store));
  // التحميل في الخلفية مع إبقاء شاشة «جارٍ التحميل» حتى اكتماله.
  await store.init();
}
