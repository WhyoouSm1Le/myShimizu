import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/providers/repository_provider.dart';
import 'package:myshimizu/repositories/auth_repository.dart';
import 'package:myshimizu/models/app_user.dart';

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).userChanges(),
);

final authProvider = Provider<AppUser?>(
  (ref) => ref.watch(authStateProvider).maybeWhen(
      data: (user) => user,
      orElse: () => null,
    ),
);

class AuthController extends AsyncNotifier<void> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  FutureOr<void> build() {}

  Future<void> signIn(String email, String password) =>
      _run(() => _repo.signIn(email: email, password: password));

  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) => _run(() => _repo.register(name: name, email: email, password: password));

  Future<void> signOut() => _run(_repo.signOut);

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();

    final result = await AsyncValue.guard(action);

    if (!ref.mounted) return;
    state = result;
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(AuthController.new);