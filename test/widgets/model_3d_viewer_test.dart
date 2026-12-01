// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:projetmobile/widgets/common/model_3d_viewer.dart';

// ---------------------------------------------------------------------------
// Minimal WebView platform stubs required so that model_viewer_plus can
// initialise in the flutter test environment (no real WebView available).
// ---------------------------------------------------------------------------

class _FakeWebViewController extends PlatformWebViewController {
  _FakeWebViewController(super.params) : super.implementation();

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {}

  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}
}

class _FakeWebViewWidget extends PlatformWebViewWidget {
  _FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _FakePlatformNavigationDelegate extends PlatformNavigationDelegate {
  _FakePlatformNavigationDelegate(super.params) : super.implementation();

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async {}

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {}

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {}

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async {}

  @override
  Future<void> setOnUrlChange(UrlChangeCallback onUrlChange) async {}

  @override
  Future<void> setOnHttpAuthRequest(
    HttpAuthRequestCallback onHttpAuthRequest,
  ) async {}

  @override
  Future<void> setOnHttpError(HttpResponseErrorCallback onHttpError) async {}

  @override
  Future<void> setOnSSlAuthError(SslAuthErrorCallback onSslAuthError) async {}
}

class _FakeCookieManager extends PlatformWebViewCookieManager {
  _FakeCookieManager(super.params) : super.implementation();

  @override
  Future<bool> clearCookies() async => false;

  @override
  Future<void> setCookie(WebViewCookie cookie) async {}
}

class _FakeWebViewPlatform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) =>
      _FakeWebViewController(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) =>
      _FakeWebViewWidget(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) =>
      _FakePlatformNavigationDelegate(params);

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) =>
      _FakeCookieManager(params);
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  setUpAll(() {
    WebViewPlatform.instance = _FakeWebViewPlatform();
  });

  group('Model3DViewer', () {
    testWidgets('affiche le widget sans crash', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Model3DViewer(
              modelSrc: 'https://example.com/model.glb',
              title: 'Test Model',
            ),
          ),
        ),
      );
      // Le widget doit s'afficher sans erreur
      expect(find.byType(Model3DViewer), findsOneWidget);
    });

    testWidgets('affiche l\'indicateur de chargement initialement',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Model3DViewer(
              modelSrc: 'https://example.com/model.glb',
              title: 'Test Model',
            ),
          ),
        ),
      );
      // En environnement de test, onWebViewCreated ne sera jamais appelé
      // donc l'overlay de chargement avec CircularProgressIndicator doit
      // être présent.
      expect(find.byType(CircularProgressIndicator), findsAtLeastNWidgets(1));
    });

    testWidgets('respecte la hauteur passée en paramètre', (tester) async {
      const double testHeight = 500;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Model3DViewer(
              modelSrc: 'https://example.com/model.glb',
              title: 'Test Model',
              height: testHeight,
            ),
          ),
        ),
      );
      // Le SizedBox racine du widget doit avoir la hauteur demandée.
      final sizedBox = tester.widget<SizedBox>(
        find
            .descendant(
              of: find.byType(Model3DViewer),
              matching: find.byType(SizedBox),
            )
            .first,
      );
      expect(sizedBox.height, testHeight);
    });
  });
}
