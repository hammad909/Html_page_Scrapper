import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://192.168.100.53:8000";

  static Future<Map<String, dynamic>> fetchHtml({required String url}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/fetch-html'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
      body: jsonEncode({'url': url}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Fetch failed (${response.statusCode}): ${response.body}',
      );
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
