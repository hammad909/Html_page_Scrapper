import 'package:data_browser/screens/resultscreen.dart';
import 'package:data_browser/screens/settingscreen.dart';
import 'package:data_browser/services/extraction_provider.dart';
import 'package:data_browser/services/history_provider.dart';
import 'package:data_browser/utils/platforms.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

class Homescreen extends StatefulWidget {
  const Homescreen({super.key});

  @override
  State<Homescreen> createState() => _HomescreenState();
}

class _HomescreenState extends State<Homescreen> {
  late final WebViewController _controller;
  final TextEditingController _searchController = TextEditingController();

  bool _webViewReady = false;
  bool _isExtracting = false;
  String _currentWebUrl = '';
  String _selectedExtraction = "Full Page";
  final List<String> _extractionModes = ["Full Page", "Text Only", "Images"];

  // Icon mapping for each extraction mode
  IconData _modeIcon(String mode) {
    switch (mode) {
      case "Text Only":
        return Icons.text_snippet_outlined;
      case "Images":
        return Icons.image_outlined;
      default:
        return Icons.article_outlined;
    }
  }

  @override
  void initState() {
    super.initState();

    if (isAndroid || isIOS) {
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(
          NavigationDelegate(
            onUrlChange: (change) {
              final url = change.url;
              if (url != null) {
                setState(() {
                  _currentWebUrl = url;
                  _searchController.text = url;
                });
              }
            },
            onPageFinished: (url) async {
              setState(() {
                _currentWebUrl = url;
                _searchController.text = url;
              });

              if (!mounted) return;

              try {
                final historyProvider = Provider.of<HistoryProvider>(
                  context,
                  listen: false,
                );
                await historyProvider.save(url);
              } catch (e) {
                debugPrint("Failed to save URL in HomeScreen: $e");
              }
            },
          ),
        )
        ..loadRequest(Uri.parse('https://www.google.com'));

      _webViewReady = true;
    }
  }

