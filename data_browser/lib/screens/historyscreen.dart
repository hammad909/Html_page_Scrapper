import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:pdfx/pdfx.dart';
import 'package:provider/provider.dart';
import '../services/history_provider.dart';
import '../services/extraction_provider.dart';

class FastHistoryScreen extends StatefulWidget {
  const FastHistoryScreen({super.key});

  @override
  State<FastHistoryScreen> createState() => _FastHistoryScreenState();
}

class _FastHistoryScreenState extends State<FastHistoryScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);

    return Scaffold(
      appBar: AppBar(title: const Text("History")),
      body: Consumer<HistoryProvider>(
        builder: (context, historyProvider, _) {
          if (!historyProvider.isReady) {
            return const Center(child: CircularProgressIndicator());
          }

          final historyItems = historyProvider.getAll();

          if (historyItems.isEmpty) {
            return const _NoHistoryPlaceholder();
          }

          return ListView.separated(
            itemCount: historyItems.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = historyItems[index];
              final url = entry["url"]?.toString() ?? "";
              final fileName = entry["name"]?.toString() ?? "Untitled";
              final filePath = entry["path"]?.toString() ?? "";
              final timestamp = entry["time"] as int? ?? 0;

              // Logic to detect if the file is encrypted
              final bool isPrivate = fileName.startsWith("private_");

              final domain = Uri.tryParse(url)?.host ?? url;
              final date = DateTime.fromMillisecondsSinceEpoch(
                timestamp,
              ).toLocal();
              final formattedDate =
                  "${date.day}/${date.month} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}";

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                leading: CircleAvatar(
                  backgroundColor: isPrivate
                      ? Colors.orange.withOpacity(0.1)
                      : Colors.blueGrey.withOpacity(0.1),
                  child: Icon(
                    isPrivate ? Icons.lock_outline : Icons.public,
                    color: isPrivate ? Colors.orange : Colors.blueGrey,
                  ),
                ),
                title: Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      domain,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      formattedDate,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.blueAccent,
                      ),
                    ),
                  ],
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: () =>
                      _confirmDelete(context, historyProvider, index),
                ),
                onTap: () =>
                    _handleFileTap(context, filePath, fileName, isPrivate, url),
              );
            },
          );
        },
      ),
      floatingActionButton: _buildClearAllButton(),
    );
  }

  /// Routes the user to the correct viewing experience
  void _handleFileTap(
    BuildContext context,
    String path,
    String name,
    bool isPrivate,
    String url,
  ) async {
    if (isPrivate) {
      _openPrivateFile(context, path, name);
    } else if (path.isNotEmpty) {
      // Standard public file path - Open with system default app
      final result = await OpenFilex.open(path);
      if (result.type != ResultType.done) {
        _showSnackBar("Cannot open file: ${result.message}", Colors.red);
      }
    } else {
      // No local file? Pop the URL back to the main browser view
      Navigator.pop(context, url);
    }
  }

  /// Decrypts file into RAM and pushes the Private Viewer
  Future<void> _openPrivateFile(
    BuildContext context,
    String path,
    String title,
  ) async {
    // Show loading overlay
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final extractionProvider = context.read<ExtractionProvider>();
      final Uint8List? decryptedBytes = await extractionProvider.decryptLocally(
        path,
      );

      if (!mounted) return;
      Navigator.pop(context); // Remove loading indicator

      if (decryptedBytes != null) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                PrivatePdfViewer(pdfBytes: decryptedBytes, title: title),
          ),
        );
      } else {
        _showSnackBar("Authentication required or file corrupted.", Colors.red);
      }
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      _showSnackBar("Error unlocking file: $e", Colors.red);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message), backgroundColor: color));
  }

  Widget? _buildClearAllButton() {
    return Consumer<HistoryProvider>(
      builder: (context, provider, _) {
        if (!provider.isReady || provider.getAll().isEmpty)
          return const SizedBox.shrink();
        return FloatingActionButton(
          backgroundColor: Colors.redAccent,
          tooltip: 'Clear All',
          child: const Icon(Icons.delete_forever, color: Colors.white),
          onPressed: () => _showClearDialog(context, provider),
        );
      },
    );
  }

  // --- Logic for Delete Dialogs (Keeping your existing logic) ---

  void _confirmDelete(
    BuildContext context,
    HistoryProvider provider,
    int index,
  ) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Delete Entry"),
        content: const Text("Remove this from your history?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              provider.deleteAt(index);
              _showSnackBar("Entry deleted", Colors.green);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }

  Future<void> _showClearDialog(
    BuildContext context,
    HistoryProvider provider,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Clear History'),
        content: const Text(
          'Delete all browsing history? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await provider.clear();
      if (!mounted) return;
      _showSnackBar("History cleared", Colors.green);
    }
  }
}

class _NoHistoryPlaceholder extends StatelessWidget {
  const _NoHistoryPlaceholder();
  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey),
          SizedBox(height: 16),
          Text('No history found', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class PrivatePdfViewer extends StatefulWidget {
  final Uint8List pdfBytes;
  final String title;

  const PrivatePdfViewer({
    super.key,
    required this.pdfBytes,
    required this.title,
  });

  @override
  State<PrivatePdfViewer> createState() => _PrivatePdfViewerState();
}

class _PrivatePdfViewerState extends State<PrivatePdfViewer> {
  late PdfController _pdfController;

  @override
  void initState() {
    super.initState();
    // This is the "Magic": Opening the PDF directly from the bytes in RAM
    _pdfController = PdfController(
      document: PdfDocument.openData(widget.pdfBytes),
    );
  }

  @override
  void dispose() {
    _pdfController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor:
            Colors.orange.shade800, // Visual cue that this is a secure zone
      ),
      body: PdfView(controller: _pdfController, scrollDirection: Axis.vertical),
    );
  }
}
