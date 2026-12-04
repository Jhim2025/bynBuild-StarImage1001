import 'package:flutter/material.dart';
import '../key_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _ctrl = TextEditingController();
  bool _hasKey = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    KeyStore.read().then((key) {
      if (mounted) setState(() => _hasKey = key != null);
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _ctrl.text.trim();
    if (key.length < 20) {
      setState(() => _message = 'المفتاح قصير جدًا. الصقه كاملًا من حسابك لدى OpenAI.');
      return;
    }
    await KeyStore.save(key);
    _ctrl.clear();
    if (!mounted) return;
    setState(() {
      _hasKey = true;
      _message = 'تم حفظ المفتاح على هذا الهاتف.';
    });
  }

  Future<void> _clear() async {
    await KeyStore.clear();
    if (!mounted) return;
    setState(() {
      _hasKey = false;
      _message = 'تم حذف المفتاح من هذا الهاتف.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('الإعدادات', style: theme.textTheme.titleLarge),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: Icon(_hasKey ? Icons.check_circle : Icons.key_off_outlined),
            title: Text(_hasKey ? 'المفتاح محفوظ على هذا الهاتف' : 'لا يوجد مفتاح محفوظ'),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          obscureText: true,
          textDirection: TextDirection.ltr,
          decoration: const InputDecoration(
            labelText: 'مفتاح OpenAI API',
            helperText: 'يُحفظ مشفرًا على هذا الهاتف فقط، ولا يُرسل إلا إلى OpenAI.',
            helperMaxLines: 2,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _save,
          icon: const Icon(Icons.save_outlined),
          label: const Text('حفظ المفتاح'),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _clear,
          icon: const Icon(Icons.delete_outline),
          label: const Text('حذف المفتاح'),
        ),
        if (_message != null) ...[
          const SizedBox(height: 12),
          Text(_message!),
        ],
        const SizedBox(height: 24),
        Text(
          'التوليد والتعديل يُحاسبان على حسابك لدى OpenAI، ولا يتضمن التطبيق أي مفتاح أو إعلانات أو تسجيل دخول.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
