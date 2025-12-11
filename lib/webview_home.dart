import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';

import 'services/admob_service.dart';

class WebViewHome extends StatefulWidget {
  const WebViewHome({super.key});

  static const String defaultSiteUrl = "https://easydebitsummary.com/login?wv=1";

  @override
  State<WebViewHome> createState() => _WebViewHomeState();
}

class _WebViewHomeState extends State<WebViewHome> {
  InAppWebViewController? _controller;
  final _ads = AdMobService();
  bool _uploadAdInFlight = false;

  final String siteUrl = WebViewHome.defaultSiteUrl;
  final Set<String> _allowlistedHosts = {
    'easydebitsummary.com',
    'accounts.google.com',
  };

  @override
  void initState() {
    super.initState();
    unawaited(_ads.loadRewardedAd());
  }

  Map<String, dynamic>? _normalizeBridgeMessage(dynamic message) {
    if (message is Map) {
      return message.map((key, value) => MapEntry(key.toString(), value));
    }

    if (message is String) {
      try {
        final decoded = jsonDecode(message);
        if (decoded is Map) {
          return decoded.map((key, value) => MapEntry(key.toString(), value));
        }
      } catch (_) {
        // ignore malformed JSON
      }
    }

    return null;
  }

  Future<bool> _ensureRewardedAdReady({int maxAttempts = 30}) async {
    var attempts = 0;

    while (!_ads.isRewardedAdLoaded && attempts < maxAttempts) {
      await _ads.loadRewardedAd();
      await Future.delayed(const Duration(milliseconds: 300));
      attempts++;
    }

    return _ads.isRewardedAdLoaded;
  }

  Future<void> _handleRewardedRequest(String action) async {
    if (_uploadAdInFlight) return;
    _uploadAdInFlight = true;

    try {
      final rewarded = await _showRewardedAdForUpload();

      if (!mounted) return;

      if (rewarded) {
        await _notifyAfterAd(action);
      } else {
        await _notifyCancelAfterAd(action);
      }
    } finally {
      _uploadAdInFlight = false;
    }
  }

  Future<bool> _showRewardedAdForUpload() async {
    final ready = await _ensureRewardedAdReady();

    if (!mounted || !ready) return false;

    final completer = Completer<bool>();

    void complete(bool rewarded) {
      if (completer.isCompleted) return;
      completer.complete(rewarded);
    }

    _ads.showRewardedAd(
      onRewardEarned: () => complete(true),
      onAdFailedOrDismissed: () => complete(false),
    );

    return completer.future
        .timeout(const Duration(seconds: 60), onTimeout: () => false);
  }

  Future<void> _notifyAfterAd(String action) async {
    final js = action.toLowerCase() == 'export'
        ? "window.submitExportAfterAd && window.submitExportAfterAd();"
        : "window.submitUploadFormAfterAd && window.submitUploadFormAfterAd();";

    await _controller?.evaluateJavascript(source: js);
  }

  Future<void> _notifyCancelAfterAd(String action) async {
    final js = action.toLowerCase() == 'export'
        ? "window.cancelExportAd && window.cancelExportAd();"
        : "window.cancelUploadAd && window.cancelUploadAd();";

    await _controller?.evaluateJavascript(source: js);
  }

  Future<bool> _ensureStoragePermission() async {
    if (!Platform.isAndroid) return true;
    var status = await Permission.storage.request();
    if (status.isGranted || status.isLimited) return true;

    // On Android 11+ generic storage permission UI is hidden; request All Files if needed.
    final manageStatus = await Permission.manageExternalStorage.request();
    if (manageStatus.isGranted || manageStatus.isLimited) return true;

    return false;
  }

  String _deriveFilename(DownloadStartRequest request) {
    final cd = request.contentDisposition ?? "";
    final utf8Match =
        RegExp(r"filename\*=(?:UTF-8'')?([^;]+)", caseSensitive: false)
            .firstMatch(cd);
    if (utf8Match != null && utf8Match.groupCount >= 1) {
      final decoded = Uri.decodeFull(utf8Match.group(1)!.trim());
      if (decoded.isNotEmpty) return decoded;
    }
    final simpleMatch =
        RegExp(r'filename="?([^";]+)"?', caseSensitive: false).firstMatch(cd);
    if (simpleMatch != null && simpleMatch.groupCount >= 1) {
      final name = simpleMatch.group(1);
      if (name != null && name.trim().isNotEmpty) return name.trim();
    }
    final urlName = p.basename(request.url.path);
    if (urlName.isNotEmpty) return urlName;
    return "download_${DateTime.now().millisecondsSinceEpoch}.csv";
  }

