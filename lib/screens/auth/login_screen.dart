import 'package:flutter/material.dart';

import '../../core/theme.dart';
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
    final demoUsers = widget.store.users.where((u) => u.isDemo).toList();
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.heroGradient),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: const BoxDecoration(
                      gradient: AppColors.goldGradient,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.science_rounded,
                        size: 44, color: Colors.white),
                  ),
                  const SizedBox(height: 18),
                  Text(widget.store.factoryName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 25,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('نظام إدارة عمليات الخلط والإنتاج',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75))),
                  const SizedBox(height: 28),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(26),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 30,
                          offset: const Offset(0, 14),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(22),
                    child: Column(children: [
                      TextField(
                        controller: username,
                        decoration: const InputDecoration(
                          labelText: 'اسم المستخدم',
                          prefixIcon: Icon(Icons.person_rounded),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: password,
                        obscureText: true,
                        onSubmitted: (_) => _login(),
                        decoration: const InputDecoration(
                          labelText: 'كلمة المرور',
                          prefixIcon: Icon(Icons.lock_rounded),
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: 12),
                        Text(error!,
                            style: const TextStyle(color: Colors.red)),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: busy ? null : _login,
                          child: const Text('تسجيل الدخول',
                              style: TextStyle(fontSize: 16)),
                        ),
                      ),
                      if (demoUsers.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        const Divider(),
                        const SizedBox(height: 10),
                        const Text('حسابات تجريبية (اضغط للدخول السريع)',
                            style: TextStyle(
                                fontSize: 12, color: Colors.black54)),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final u in demoUsers)
                              ActionChip(
                                avatar: const Icon(Icons.person_rounded, size: 16),
                                label: Text(u.username),
                                onPressed: () {
                                  username.text = u.username;
                                  password.text = '1234';
                                  _login();
                                },
                              ),
                          ],
                        ),
                      ],
                    ]),
                  ),
                  const SizedBox(height: 14),
                  Text('كلمة المرور التجريبية للجميع: 1234 — غيّرها من الإعدادات',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 12)),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
