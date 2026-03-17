import 'dart:io';
import 'package:data_browser/helpers/pdf_private_view.dart';
import 'package:data_browser/models/saved_files.dart';
import 'package:data_browser/services/extraction_provider.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

class SavedResultsScreen extends StatefulWidget {
  const SavedResultsScreen({super.key});

  @override
  State<SavedResultsScreen> createState() => _SavedResultsScreenState();
}

class _SavedResultsScreenState extends State<SavedResultsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ExtractionProvider>(context, listen: false).initSavedFiles();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Saved Results"), centerTitle: true),
      body: Consumer<ExtractionProvider>(
        builder: (context, provider, _) {
          final files = provider.savedFiles;

          if (files.isEmpty) {
            return const Center(
              child: Text("No saved files", style: TextStyle(fontSize: 16)),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: files.length,
            itemBuilder: (context, index) {
              final file = files[index];
              final fileName = file.path.split("/").last;

              final bool isPrivate = fileName.contains("private_");

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  title: Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    "${file.type.toUpperCase()} • Saved: ${file.savedAt.toLocal().toString().split(".").first}",
                  ),
                  leading: Icon(
                    isPrivate
                        ? Icons.lock_outline
                        : (file.type == "pdf"
                              ? Icons.picture_as_pdf
                              : Icons.description),
                    color: isPrivate
                        ? Colors.indigo
                        : Theme.of(context).colorScheme.primary,
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(
                          isPrivate ? Icons.visibility : Icons.open_in_new,
                        ),
                        tooltip: isPrivate ? "Decrypt & View" : "Open File",
                        onPressed: () =>
                            _handleOpenFile(context, provider, file, isPrivate),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () =>
                            _confirmDelete(context, provider, file),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _handleOpenFile(
    BuildContext context,
    ExtractionProvider provider,
    SavedFile file,
    bool isPrivate,
  ) async {
    if (!await File(file.path).exists()) {
      // ignore: use_build_context_synchronously
      _showError(context, "File not found on device.");
      return;
    }

    if (isPrivate) {
      // --- PRIVATE WORKFLOW ---
      // ignore: use_build_context_synchronously
      _showLoadingDialog(context);

      final decryptedData = await provider.decryptLocally(file.path);

      if (context.mounted) Navigator.pop(context); // Close loading

      if (decryptedData != null) {
        if (file.type == "pdf") {
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PrivatePdfViewer(
                  data: decryptedData,
                  title: file.path.split("/").last,
                ),
              ),
            );
          }
        } else {
          // ignore: use_build_context_synchronously
          _showError(context, "DOCX private viewing is not yet supported.");
        }
      } else {
        // ignore: use_build_context_synchronously
        _showError(context, "Decryption failed. Ensure you are logged in.");
      }
    } else {
      // --- STANDARD WORKFLOW ---
      OpenFilex.open(file.path);
    }
  }

  void _showLoadingDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );
  }

  void _confirmDelete(
    BuildContext context,
    ExtractionProvider provider,
    SavedFile file,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete File"),
        content: const Text("Are you sure you want to delete this file?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _deleteFile(context, provider, file);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteFile(
    BuildContext context,
    ExtractionProvider provider,
    SavedFile file,
  ) async {
    try {
      final fileOnDevice = File(file.path);
      if (await fileOnDevice.exists()) await fileOnDevice.delete();
      await provider.removeSavedFile(file);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("File deleted"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) _showError(context, "Delete failed: $e");
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
