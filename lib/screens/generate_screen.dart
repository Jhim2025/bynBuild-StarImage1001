import 'package:flutter/material.dart';
import '../api/openai_client.dart';
import '../key_store.dart';
import '../widgets/result_view.dart';
import 'settings_screen.dart';

class GenerateScreen extends StatefulWidget {
  const GenerateScreen({super.key});

  @override
  State<GenerateScreen> createState() => _GenerateScreenState();
}

class _GenerateScreenState extends State<GenerateScreen> {
  final TextEditingController _prompt = TextEditingController();
  String _size = 'square-default';
  String _quality = 'medium';
  bool _busy = false;
  String? _error;
  ResultView? _result;

  @override
  void initState() {
    super.initState();
    _size = imageSizes.keys.first;
  }

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    final text = _prompt.text.trim();
    if (text.length < 3) {
      setState(() => _error = 'اكتب وصفًا من 3 أحرف على الأقل.');
      return;
    }
    final key = await KeyStore.read();
    if (key == null) {
      setState(() => _error = 'أضف مفتاح OpenAI من الإعدادات أولًا.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _result = null;
    });
    try {
      final bytes = await OpenAIClient(key).generate(prompt: text, size: _size, quality: _quality);
      if (!mounted) return;
      setState(() {
        _result = ResultView(
          bytes: bytes,
          fileName: 'jhim-${DateTime.now().millisecondsSinceEpoch}.png',
        );
      });
    } on AppError catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('صف الصورة التي تريدها', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _prompt,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: const InputDecoration(
            hintText: 'مثال: قطة فضائية ترتدي خوذة، بأسلوب رقمي ملوّن',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _size,
          decoration: const InputDecoration(labelText: 'المقاس', border: OutlineInputBorder()),
          items: [
            for (final e in imageSizes.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _size = v ?? _size),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          value: _quality,
          decoration: const InputDecoration(labelText: 'الجودة', border: OutlineInputBorder()),
          items: [
            for (final e in imageQualities.entries) DropdownMenuItem(value: e.key, child: Text(e.value)),
          ],
          onChanged: (v) => setState(() => _quality = v ?? _quality),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: _busy ? null : _generate,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.auto_awesome),
          label: Text(_busy ? 'جارٍ التوليد… قد يستغرق دقيقة' : 'ولّد الصورة'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (_error!.contains('الإعدادات'))
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
              child: const Text('فتح الإعدادات'),
            ),
        ],
        if (_result != null) ...[
          const SizedBox(height: 20),
          _result!,
        ],
      ],
    );
  }
}