  Future<String?> saveCsvToDownloads(DownloadStartRequest request) async {
    if (!await _ensureStoragePermission()) {
      if (!mounted) return null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Storage permission denied.')),
      );
      return null;
    }

    final filename = _deriveFilename(request);
    // Prefer public Downloads; fallback to app external files/Download.
    Directory downloadDir = Directory("/storage/emulated/0/Download");
    if (!await downloadDir.exists()) {
      try {
        await downloadDir.create(recursive: true);
      } catch (_) {
        // ignore, will fallback
      }
    }
    if (!await downloadDir.exists()) {
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        final fallback = Directory(p.join(extDir.path, "Download"));
        await fallback.create(recursive: true);
        downloadDir = fallback;
      }
    }
    final savePath = p.join(downloadDir.path, filename);

    final cookieList =
        await CookieManager.instance().getCookies(url: request.url);
    final cookieHeader =
        cookieList.map((c) => "${c.name}=${c.value}").join("; ");

    final client = HttpClient();
    try {
      final req = await client.getUrl(Uri.parse(request.url.toString()));
      if (cookieHeader.isNotEmpty) {
        req.headers.set(HttpHeaders.cookieHeader, cookieHeader);
      }
      req.headers.set(
          HttpHeaders.acceptHeader, "text/csv,application/octet-stream,*/*");
      final resp = await req.close();
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        return null;
      }
      final bytes = await resp.fold<List<int>>([], (buffer, data) {
        buffer.addAll(data);
        return buffer;
      });
      try {
        final file = File(savePath);
        await file.writeAsBytes(bytes, flush: true);
        return savePath;
      } on FileSystemException catch (_) {
        // If write failed due to permission, prompt user to grant all files.
        final manageGranted = await Permission.manageExternalStorage.isGranted;
        if (!manageGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  "Allow 'All files access' then retry download. Opening settings...",
                ),
              ),
            );
          }
          await openAppSettings();
        }
        return null;
      }
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _handleBridgeMessage(dynamic message) async {
    if (message is String && message.toLowerCase() == "show_rewarded") {
      await _handleRewardedRequest('upload');
      return;
    }

    final data = _normalizeBridgeMessage(message);
    if (data == null) return;

    final type = data['type']?.toString().toUpperCase();
    final action = data['action']?.toString().toLowerCase();

    if (type == 'SHOW_REWARDED_AD' && action == 'upload') {
      await _handleRewardedRequest('upload');
    }

    if (type == 'SHOW_REWARDED_AD' && action == 'export') {
      await _handleRewardedRequest('export');
    }
  }

  bool _isAllowedUri(Uri? uri) {
    if (uri == null) return false;
    if (uri.scheme == 'about') return true;
    if (uri.scheme == 'http' || uri.scheme == 'https') return true;

    final host = uri.host.toLowerCase();
    if (_allowlistedHosts.contains(host)) return true;
    if (host.endsWith('gstatic.com')) return true;

    return false;
  }

  Future<void> _launchExternally(Uri uri) async {
    final targetUri = uri.scheme.isEmpty ? uri.replace(scheme: 'https') : uri;
    final launched = await launchUrl(
      targetUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched) {
      debugPrint('Failed to launch $targetUri externally');
    }
  }

  Future<NavigationActionPolicy> _handleNavigationOverride(
    InAppWebViewController controller,
    NavigationAction navigationAction,
  ) async {
    final uri = navigationAction.request.url;
    final method = navigationAction.request.method;
    debugPrint('[NAV] ${uri?.toString() ?? "null"} [$method]');

    if (_isAllowedUri(uri)) {
      return NavigationActionPolicy.ALLOW;
    }

    if (uri != null) {
      await _launchExternally(uri);
    }
    return NavigationActionPolicy.CANCEL;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) async {
        if (_controller != null) {
          final canBack = await _controller!.canGoBack();
          if (canBack) {
            _controller!.goBack();
            return;
          }
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri(siteUrl)),
            initialSettings: InAppWebViewSettings(
              javaScriptEnabled: true,
              domStorageEnabled: true,
              databaseEnabled: true,
              supportMultipleWindows: true,
              useWideViewPort: true,
              allowUniversalAccessFromFileURLs: true,
              mediaPlaybackRequiresUserGesture: false,
              javaScriptCanOpenWindowsAutomatically: true,
              thirdPartyCookiesEnabled: true,
              sharedCookiesEnabled: true,
              useOnDownloadStart: true,
              useShouldOverrideUrlLoading: true,
              useHybridComposition: true,
              supportZoom: false,
              builtInZoomControls: false,
              isInspectable: true,
              userAgent:
                  "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 "
                  "(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36",
            ),

            // ====== WebView Created ======
            onWebViewCreated: (controller) {
              _controller = controller;

              controller.addJavaScriptHandler(
                handlerName: "AppChannel",
                callback: (args) async {
                  if (args.isEmpty) return;

                  await _handleBridgeMessage(args.first);
                },
              );
            },

            shouldOverrideUrlLoading: _handleNavigationOverride,

            // Hand off downloads to Chrome Custom Tabs / system browser so Download Manager handles them.
            onDownloadStartRequest: (controller, request) async {
              // Only handle CSV; let other types continue default behavior.
              final mime = request.mimeType?.toLowerCase() ?? "";
              final looksLikeCsv = mime.contains("csv") ||
                  request.url.path.toLowerCase().endsWith(".csv");
              if (!looksLikeCsv) {
                return;
              }

              if (!mounted) return;
              final messenger = ScaffoldMessenger.of(context);
              messenger.showSnackBar(
                const SnackBar(content: Text('Downloading CSV...')),
              );

              final savedPath = await saveCsvToDownloads(request);
              if (!mounted) return;
              if (savedPath != null) {
                messenger.showSnackBar(
                  const SnackBar(content: Text('CSV Downloaded Successfully')),
                );
              } else {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Failed to download CSV')),
                );
              }
            },

            // ====== Handle new window (popup) ======
            onCreateWindow: (controller, request) async {
              final uri = request.request.url;
              if (uri != null && !_isAllowedUri(uri)) {
                await _launchExternally(uri);
                return false;
              }

              if (uri != null) {
                controller.loadUrl(
                    urlRequest: URLRequest(url: WebUri(uri.toString())));
              }

              return false;
            },

            // ====== Fix Google Sign-in White Screen ======
            onLoadStop: (controller, url) async {
              await controller.evaluateJavascript(source: """
                (function() {
                  if (!window.__EDSBridgeInstalled) {
                    window.__EDSBridgeInstalled = true;

                    var sendToApp = function(payload) {
                      try {
                        window.flutter_inappwebview.callHandler('AppChannel', payload);
                      } catch (e) {}
                    };

                    var normalize = function(data) {
                      if (typeof data === 'string') {
                        try {
                          return JSON.parse(data);
                        } catch (_) {}
                      }
                      return data;
                    };

                    var wrapPostMessage = function(target) {
                      if (!target || typeof target.postMessage !== 'function') return;
                      var original = target.postMessage;
                      target.postMessage = function(message) {
                        sendToApp(normalize(message));
                        try {
                          return original.call(target, message);
                        } catch (e) {
                          try {
                            return original(message);
                          } catch (_) {}
                        }
                        return null;
                      };
                    };

                    if (window.ReactNativeWebView) {
                      wrapPostMessage(window.ReactNativeWebView);
                    }

                    if (window.Android) {
                      wrapPostMessage(window.Android);
                    }

                    if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.easyDebitBridge) {
                      wrapPostMessage(window.webkit.messageHandlers.easyDebitBridge);
                    }

                  window.addEventListener('message', function(event) {
                    sendToApp(normalize(event.data));
                  });
                }

                window.open = function(url) {
                  if (url) {
                    window.location.href = url;
                  }
                  return window;
                };
                  document.querySelectorAll('a[target="_blank"]').forEach(function(a) {
                    a.target = "_self";
                  });
                })();
              """);
            },
          ),
        ),
      ),
    );
  }
}
