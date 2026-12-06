import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/models/pump_history.dart';
import 'package:myshimizu/providers/membership_providers.dart';
import 'package:myshimizu/providers/repository_provider.dart';

final historyProvider = StreamProvider<List<PumpHistory>>((ref) {
  if (!ref.watch(roleProvider).isMember) {
    return const Stream<List<PumpHistory>>.empty();
  }
  return ref.watch(historyRepositoryProvider).watchRecent();
});