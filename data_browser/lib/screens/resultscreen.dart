import 'dart:io';
import 'package:data_browser/models/saved_files.dart';
import 'package:data_browser/screens/login_screen.dart';
import 'package:data_browser/screens/savedfilescreen.dart';
import 'package:data_browser/services/extraction_provider.dart';
import 'package:data_browser/models/authentication.dart';
import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';
import 'package:flutter_html/flutter_html.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  bool _savePrivately = false;
  bool _isConverting = false;

  // Animated loading bar controller
  late final AnimationController _loadingBarController;

  @override
  void initState() {
    super.initState();
    _loadingBarController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _loadingBarController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final theme = Theme.of(context);
    final provider = context.watch<ExtractionProvider>();

    if (provider.isLoading) {
      return _LoadingView(controller: _loadingBarController, theme: theme);
    }

    final htmlContent = provider.htmlContent;

    if (htmlContent == null || htmlContent.isEmpty) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          title: const Text('Result'),
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: theme.colorScheme.surface,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 52,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 14),
              Text(
                "No content to display",
                style: TextStyle(
                  fontSize: 16,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              provider.savedFileName ?? 'Extraction Result',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              'Preview',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: theme.colorScheme.surface,
        actions: [
          IconButton(
            icon: Icon(
              Icons.share_outlined,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            onPressed: () => _showComingSoon(context),
            tooltip: 'Share',
          ),
        ],
      ),
      body: Column(
        children: [
          // Thin top divider
          Divider(
            height: 1,
            thickness: 1,
            color: theme.colorScheme.outlineVariant.withOpacity(0.4),
          ),

          Expanded(
            child: Scrollbar(
              thumbVisibility: true,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Html(
                  data: htmlContent,
                  style: {
                    "body": Style(
                      fontSize: FontSize(16),
                      lineHeight: LineHeight.number(1.6),
                      color: theme.colorScheme.onSurface,
                      margin: Margins.zero,
                      padding: HtmlPaddings.zero,
                    ),
                    "img": Style(
                      width: Width(MediaQuery.of(context).size.width),
                      alignment: Alignment.center,
                      padding: HtmlPaddings.symmetric(vertical: 12),
                      display: Display.block,
                    ),
                    "h1,h2,h3": Style(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      margin: Margins.only(top: 20, bottom: 10),
                    ),
                  },
                ),
              ),
            ),
          ),

          _buildActionPanel(context, provider, authProvider, theme),
        ],
      ),
    );
  }

  Widget _buildActionPanel(
    BuildContext context,
    ExtractionProvider provider,
    AuthProvider auth,
    ThemeData theme,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withOpacity(0.4),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Privacy toggle row
          GestureDetector(
            onTap: () {
              final newVal = !_savePrivately;
              if (newVal && !auth.isAuthenticated) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                );
              } else {
                setState(() => _savePrivately = newVal);
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: _savePrivately
                    ? Colors.indigo.shade900.withOpacity(0.08)
                    : theme.colorScheme.surfaceContainerHighest.withOpacity(
                        0.5,
                      ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _savePrivately
                      ? Colors.indigo.shade900.withOpacity(0.3)
                      : theme.colorScheme.outlineVariant.withOpacity(0.4),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _savePrivately
                        ? Icons.lock_rounded
                        : Icons.lock_open_rounded,
                    size: 18,
                    color: _savePrivately
                        ? Colors.indigo.shade700
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Encrypt & Save Privately',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _savePrivately
                                ? Colors.indigo.shade700
                                : theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          _savePrivately
                              ? 'File will be encrypted before saving'
                              : 'Save without encryption',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _savePrivately,
                    onChanged: (val) {
                      if (val && !auth.isAuthenticated) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      } else {
                        setState(() => _savePrivately = val);
                      }
                    },
                    activeColor: Colors.indigo.shade700,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Export buttons row
          Row(
            children: [
              Expanded(
                child: _ExportButton(
                  label: 'PDF',
                  icon: _savePrivately
                      ? Icons.lock_outline
                      : Icons.picture_as_pdf_rounded,
                  color: _savePrivately
                      ? Colors.indigo.shade900
                      : Colors.red.shade700,
                  isLoading: _isConverting,
                  onPressed: () => _handleSave(context, provider, type: "pdf"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ExportButton(
                  label: 'DOCX',
                  icon: _savePrivately
                      ? Icons.lock_outline
                      : Icons.description_rounded,
                  color: _savePrivately
                      ? Colors.indigo.shade900
                      : Colors.blue.shade700,
                  isLoading: _isConverting,
                  onPressed: () => _handleSave(context, provider, type: "docx"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _handleSave(
    BuildContext context,
    ExtractionProvider provider, {
    required String type,
  }) async {
    setState(() => _isConverting = true);

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          PopScope(canPop: false, child: _ConvertingDialog(type: type)),
    );

    try {
      Directory? directory;
      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!directory.existsSync()) {
          directory = await getExternalStorageDirectory();
        }
      } else {
        directory = await getApplicationDocumentsDirectory();
      }

      final fileName =
          "data_browser_${_savePrivately ? 'private_' : ''}${DateTime.now().millisecondsSinceEpoch}.$type";
      final filePath = p.join(directory!.path, fileName);

      if (_savePrivately) {
        final serverFilename = provider.lastScrapedFilename;
        if (serverFilename == null) {
          throw Exception("Server reference missing.");
        }
        await provider.savePrivateFile(
          filename: serverFilename,
          type: type,
          localSavePath: filePath,
        );
      } else {
        await provider.convertFile(type, savePath: filePath);
      }

      final savedFile = SavedFile(
        path: filePath,
        type: type,
        savedAt: DateTime.now(),
      );
      await provider.addSavedFile(savedFile);

      // ignore: use_build_context_synchronously
      if (mounted) Navigator.pop(context);

      if (_savePrivately) {
        // ignore: use_build_context_synchronously
        _showPrivateSuccess(context, type);
      } else {
        // ignore: use_build_context_synchronously
        _showStandardSuccess(context, "$type saved to Downloads", filePath);
      }
    } catch (e) {
      // ignore: use_build_context_synchronously
      if (mounted) Navigator.pop(context);
      // ignore: use_build_context_synchronously
      _showError(context, "Conversion failed: $e");
    } finally {
      setState(() => _isConverting = false);
    }
  }

  void _showPrivateSuccess(BuildContext context, String type) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text("🔒 ${type.toUpperCase()} encrypted & saved"),
          backgroundColor: Colors.indigo.shade900,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          action: SnackBarAction(
            label: "VIEW FILES",
            textColor: Colors.white,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SavedResultsScreen()),
              );
            },
          ),
        ),
      );
  }

  void _showStandardSuccess(BuildContext context, String message, String path) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.green.shade800,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          action: SnackBarAction(
            label: "OPEN",
            textColor: Colors.white,
            onPressed: () => OpenFilex.open(path),
          ),
        ),
      );
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red.shade800,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        ),
      );
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text("Feature coming soon! 🚀"),
          backgroundColor: Theme.of(context).colorScheme.secondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          duration: const Duration(seconds: 2),
        ),
      );
  }
}

