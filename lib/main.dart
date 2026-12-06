import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:myshimizu/core/theme.dart';
import 'package:myshimizu/firebase_options.dart';
import 'package:myshimizu/router/app_router.dart';

Future<void> main() async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform
  );
  
  WidgetsFlutterBinding.ensureInitialized();

  usePathUrlStrategy();

  runApp(
    ProviderScope(
      child: MyShimizuApp()
    )
  );
}

class MyShimizuApp extends ConsumerWidget {
  const MyShimizuApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'MyShimizu Control System',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: C.pageBg,
        colorScheme: ColorScheme.fromSeed(seedColor: C.teal),
        textTheme: GoogleFonts.manropeTextTheme(),
        splashFactory: NoSplash.splashFactory,
      ),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling), 
        child: Material(
          type: MaterialType.transparency,
          child: DefaultTextStyle(
            style: manrope(12, color: C.ink), 
            child: child!,
          ),
        )
      ),
    );
  }
}