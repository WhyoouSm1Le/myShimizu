import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:myshimizu/core/theme.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/membership_providers.dart';
import 'package:myshimizu/screens/access_screen.dart';
import 'package:myshimizu/screens/app_shell.dart';
import 'package:myshimizu/screens/home_screen.dart';
import 'package:myshimizu/screens/login_screen.dart';
import 'package:myshimizu/screens/panel_screen.dart';
import 'package:myshimizu/screens/power_screen.dart';
import 'package:myshimizu/screens/splash_screen.dart';
import 'package:myshimizu/widgets/nav.dart';
import 'package:myshimizu/widgets/page_frame.dart';

const loginPath = '/login';
const splashPath = '/splash';
const accessPath = '/access';

/// Halaman yang boleh dijadikan tujuan setelah login (cegah redirect ke path sembarang).
bool _isAppPath(String? path) =>
    path != null && AppPage.values.any((p) => p.path == path);

final routerProvider = Provider<GoRouter>((ref) {
  // GoRouter tidak mengenal Riverpod. Jembatannya: sebuah Listenable yang
  // "berdetak" setiap kali status login berubah, supaya redirect dijalankan ulang.
  final authChanged = ValueNotifier<int>(0);
  // Dengarkan authStateProvider (bukan authProvider) supaya perpindahan
  // loading -> data juga memicu redirect.
  ref.listen(authStateProvider, (previous, next) => authChanged.value++);
  // Status keanggotaan juga memicu redirect (mis. saat pemilik menyetujui).
  ref.listen(membershipProvider, (previous, next) => authChanged.value++);

  final router = GoRouter(
    initialLocation: AppPage.home.path,
    refreshListenable: authChanged,

    // Satpam: dipanggil setiap navigasi dan setiap kali authChanged berdetak.
    // return null = lanjut, return String = dialihkan ke path itu.
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final path = state.uri.path;

      // Tujuan awal yang ingin dibuka user (dibawa lewat ?from=...)
      final isGate = path == loginPath || path == splashPath || path == accessPath;
      final target = isGate ? state.uri.queryParameters['from'] : path;
      String withTarget(String base) =>
          (_isAppPath(target) && target != AppPage.home.path)
              ? '$base?from=${Uri.encodeComponent(target!)}'
              : base;

      // 1. Sesi login masih dipulihkan -> tahan di splash.
      if (auth.isLoading) return path == splashPath ? null : withTarget(splashPath);

      final signedIn = auth.maybeWhen(data: (u) => u != null, orElse: () => false);

      // 2. Belum login -> /login.
      if (!signedIn) return path == loginPath ? null : withTarget(loginPath);

      // 3. Sudah login, tapi status keanggotaan belum diketahui -> splash.
      if (ref.read(membershipProvider).isLoading) {
        return path == splashPath ? null : withTarget(splashPath);
      }

      // 4. Bukan anggota (belum meminta / menunggu persetujuan) -> /access.
      if (!ref.read(roleProvider).isMember) {
        return path == accessPath ? null : withTarget(accessPath);
      }

      // 5. Anggota yang masih berada di halaman gerbang -> tujuan awal atau home.
      if (isGate) return _isAppPath(target) ? target : AppPage.home.path;
      return null;
    },

    routes: [
      GoRoute(
        path: splashPath,
        pageBuilder: (context, state) =>
            const NoTransitionPage<void>(child: SplashScreen()),
      ),
      GoRoute(
        path: accessPath,
        pageBuilder: (context, state) =>
            const NoTransitionPage<void>(child: AccessScreen()),
      ),
      GoRoute(
        path: loginPath,
        pageBuilder: (context, state) =>
            const NoTransitionPage<void>(child: LoginScreen()),
      ),

      // ShellRoute: AppShell (sidebar / bottom nav) tetap, hanya isinya yang ganti.
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: AppPage.home.path,
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: PageFrame(child: HomeScreen()),
            ),
          ),
          GoRoute(
            path: AppPage.power.path,
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: PageFrame(child: PowerScreen()),
            ),
          ),
          GoRoute(
            path: AppPage.panel.path,
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: PageFrame(child: PanelScreen()),
            ),
          ),
        ],
      ),
    ],

    errorBuilder: (context, state) => _NotFoundScreen(path: state.uri.toString()),
  );

  ref.onDispose(() {
    router.dispose();
    authChanged.dispose();
  });
  return router;
});

class _NotFoundScreen extends StatelessWidget {
  const _NotFoundScreen({required this.path});

  final String path;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: C.pageBg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('404', style: sora(52, color: C.ink, em: -.05)),
              const SizedBox(height: 8),
              Text('Page not found: $path',
                  textAlign: TextAlign.center,
                  style: manrope(11, color: C.kicker)),
              const SizedBox(height: 24),
              TextButton(
                onPressed: () => context.go(AppPage.home.path),
                child: Text('Back to home',
                    style: manrope(10, w: FontWeight.w800, color: const Color(0xFF247F73), em: .1)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