  void _showLoadingDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          child: Row(
            children: [
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(width: 20),
              const Expanded(
                child: Text(
                  "Extracting content…",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadUrl(String value) async {
    if (!(isAndroid || isIOS)) return;

    String url = value.trim();
    if (url.isEmpty) return;

    if (!url.startsWith('http')) {
      if (url.contains('.') && !url.contains(' ')) {
        url = 'https://$url';
      } else {
        url = 'https://www.google.com/search?q=${Uri.encodeComponent(url)}';
      }
    }

    try {
      await _controller.loadRequest(Uri.parse(url));
      setState(() {
        _currentWebUrl = url;
        _searchController.text = url;
      });
    } catch (e) {
      _showToast('Failed to load URL');
    }

    // ignore: use_build_context_synchronously
    FocusScope.of(context).unfocus();
  }

  void _proceedExtraction() async {
    if (_isExtracting) return;

    if (_currentWebUrl.isEmpty || !_currentWebUrl.startsWith('http')) {
      _showToast("Please wait for the page to load first 🌐");
      return;
    }

    final provider = Provider.of<ExtractionProvider>(context, listen: false);

    setState(() => _isExtracting = true);
    _showLoadingDialog();

    try {
      if (_selectedExtraction == "Full Page") {
        await provider.fetchHtml(_currentWebUrl);
      } else if (_selectedExtraction == "Text Only") {
        await provider.fetchTextHtml(_currentWebUrl);
      } else if (_selectedExtraction == "Images") {
        await provider.fetchImageHtml(_currentWebUrl);
      }

      if (!mounted) return;

      Navigator.pop(context);

      if (provider.error != null) {
        _showToast(provider.error!);
        setState(() => _isExtracting = false);
        return;
      }

      _showToast("$_selectedExtraction completed successfully ✅");
      setState(() => _isExtracting = false);

      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ResultScreen()),
      );
    } catch (e) {
      if (mounted) Navigator.pop(context);
      _showToast('Extraction failed ❌');
      setState(() => _isExtracting = false);
    }
  }

  void _showToast(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13.5)),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      ),
    );
  }

  void _showHelpDialog() {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(
              Icons.help_outline_rounded,
              color: theme.colorScheme.primary,
              size: 22,
            ),
            const SizedBox(width: 10),
            const Text('How to use', style: TextStyle(fontSize: 17)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            _HelpItem(
              icon: Icons.language_rounded,
              text: 'Browse normally in the WebView',
            ),
            _HelpItem(
              icon: Icons.link_rounded,
              text: 'Address bar always reflects current page',
            ),
            _HelpItem(
              icon: Icons.bolt_rounded,
              text: 'Extract sends the page URL to the API',
            ),
            _HelpItem(
              icon: Icons.info_outline_rounded,
              text: 'Any error will appear as a toast',
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,

      /// ================= APP BAR =================
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: theme.colorScheme.surface,
        titleSpacing: 12,
        title: Row(
          children: [
            Expanded(
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _searchController,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.go,
                  onSubmitted: _loadUrl,
                  style: TextStyle(
                    color: theme.colorScheme.onSurface,
                    fontSize: 14,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search or enter URL',
                    hintStyle: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 14,
                    ),
                    prefixIcon: Icon(
                      Icons.search_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                      size: 20,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            _AppBarAction(
              icon: Icons.refresh_rounded,
              onTap: () => _controller.reload(),
              theme: theme,
            ),
            _AppBarAction(
              icon: Icons.settings_outlined,
              onTap: () async {
                final url = await Navigator.push<String>(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                if (url != null) _loadUrl(url);
              },
              theme: theme,
            ),
          ],
        ),
      ),

      body: Column(
        children: [
          /// ================= EXTRACTION TOOLBAR =================
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withOpacity(0.5),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.06),
                    blurRadius: 12,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  /// Mode icon badge
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _modeIcon(_selectedExtraction),
                      color: theme.colorScheme.onPrimaryContainer,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),

                  /// Dropdown
                  Expanded(
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _selectedExtraction,
                        isExpanded: true,
                        icon: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: theme.colorScheme.onSurfaceVariant,
                          size: 20,
                        ),
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        dropdownColor:
                            theme.colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(14),
                        items: _extractionModes.map((mode) {
                          return DropdownMenuItem(
                            value: mode,
                            child: Row(
                              children: [
                                Icon(
                                  _modeIcon(mode),
                                  size: 16,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Text(mode),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            setState(() => _selectedExtraction = value);
                          }
                        },
                      ),
                    ),
                  ),

                  const SizedBox(width: 10),

                  /// Extract button
                  AnimatedOpacity(
                    opacity: _isExtracting ? 0.5 : 1.0,
                    duration: const Duration(milliseconds: 200),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _isExtracting ? null : _proceedExtraction,
                      icon: const Icon(Icons.bolt_rounded, size: 18),
                      label: const Text(
                        "Extract",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          /// ================= WEBVIEW =================
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(0),
              ),
              child: _webViewReady
                  ? WebViewWidget(controller: _controller)
                  : Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.web_asset_off_outlined,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'WebView not supported',
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),

      /// ================= BOTTOM NAV =================
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: theme.colorScheme.outlineVariant.withOpacity(0.4),
              width: 1,
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 56,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _NavButton(
                  icon: Icons.arrow_back_ios_new_rounded,
                  onTap: () async {
                    if (await _controller.canGoBack()) {
                      await _controller.goBack();
                    }
                  },
                  theme: theme,
                ),
                _NavButton(
                  icon: Icons.home_rounded,
                  onTap: () => _loadUrl('https://www.google.com'),
                  theme: theme,
                ),
                _NavButton(
                  icon: Icons.arrow_forward_ios_rounded,
                  onTap: () async {
                    if (await _controller.canGoForward()) {
                      await _controller.goForward();
                    }
                  },
                  theme: theme,
                ),
              ],
            ),
          ),
        ),
      ),

      floatingActionButton: FloatingActionButton.small(
        onPressed: _showHelpDialog,
        elevation: 2,
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Theme.of(context).colorScheme.onPrimary,
        child: const Icon(Icons.help_outline_rounded, size: 20),
      ),
    );
  }
}

class _AppBarAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final ThemeData theme;

  const _AppBarAction({
    required this.icon,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(icon, size: 22),
      color: theme.colorScheme.onSurfaceVariant,
      splashRadius: 22,
      onPressed: onTap,
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final ThemeData theme;

  const _NavButton({
    required this.icon,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}

class _HelpItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HelpItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: theme.colorScheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.5,
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
