import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/core/theme.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/controllers.dart';
import 'package:myshimizu/providers/membership_providers.dart';
import 'package:myshimizu/repositories/failures.dart';
import 'package:myshimizu/widgets/common.dart';

class AccessScreen extends ConsumerWidget {
  const AccessScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<AsyncValue<void>>(accessControllerProvider, (previous, next) {
      if (!next.hasError) return;
      final e = next.error;
      final message = e is RepositoryFailure ? e.message : 'Something went wrong. Please try again.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), behavior: SnackBarBehavior.floating));
    });

    final role = ref.watch(roleProvider);
    final user = ref.watch(authProvider);
    final busy = ref.watch(accessControllerProvider).isLoading;
    final pending = role == MemberRole.pending;

    return Scaffold(
      backgroundColor: C.sidebarBg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Glass(
                blur: 16,
                radius: BorderRadius.circular(24),
                color: rgba(156, 216, 207, .06),
                border: Border.all(color: rgba(135, 211, 200, .16)),
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: BrandMark(size: 48, iconSize: 24),
                    ),
                    const SizedBox(height: 22),
                    const Kicker('ACCESS REQUIRED', color: Color(0xFF63D5C6), em: .22),
                    const SizedBox(height: 10),
                    Text(
                      pending ? 'Waiting for approval.' : 'Request access.',
                      style: sora(30, color: const Color(0xFFE9F7F4), em: -.05),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      pending
                          ? 'Your request was sent. The pump owner has to approve it before you '
                              'can control the pump. This page updates automatically.'
                          : '${user?.email ?? 'Your account'} isn’t linked to this pump yet. '
                              'Send a request and the pump owner will review it.',
                      style: manrope(12, color: const Color(0xFF8DAAA6), height: 1.6),
                    ),
                    const SizedBox(height: 26),
                    if (pending)
                      Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: rgba(105, 223, 208, .9),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('WAITING FOR THE OWNER',
                              style: manrope(8,
                                  w: FontWeight.w800, color: const Color(0xFF69DFD0), em: .14
                              ),
                          ),
                        ],
                      )
                    else
                      Tappable(
                        onTap: busy
                            ? null
                            : () => ref.read(accessControllerProvider.notifier).requestAccess(),
                        semanticLabel: 'Request access',
                        builder: (context, hover) => Lift(
                          hover: hover && !busy, 
                          child: Container(
                            height: 54,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: lg(135, const [Color(0xFF71E7D7), Color(0xFFA8F2E8)]),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: busy
                                ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Color(0xFF062B2B),
                                    ),
                                  )
                                : Text('REQUEST ACCESS',
                                    style: manrope(10,
                                        w: FontWeight.w800,
                                        color: const Color(0xFF062B2B),
                                        em: .12,
                                    ),
                                ),
                          )
                        )
                      ),
                    const SizedBox(height: 18),
                    Center(
                      child: Tappable(
                        onTap: () => ref.read(authControllerProvider.notifier).signOut(),
                        semanticLabel: 'Sign out',
                        builder: (context, hover) => Text(
                          'Sign out',
                          style: manrope(18,
                              w: FontWeight.w700,
                              color: hover ? const Color(0xFFE9F7F4) : const Color(0xFF8DAAA6),
                          ),
                        )
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
        )
      ),
    );
  }
}