// ─── Loading View (full screen with animated progress bar) ────────────────────

class _LoadingView extends StatelessWidget {
  final AnimationController controller;
  final ThemeData theme;

  const _LoadingView({required this.controller, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon badge
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.article_outlined,
                  color: theme.colorScheme.onPrimaryContainer,
                  size: 28,
                ),
              ),
              const SizedBox(height: 24),

              Text(
                'Processing content',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Parsing and rendering the extracted page…',
                style: TextStyle(
                  fontSize: 13.5,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 28),

              // Animated shimmer bar
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: AnimatedBuilder(
                  animation: controller,
                  builder: (_, __) {
                    return LinearProgressIndicator(
                      value: null, // indeterminate
                      minHeight: 5,
                      backgroundColor:
                          theme.colorScheme.surfaceContainerHighest,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        theme.colorScheme.primary,
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 16),

              // Animated dots label
              _AnimatedLoadingLabel(theme: theme),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedLoadingLabel extends StatefulWidget {
  final ThemeData theme;
  const _AnimatedLoadingLabel({required this.theme});

  @override
  State<_AnimatedLoadingLabel> createState() => _AnimatedLoadingLabelState();
}

class _AnimatedLoadingLabelState extends State<_AnimatedLoadingLabel> {
  final List<String> _steps = [
    'Fetching structure',
    'Parsing elements',
    'Rendering HTML',
    'Almost ready',
  ];
  int _stepIndex = 0;

  @override
  void initState() {
    super.initState();
    _cycle();
  }

  void _cycle() async {
    while (mounted) {
      await Future.delayed(const Duration(milliseconds: 1400));
      if (!mounted) return;
      setState(() {
        _stepIndex = (_stepIndex + 1) % _steps.length;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.3),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Text(
        _steps[_stepIndex],
        key: ValueKey(_stepIndex),
        style: TextStyle(
          fontSize: 12.5,
          color: widget.theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

// ─── Converting Dialog (shown during PDF/DOCX generation) ─────────────────────

class _ConvertingDialog extends StatefulWidget {
  final String type;
  const _ConvertingDialog({required this.type});

  @override
  State<_ConvertingDialog> createState() => _ConvertingDialogState();
}

class _ConvertingDialogState extends State<_ConvertingDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 40),
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.type == 'pdf'
                        ? Icons.picture_as_pdf_rounded
                        : Icons.description_rounded,
                    size: 22,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Generating ${widget.type.toUpperCase()}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    Text(
                      'Please wait…',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                        decoration: TextDecoration.none,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            ClipRRect(
              borderRadius: BorderRadius.circular(100),
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) => LinearProgressIndicator(
                  value: null,
                  minHeight: 4,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    theme.colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Export Button ────────────────────────────────────────────────────────────

class _ExportButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isLoading;
  final VoidCallback onPressed;

  const _ExportButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: isLoading ? null : onPressed,
      icon: Icon(icon, size: 18, color: Colors.white),
      label: Text(
        'Save as $label',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 13.5,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        disabledBackgroundColor: color.withOpacity(0.4),
        padding: const EdgeInsets.symmetric(vertical: 15),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
        elevation: 0,
      ),
    );
  }
}
