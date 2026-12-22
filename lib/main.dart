import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  runApp(const PokoApp());
}

class PokoApp extends StatelessWidget {
  const PokoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Poko',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const TrackingTestScreen(),
    );
  }
}

class TrackingTestScreen extends StatefulWidget {
  const TrackingTestScreen({super.key});

  @override
  State<TrackingTestScreen> createState() => _TrackingTestScreenState();
}

class _TrackingTestScreenState extends State<TrackingTestScreen> {
  final TextEditingController _trackingController = TextEditingController();
  late final WebViewController _webViewController;

  bool _isPageLoading = true;
  bool _isPageReady = false;
  String? _loadError;
  String? _pendingTrackingNumber;

  @override
  void initState() {
    super.initState();
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isPageLoading = true;
              _isPageReady = false;
              _loadError = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isPageLoading = false;
              _isPageReady = true;
            });
            final pending = _pendingTrackingNumber;
            if (pending != null) {
              _pendingTrackingNumber = null;
              _runTrackScript(pending);
            }
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame ?? false) {
              setState(() {
                _isPageLoading = false;
                _loadError = error.description;
              });
            }
          },
        ),
      );
    _loadWidgetPage();
  }

  void _loadWidgetPage() {
    _webViewController.loadHtmlString(
      _trackingHtml,
      baseUrl: 'https://www.17track.net',
    );
  }

  void _onTrackPressed() {
    FocusScope.of(context).unfocus();
    final trackingNumber = _trackingController.text.trim();
    if (trackingNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a tracking number.')),
      );
      return;
    }

    if (!_isPageReady) {
      _pendingTrackingNumber = trackingNumber;
      if (_loadError != null) {
        _loadWidgetPage();
      }
      return;
    }

    _runTrackScript(trackingNumber);
  }

  Future<void> _runTrackScript(String trackingNumber) async {
    final encoded = jsonEncode(trackingNumber);
    await _webViewController.runJavaScript('trackNumber($encoded);');
  }

  @override
  void dispose() {
    _trackingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Poko — Track Order'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _trackingController,
                    maxLength: 50,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _onTrackPressed(),
                    decoration: InputDecoration(
                      labelText: 'Tracking number',
                      hintText: 'e.g. YT1234567890123',
                      counterText: '',
                      border: const OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.clear),
                        tooltip: 'Clear',
                        onPressed: () {
                          _trackingController.clear();
                        },
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _onTrackPressed,
                  child: const Text('Track'),
                ),
              ],
            ),
          ),
          if (_isPageLoading) const LinearProgressIndicator(minHeight: 2),
          if (_loadError != null)
            MaterialBanner(
              content: Text('Failed to load widget: $_loadError'),
              actions: [
                TextButton(
                  onPressed: _loadWidgetPage,
                  child: const Text('Retry'),
                ),
              ],
            ),
          const Divider(height: 1),
          Expanded(
            child: WebViewWidget(controller: _webViewController),
          ),
        ],
      ),
    );
  }
}

const String _trackingHtml = '''
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no" />
  <style>
    * { box-sizing: border-box; }
    html, body {
      margin: 0;
      padding: 0;
      width: 100%;
      background-color: #ffffff;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    }
    #status {
      padding: 20px 16px;
      color: #666666;
      font-size: 14px;
      text-align: center;
    }
    #YQContainer {
      width: 100%;
      min-height: 560px;
    }
  </style>
</head>
<body>
  <div id="status">Enter a tracking number above and tap Track.</div>
  <div id="YQContainer"></div>
  <script type="text/javascript" src="https://www.17track.net/externalcall.js"></script>
  <script type="text/javascript">
    function trackNumber(num) {
      var trimmed = (num || "").trim();
      var statusEl = document.getElementById("status");
      if (!trimmed) {
        statusEl.style.display = "block";
        statusEl.textContent = "Please enter a tracking number.";
        return;
      }
      if (typeof YQV5 === "undefined" || typeof YQV5.trackSingle !== "function") {
        statusEl.style.display = "block";
        statusEl.textContent = "17TRACK widget script could not be loaded. Please check your internet connection.";
        return;
      }
      statusEl.style.display = "none";
      var containerWidth = Math.max(260, Math.min((document.documentElement.clientWidth || 360) - 8, 800));
      YQV5.trackSingle({
        YQ_ContainerId: "YQContainer",
        YQ_Height: 650,
        YQ_Width: containerWidth,
        YQ_Fc: "0",
        YQ_Lang: "en",
        YQ_Num: trimmed
      });
    }
  </script>
</body>
</html>
''';
