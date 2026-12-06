import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:myshimizu/core/theme.dart';
import 'package:myshimizu/widgets/nav.dart';

// - MEMILIH LAYOUT OTOMATIS BERDASARKAN LEBAR LAYAR:
// - MOBILE (<= 700px) : bottom navigation (layout Android)
// - TABLET (<= 1050px) : sidebar ikon 82px
// - dekstop (> 1050px) : sidebar lebar 232px (layout web)
class AppShell extends StatelessWidget {
  final String location;
  final Widget child;

  const AppShell({
    super.key,
    required this.location,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final screen = screenOf(mq.size.width);
    final page = AppPage.fromLocation(location);
    
    void select(AppPage next) {
      if (next != page) context.go(next.path);
    }

    final Widget body = screen == Screen.mobile
        ? Stack(
          children: [
            Positioned.fill(child: child),
            Positioned(
              left: 11,
              right: 11,
              bottom: 10 + mq.viewPadding.bottom * .5,
              child: MobileNav(page: page, onSelect: select),
            ),
          ],
        )
        : Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Sidebar(
              compact: screen == Screen.tablet, 
              page: page, 
              onSelect: select,
            ),
            Expanded(child: child),
          ],
        );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(backgroundColor: C.pageBg, body: body),
    );
  }
}