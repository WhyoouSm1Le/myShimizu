import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/repository_provider.dart';
import 'package:myshimizu/repositories/failures.dart';

class PumpController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> requestRun(int minutes) => _run(() {
        final user = ref.read(authProvider);
        if (user == null) throw const RepositoryFailure('You are signed out.');
        return ref.read(pumpRepositoryProvider).requestRun(user: user, minutes: minutes);
      });

  Future<void> withdraw() => _run(() {
        final user = ref.read(authProvider);
        if (user == null) throw const RepositoryFailure('You are signed out.');
        return ref.read(pumpRepositoryProvider).withdraw(user.uid);
      });
  
  Future<void> stopAll() => _run(() => ref.read(pumpRepositoryProvider).stopAll());

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (!ref.mounted) return;
    state = result;
  }
}

final pumpControllerProvider = AsyncNotifierProvider<PumpController, void>(PumpController.new);

class AccessController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> requestAccess() => _run(() {
        final user = ref.read(authProvider);
        if (user == null) throw const RepositoryFailure('You are signed out.');
        return ref.read(membershipRepositoryProvider).requestJoin(user);
      });

  Future<void> approve(JoinRequest request) =>
      _run(() => ref.read(membershipRepositoryProvider).approve(request));

  Future<void> reject(String uid) =>
      _run(() => ref.read(membershipRepositoryProvider).reject(uid));

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(action);
    if (!ref.mounted) return;
    state = result;
  }
}

final accessControllerProvider = AsyncNotifierProvider<AccessController, void>(AccessController.new);