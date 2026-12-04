import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class AppError implements Exception {
  AppError(this.message);
  final String message;

  @override
  String toString() => message;
}

const Map<String, String> imageSizes = {
  '1024x1024': 'مربع 1024×1024',
  '1536x1024': 'أفقي 1536×1024',
  '1024x1536': 'عمودي 1024×1536',
  'auto': 'تلقائي',
};

const Map<String, String> imageQualities = {
  'low': 'منخفضة (أسرع وأرخص)',
  'medium': 'متوسطة',
  'high': 'عالية',
};

// يتصل التطبيق مباشرة بـ OpenAI بمفتاح المستخدم المحفوظ على هاتفه فقط
class OpenAIClient {
  OpenAIClient(this.apiKey);

  final String apiKey;
  static const String _model = 'gpt-image-1';
  static const Duration _timeout = Duration(seconds: 180);

  Future<Uint8List> generate({
    required String prompt,
    required String size,
    required String quality,
  }) async {
    final response = await _guard(http.post(
      Uri.parse('https://api.openai.com/v1/images/generations'),
      headers: {
        'Authorization': 'Bearer $apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'model': _model,
        'prompt': prompt,
        'size': size,
        'quality': quality,
        'n': 1,
      }),
    ));
    return _imageFrom(response);
  }

  Future<Uint8List> edit({
    required Uint8List image,
    required String prompt,
    required String size,
    required String quality,
  }) async {
    final request = http.MultipartRequest('POST', Uri.parse('https://api.openai.com/v1/images/edits'))
      ..headers['Authorization'] = 'Bearer $apiKey'
      ..fields.addAll({
        'model': _model,
        'prompt': prompt,
        'size': size,
        'quality': quality,
        'n': '1',
      })
      ..files.add(http.MultipartFile.fromBytes(
        'image',
        image,
        filename: 'input.png',
        contentType: MediaType('image', 'png'),
      ));

    final streamed = await _guard(request.send().then(http.Response.fromStream));
    return _imageFrom(streamed);
  }

  Future<T> _guard<T>(Future<T> future) async {
    try {
      return await future.timeout(_timeout);
    } catch (_) {
      throw AppError('تعذّر الاتصال بالخدمة. تحقق من الإنترنت وحاول مجددًا.');
    }
  }

  Uint8List _imageFrom(http.Response response) {
    if (response.statusCode != 200) throw AppError(_errorMessage(response.statusCode));
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final list = data['data'] as List<dynamic>?;
    final b64 = (list == null || list.isEmpty)
        ? null
        : (list.first as Map<String, dynamic>)['b64_json'] as String?;
    if (b64 == null) throw AppError('لم تُرجع الخدمة صورة. حاول مرة أخرى.');
    return base64Decode(b64);
  }

  String _errorMessage(int status) {
    switch (status) {
      case 401:
        return 'المفتاح غير صحيح أو منتهٍ. راجعه من الإعدادات.';
      case 403:
        return 'حسابك لا يملك صلاحية استخدام هذا النموذج.';
      case 429:
        return 'تجاوزت حد الاستخدام أو الرصيد. حاول لاحقًا أو راجع حسابك.';
      case 400:
      case 422:
        return 'رفضت الخدمة الطلب. غيّر الوصف أو الصورة وحاول مجددًا.';
      default:
        return 'حدث خطأ من الخدمة ($status). حاول مرة أخرى.';
    }
  }
}
