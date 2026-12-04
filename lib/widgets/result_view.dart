import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

class ResultView extends StatelessWidget {
  const ResultView({super.key, required this.bytes, required this.fileName});

  final Uint8List bytes;
  final String fileName;

  // يحفظ في مجلد الصور الخاص بالتطبيق على الهاتف، ويُرجع المسار
  Future<String> _save() async {
    final dirs = await getExternalStorageDirectories(type: StorageDirectory.pictures);
    final base = (dirs != null && dirs.isNotEmpty)
        ? dirs.first
        : await getApplicationDocumentsDirectory();
    final folder = Directory('${base.path}/jhim-stars-image');
    await folder.create(recursive: true);
    final file = File('${folder.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(bytes, fit: BoxFit.contain),
        ),
        const SizedBox(height: 12),
        Center(
          child: FilledButton.icon(
            icon: const Icon(Icons.save_alt),
            label: const Text('حفظ الصورة'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final path = await _save();
              messenger.showSnackBar(SnackBar(
                content: Text('تم الحفظ في: $path'),
                duration: const Duration(seconds: 6),
              ));
            },
          ),
        ),
      ],
    );
  }
}
