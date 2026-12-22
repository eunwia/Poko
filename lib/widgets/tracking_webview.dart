import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TrackingWebView extends StatefulWidget {
  const TrackingWebView({
    super.key,
    required this.trackingNumber,
    this.height = 560,
  });

  final String trackingNumber;
  final double height;

  @override
  State<TrackingWebView> createState() => _TrackingWebViewState();
}

class _TrackingWebViewState extends State<TrackingWebView> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _isReady = false;
  String? _loadError;
  String? _pendingNumber;

  @override
  void initState() {
    super.initState();
    _pendingNumber = widget.trackingNumber;
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = true;
              _isReady = false;
              _loadError = null;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _isReady = true;
            });
            final pending = _pendingNumber;
            if (pending != null && pending.trim().isNotEmpty) {
              _pendingNumber = null;
              _track(pending);
            }
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame ?? false) {
              setState(() {
                _isLoading = false;
                _loadError = error.description;
              });
            }
          },
        ),
      );
    _loadHtml();
  }

  @override
  void didUpdateWidget(covariant TrackingWebView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackingNumber != widget.trackingNumber) {
      if (_isReady) {
        _track(widget.trackingNumber);
      } else {
        _pendingNumber = widget.trackingNumber;
      }
    }
  }

  void _loadHtml() {
    _controller.loadHtmlString(
      _trackingHtml,
      baseUrl: 'https://www.17track.net',
    );
  }

  Future<void> _track(String trackingNumber) async {
    final trimmed = trackingNumber.trim();
    if (trimmed.isEmpty) return;
    final encoded = jsonEncode(trimmed);
    await _controller.runJavaScript('trackNumber($encoded);');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (_isLoading) const LinearProgressIndicator(minHeight: 2),
        if (_loadError != null)
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.errorContainer,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Widget load error: $_loadError',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onErrorContainer,
                      fontSize: 13,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _loadHtml,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        SizedBox(
          height: widget.height,
          child: WebViewWidget(controller: _controller),
        ),
      ],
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
      min-height: 520px;
    }
  </style>
</head>
<body>
  <div id="status">Loading 17TRACK widget...</div>
  <div id="YQContainer"></div>
  <script type="text/javascript" src="https://www.17track.net/externalcall.js"></script>
  <script type="text/javascript">
    function trackNumber(num) {
      var trimmed = (num || "").trim();
      var statusEl = document.getElementById("status");
      if (!trimmed) {
        statusEl.style.display = "block";
        statusEl.textContent = "No tracking number provided.";
        return;
      }
      if (typeof YQV5 === "undefined" || typeof YQV5.trackSingle !== "function") {
        statusEl.style.display = "block";
        statusEl.textContent = "17TRACK widget script could not be loaded. Check your internet connection.";
        return;
      }
      statusEl.style.display = "none";
      var containerWidth = Math.max(260, Math.min((document.documentElement.clientWidth || 360) - 8, 800));
      YQV5.trackSingle({
        YQ_ContainerId: "YQContainer",
        YQ_Height: 540,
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
