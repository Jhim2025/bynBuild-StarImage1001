import 'dart:typed_data';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import '../api/openai_client.dart';
import '../key_store.dart';
import '../widgets/result_view.dart';
import 'settings_screen.dart';

class EditScreen extends StatefulWidget {
  const EditScreen({super.key});

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  final TextEditingController _prompt = TextEditingController();
  Uint8List? _image;
  String? _imageName;
  String _size = imageSizes.keys.first;
  String _quality = 'medium';
  bool _busy = false;
  String? _error;
  ResultView? _result;

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final file = await openFile(acceptedTypeGroups: [
      XTypeGroup(label: 'images', mimeTypes: ['image/png', 'image/jpeg', 'image/webp']),
    ]);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) {
      setState(() => _error = 'حجم الصورة يتجاوز 10 ميغابايت.');
      return;
    }
    setState(() {
      _image = bytes;
      _imageName = file.name;
      _error = null;
      _result = null;
    });
  }

  Future<void> _edit() async {
    final text = _prompt.text.trim();
    final image = _image;
    if (image == null) {
      setState(() => _error = 'ارفع صورة أولًا.');
      return;
    }
    if (text.length < 3) {
      setState(() => _error = 'اكتب التعديل المطلوب من 3 أحرف على الأقل.');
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
      final bytes = await OpenAIClient(key).edit(
        image: image,
        prompt: text,
        size: _size,
        quality: _quality,
      );
      if (!mounted) return;
      setState(() {
        _result = ResultView(
          bytes: bytes,
          fileName: 'jhim-edit-${DateTime.now().millisecondsSinceEpoch}.png',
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
        Text('عدّل صورة من هاتفك', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _busy ? null : _pickImage,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(_imageName == null ? 'اختر صورة' : 'الصورة: $_imageName'),
        ),
        if (_image != null) ...[
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(_image!, height: 200, fit: BoxFit.contain),
          ),
        ],
        const SizedBox(height: 12),
        TextField(
          controller: _prompt,
          minLines: 2,
          maxLines: 5,
          maxLength: 1000,
          decoration: const InputDecoration(
            hintText: 'مثال: غيّر الخلفية إلى شاطئ عند الغروب',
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
          onPressed: _busy ? null : _edit,
          icon: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.edit),
          label: Text(_busy ? 'جارٍ التعديل… قد يستغرق دقيقة' : 'نفّذ التعديل'),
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
