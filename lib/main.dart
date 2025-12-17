import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:screen_protector/screen_protector.dart';
import 'package:url_launcher/url_launcher.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'dietetics_academy',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const WebViewScreen(),
    );
  }
}

class WebViewScreen extends StatefulWidget {
  const WebViewScreen({super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _webViewController;
  double _loadingProgress = 0.0;
  bool _isLoading = true;
  String? _errorMessage;
  bool _hasLoadedSuccessfully = false;
  final String _initialUrl = 'https://dieteticsacademy.uk.com/';

  @override
  void initState() {
    super.initState();
    _initializeWebViewController();
    _initializeScreenProtector();
  }

  void _initializeWebViewController() {
    _webViewController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(
        'Mozilla/5.0 (Linux; Android 10; Mobile) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      )
      ..enableZoom(true)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            debugPrint('🚀 Page started loading: $url');
            debugPrint('📋 Request headers: X-App-Source: anmka');
            if (mounted) {
              setState(() {
                _loadingProgress = 0.0;
                _isLoading = true;
                _errorMessage = null;
              });
            }
          },
          onProgress: (progress) {
            if (mounted) {
              setState(() {
                _loadingProgress = progress / 100.0;
              });
            }
          },
          onPageFinished: (url) {
            debugPrint('✅ Page finished loading: $url');
            if (mounted) {
              setState(() {
                _loadingProgress = 1.0;
                _isLoading = false;
                _hasLoadedSuccessfully = true;
                _errorMessage = null;
              });
            }
          },
          onWebResourceError: (error) {
            debugPrint('❌ WebView Error: ${error.description}');
            debugPrint('❌ Error Code: ${error.errorCode}');
            debugPrint('❌ Error Type: ${error.errorType}');

            if (!_hasLoadedSuccessfully) {
              if (mounted) {
                setState(() {
                  String errorMsg = 'خطأ في تحميل الصفحة';
                  if (error.errorCode == -2) {
                    errorMsg = 'خطأ في الاتصال بالإنترنت';
                  } else if (error.errorCode == -6) {
                    errorMsg = 'خطأ في تحميل المحتوى';
                  } else if (error.errorCode == -8) {
                    errorMsg = 'انتهت مهلة الاتصال';
                  }
                  _errorMessage = errorMsg;
                  _isLoading = false;
                });
              }
            }
          },
          onNavigationRequest: (request) async {
            final url = request.url;
            debugPrint('🧭 Navigation request: $url');

            // Handle Android Intent URLs specially
            if (url.startsWith('intent://')) {
              try {
                // Parse the intent URL to extract the actual scheme and package
                // Format: intent://...#Intent;scheme=SCHEME;package=PACKAGE;end
                final intentMatch = RegExp(
                  r'intent://(.+)#Intent;scheme=([^;]+);package=([^;]+);end',
                ).firstMatch(url);

                if (intentMatch != null) {
                  final scheme = intentMatch.group(2);
                  final packageName = intentMatch.group(3);
                  final path = intentMatch.group(1);

                  // Try the app-specific scheme first (e.g., fb-messenger://)
                  final appUrl = '$scheme://$path';
                  debugPrint('🔄 Trying app URL: $appUrl');

                  try {
                    final uri = Uri.parse(appUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                      debugPrint('✅ Opened with app scheme: $appUrl');
                      return NavigationDecision.prevent;
                    }
                  } catch (e) {
                    debugPrint('⚠️ App scheme failed, trying package: $e');
                  }

                  // If app scheme fails, try opening the package directly
                  final marketUrl = 'market://details?id=$packageName';
                  try {
                    final uri = Uri.parse(marketUrl);
                    if (await canLaunchUrl(uri)) {
                      await launchUrl(
                        uri,
                        mode: LaunchMode.externalApplication,
                      );
                      debugPrint('✅ Opened Play Store for: $packageName');
                    }
                  } catch (e) {
                    debugPrint('❌ Could not open app or Play Store: $e');
                  }
                }
              } catch (e) {
                debugPrint('❌ Error parsing intent URL: $e');
              }
              return NavigationDecision.prevent;
            }

            // Check if it's an external URL scheme (WhatsApp, tel, mailto, etc.)
            if (url.startsWith('whatsapp://') ||
                url.startsWith('tel:') ||
                url.startsWith('mailto:') ||
                url.startsWith('sms:') ||
                url.startsWith('fb://') ||
                url.startsWith('fb-messenger://') ||
                url.startsWith('instagram://') ||
                url.startsWith('twitter://') ||
                url.startsWith('tg://')) {
              // Try to launch the external app
              try {
                final uri = Uri.parse(url);
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                  debugPrint('✅ Opened external app: $url');
                } else {
                  debugPrint('❌ Cannot launch: $url');
                }
              } catch (e) {
                debugPrint('❌ Error launching URL: $e');
              }
              return NavigationDecision.prevent;
            }

            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(
        Uri.parse(_initialUrl),
        headers: {
          'X-App-Source': 'anmka', // <-- الهيدر اللي بيتأكد منه السيرفر
          'Accept':
              'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
          'Accept-Language': 'ar,en-US;q=0.7,en;q=0.3',
          'Accept-Encoding': 'gzip, deflate',
          'Cache-Control': 'max-age=300',
          'Connection': 'keep-alive',
        },
      );

    // Print header when app opens
    debugPrint('🔧 WebView initialized');
    debugPrint('📋 Headers being sent: X-App-Source: anmka');
    debugPrint('🌐 Loading URL: $_initialUrl');
  }

  /// Initialize screen protection on Android/iOS
  Future<void> _initializeScreenProtector() async {
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        debugPrint('🛡️ Enabling Android screen protection...');
        await ScreenProtector.protectDataLeakageOn();
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        debugPrint('🛡️ Enabling iOS screenshot prevention...');
        await ScreenProtector.preventScreenshotOn();
      }
    } catch (e) {
      debugPrint('❌ ScreenProtector init error: $e');
    }
  }

  void _refreshWebView() {
    debugPrint('🔄 Refreshing WebView...');
    if (mounted) {
      setState(() {
        _loadingProgress = 0.0;
        _isLoading = true;
        _errorMessage = null;
        _hasLoadedSuccessfully = false;
      });
    }
    _webViewController.reload();
  }

  @override
  void dispose() {
    // Disable screen protection when leaving
    if (defaultTargetPlatform == TargetPlatform.android) {
      ScreenProtector.protectDataLeakageOff();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      ScreenProtector.preventScreenshotOff();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            _refreshWebView();
          },
          child: Stack(
            children: [
              WebViewWidget(controller: _webViewController),
              if (_isLoading && _loadingProgress < 1.0)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    decoration: BoxDecoration(
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: LinearProgressIndicator(
                      value: _loadingProgress,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Colors.blue[700]!,
                      ),
                      minHeight: 4,
                    ),
                  ),
                ),
              if (_errorMessage != null && !_hasLoadedSuccessfully)
                Positioned.fill(
                  child: Container(
                    color: Colors.white,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 64,
                            color: Colors.red[400],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'خطأ في التحميل',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.red[700],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            child: Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          ElevatedButton.icon(
                            onPressed: _refreshWebView,
                            icon: const Icon(Icons.refresh),
                            label: const Text('إعادة المحاولة'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.blue[700],
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
