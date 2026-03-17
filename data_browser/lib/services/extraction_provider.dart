import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:data_browser/models/saved_files.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'api_services.dart';

class ExtractionProvider extends ChangeNotifier {
  String? _htmlContent;
  String? _savedFileName;
  bool _loading = false;
  String? _error;

  List<SavedFile> _savedFiles = [];
  Box? _savedFilesBox;

  List<SavedFile> get savedFiles => _savedFiles;

  String? get htmlContent => _htmlContent;
  String? get savedFileName => _savedFileName;

  String? get lastScrapedFilename => _savedFileName;

  bool get isLoading => _loading;
  String? get error => _error;

  Future<void> fetchHtml(String url) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${ApiService.baseUrl}/fetch-html"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url}),
      );

      if (response.statusCode != 200) {
        throw Exception("Failed to fetch HTML (${response.statusCode})");
      }

      final data = jsonDecode(response.body);

      _htmlContent = data['html_content'] ?? "<p>No HTML content</p>";

      final savedPath = data['saved_file'] as String?;
      if (savedPath != null) {
        _savedFileName = savedPath.split('/').last;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String> convertFile(String type, {String? savePath}) async {
    if (_savedFileName == null) {
      throw Exception("No saved HTML file to convert");
    }

    final endpoint = type == "pdf" ? "/convert-to-pdf" : "/convert-docx";

    final response = await http.post(
      Uri.parse("${ApiService.baseUrl}$endpoint"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"filename": _savedFileName}),
    );

    if (response.statusCode != 200) {
      throw Exception("Conversion failed (${response.statusCode})");
    }

    String fileName;
    final contentDisposition = response.headers['content-disposition'];
    if (contentDisposition != null &&
        contentDisposition.contains("filename=")) {
      fileName = contentDisposition.split("filename=").last.replaceAll('"', '');
    } else {
      fileName =
          "web_extraction_${DateTime.now().millisecondsSinceEpoch}.$type";
    }

    String filePath;
    if (savePath != null) {
      filePath = savePath;
    } else {
      Directory directory;

      if (Platform.isAndroid) {
        directory = (await getExternalStorageDirectory())!;

        String newPath = '';
        final paths = directory.path.split("/");
        for (int i = 1; i < paths.length; i++) {
          if (paths[i] == "Android") break;
          newPath += "/${paths[i]}";
        }
        newPath += "/Download";
        directory = Directory(newPath);
      } else if (Platform.isIOS) {
        directory = await getApplicationDocumentsDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      if (!directory.existsSync()) directory.createSync(recursive: true);
      filePath = p.join(directory.path, fileName);
    }

    final file = File(filePath);
    await file.writeAsBytes(response.bodyBytes);

    return filePath;
  }

  void clear() {
    _htmlContent = null;
    _savedFileName = null;
    _error = null;
    notifyListeners();
  }

  Future<void> initSavedFiles() async {
    _savedFilesBox = await Hive.openBox('saved_files');
    _savedFiles =
        (_savedFilesBox!.values
                .map((e) => SavedFile.fromJson(Map<String, dynamic>.from(e)))
                .toList())
            .reversed
            .toList();
    notifyListeners();
  }

  Future<void> addSavedFile(SavedFile file) async {
    await _savedFilesBox!.add(file.toJson());
    _savedFiles.insert(0, file); // add to top of the list
    notifyListeners();
  }

  Future<void> removeSavedFile(SavedFile file) async {
    final key = _savedFilesBox!.keys.firstWhere(
      (k) => _savedFilesBox!.get(k)['path'] == file.path,
      orElse: () => null,
    );
    if (key != null) {
      await _savedFilesBox!.delete(key);
    }
    _savedFiles.remove(file);
    notifyListeners();
  }

  Future<void> fetchTextHtml(String url) async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await http.post(
        Uri.parse("${ApiService.baseUrl}/fetch-text-html"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url}),
      );

      if (response.statusCode != 200) {
        throw Exception("Failed to fetch TEXT HTML (${response.statusCode})");
      }

      final data = jsonDecode(response.body);

      _htmlContent = data['html_content'] ?? "<p>No extracted text</p>";

      final savedPath = data['saved_file'] as String?;
      if (savedPath != null) {
        _savedFileName = savedPath.split('/').last;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> fetchImageHtml(String url) async {
    _loading = true;
    _error = null;
    _htmlContent = null; // Clear previous content immediately
    notifyListeners();

    try {
      final response = await http.post(
        // ENSURE THIS MATCHES YOUR PYTHON @app.post NAME
        Uri.parse("${ApiService.baseUrl}/extract-images"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"url": url}),
      );

      if (response.statusCode != 200) {
        String errorMsg = "Failed to fetch images";
        try {
          final errorData = jsonDecode(response.body);
          errorMsg = errorData['detail'] ?? errorMsg;
        } catch (_) {}
        throw Exception("$errorMsg (${response.statusCode})");
      }

      final data = jsonDecode(response.body);

      _htmlContent = data['html_content'] ?? "<p>No images found</p>";

      final savedPath = data['saved_file'] as String?;
      if (savedPath != null) {
        _savedFileName = savedPath.split('/').last;
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> savePrivateFile({
    required String filename,
    required String type,
    required String localSavePath,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final idToken = await user.getIdToken();
      // ignore: avoid_print
      print("DEBUG ID TOKEN: $idToken");
      final response = await http.post(
        Uri.parse("${ApiService.baseUrl}/convert-private"),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $idToken",
        },
        body: jsonEncode({"filename": filename, "type": type}),
      );

      if (response.statusCode == 200) {
        final file = File(localSavePath);
        await file.writeAsBytes(response.bodyBytes);
        debugPrint("Encrypted file saved at: $localSavePath");
      } else {
        throw Exception("Server Error: ${response.statusCode}");
      }
    } catch (e) {
      debugPrint("Private Save Error: $e");
      rethrow;
    }
  }

  Future<Uint8List?> decryptLocally(String localPath) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("User not logged in");

      final file = File(localPath);
      if (!await file.exists()) return null;
      final encryptedBytes = await file.readAsBytes();

      final keyBytes = sha256.convert(utf8.encode(user.uid)).bytes;
      final key = enc.Key(Uint8List.fromList(keyBytes));

      final iv = enc.IV(encryptedBytes.sublist(0, 16));
      final ciphertext = encryptedBytes.sublist(16);

      final encrypter = enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
      final decrypted = encrypter.decryptBytes(
        enc.Encrypted(ciphertext),
        iv: iv,
      );

      return Uint8List.fromList(decrypted);
    } catch (e) {
      debugPrint("Local Decryption Failed: $e");
      return null;
    }
  }
}
