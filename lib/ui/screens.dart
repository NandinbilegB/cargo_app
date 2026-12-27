import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../domain/rules.dart';
import '../session.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.register});
  final bool register;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final name = TextEditingController();
  final phone = TextEditingController();
  final pass = TextEditingController();
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    pass.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final s = context.read<Session>();
    var e = widget.register
        ? await s.repo.register(name.text, phone.text, pass.text)
        : null;
    e ??= await s.login(phone.text, pass.text);
    if (mounted) setState(() => error = e);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          if (widget.register)
            TextField(controller: name,
                decoration: const InputDecoration(labelText: 'Нэр')),
          TextField(controller: phone, keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Утас')),
          TextField(controller: pass, obscureText: true,
              decoration: const InputDecoration(labelText: 'Нууц үг')),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 16),
          FilledButton(onPressed: submit,
              child: Text(widget.register ? 'Бүртгүүлэх' : 'Нэвтрэх')),
          TextButton(
              onPressed: () =>
                  context.go(widget.register ? '/login' : '/register'),
              child: Text(widget.register ? 'Нэвтрэх' : 'Бүртгүүлэх')),
        ]),
      );
}

class ListScreen extends StatelessWidget {
  const ListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(
        title: Text(s.role == Role.admin ? 'Админ' : 'Миний ачаа'),
        actions: [
          IconButton(onPressed: s.logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: Center(child: Text('Сайн байна уу, ${s.user?['name'] ?? ''}')),
    );
  }
}
