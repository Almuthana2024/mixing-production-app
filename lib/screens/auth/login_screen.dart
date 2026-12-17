import 'package:flutter/material.dart';

import '../../data/app_store.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.store});
  final AppStore store;
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final username = TextEditingController();
  final password = TextEditingController();
  String? error;
  bool busy = false;

  @override
  void dispose() {
    username.dispose();
    password.dispose();
    super.dispose();
  }

  void _login() {
    setState(() => busy = true);
    final err = widget.store.login(username.text, password.text);
    setState(() {
      busy = false;
      error = err;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.science_outlined, size: 72, color: Color(0xFF0E7C66)),
              const SizedBox(height: 16),
              Text(
                widget.store.factoryName,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const Text('نظام إدارة عمليات الخلط والإنتاج',
                  style: TextStyle(color: Colors.black54)),
              const SizedBox(height: 28),
              TextField(
                controller: username,
                decoration: const InputDecoration(
                  labelText: 'اسم المستخدم',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: password,
                obscureText: true,
                onSubmitted: (_) => _login(),
                decoration: const InputDecoration(
                  labelText: 'كلمة المرور',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Text(error!, style: const TextStyle(color: Colors.red)),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: busy ? null : _login,
                  child: const Text('تسجيل الدخول'),
                ),
              ),
              const SizedBox(height: 16),
              const Card(
                color: Color(0xFFFFF8E1),
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'حسابات تجريبية أولية (كلمة المرور 1234):\n'
                    'admin (مدير النظام) • production (مسؤول الإنتاج) • '
                    'warehouse (مسؤول المستودع) • entry (مدخل البيانات) • reports (مستخدم التقارير)\n'
                    'غيّر كلمات المرور من شاشة المستخدمين قبل الاستخدام الحقيقي.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
