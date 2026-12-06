import 'dart:math' as math;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/domain/device_logic.dart';
import 'package:myshimizu/models/device_status.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/history_provider.dart';
import 'package:myshimizu/providers/membership_providers.dart';
import 'package:myshimizu/providers/repository_provider.dart';

final cloudConnectedProvider = StreamProvider<bool>(
  (ref) => ref.watch(cloudRepositoryProvider).watchConnected(),
);

final serverOffsetProvider = StreamProvider<int>(
  (ref) => ref.watch(cloudRepositoryProvider).watchServerOffsetMs(),
);

final clockProvider = StreamProvider<DateTime>(
  (ref) => Stream<DateTime>.periodic(const Duration(seconds: 1), (_) => DateTime.now()),
);

final deviceStatusProvider = StreamProvider<DeviceStatus?>((ref) {
  if (!ref.watch(roleProvider).isMember) return const Stream<DeviceStatus?>.empty();
  return ref.watch(pumpRepositoryProvider).watchStatus();
});

final commandsProvider = StreamProvider<CommandsSnapShot>((ref) {
  if (!ref.watch(roleProvider).isMember) return const Stream<CommandsSnapShot>.empty();
  return ref.watch(pumpRepositoryProvider).watchCommands();
});

final serverNowMsProvider = Provider<int>((ref) {
  final tick = dataOf(ref.watch(clockProvider)) ?? DateTime.now();
  final offset = dataOf(ref.watch(serverOffsetProvider)) ?? 0;
  return tick.millisecondsSinceEpoch + offset;
});

final deviceLinkProvider = Provider<DeviceLink>((ref) {
  final status = ref.watch(deviceStatusProvider);
  return computeDeviceLink(
    cloudConnected: dataOf(ref.watch(cloudConnectedProvider)), 
    statusLoaded: status.hasValue, 
    lastSeen: dataOf(status)?.lastSeen, 
    serverNowMs: ref.watch(serverNowMsProvider),
  );
});

final lastSeenAgoSecondsProvider = Provider<int?>((ref) {
  final seen = dataOf(ref.watch(deviceStatusProvider))?.lastSeen;
  if (seen == null) return null;
  return math.max(0, ((ref.watch(serverNowMsProvider) - seen) / 1000).floor());
});

final activeRequestsProvider = Provider<List<PumpRequest>>((ref) {
  final commands = dataOf(ref.watch(commandsProvider));
  if (commands == null) return const [];
  final status = dataOf(ref.watch(deviceStatusProvider));
  return activeRequestsAt(
    requests: commands.requests, 
    stopAllAt: commands.stopAllAt, 
    ignoreBefore: status?.ignoreBefore ?? 0, 
    serverNowMs: ref.watch(serverNowMsProvider),
  );
});

final requestedTodayMinutesProvider = Provider<int>((ref) {
  final history = dataOf(ref.watch(historyProvider)) ?? const [];
  final now = DateTime.now();
  var total = 0;
  for (final h in history) {
    final d = h.startedAt;
    if (d.year == now.year && d.month == now.month && d.day == now.day) {
      total += h.durationMinutes;
    }
  }
  return total;
});

class PumpView {
  final DeviceLink link;
  final bool running;
  final bool starting;
  final int? endsAt;
  final int remainingSeconds;
  final PumpRequest? mine;
  final int myRemainingSeconds;
  final List<PumpRequest> active;
  final String failsafe;

  const PumpView({
    required this.link,
    required this.running,
    required this.starting,
    required this.endsAt,
    required this.remainingSeconds,
    required this.mine,
    required this.myRemainingSeconds,
    required this.active,
    required this.failsafe,
  });

  int get othersCount => active.where((r) => r.uid != mine?.uid).length;
  bool get online => link == DeviceLink.connected;
}

final pumpViewProvider = Provider<PumpView>((ref) {
  final link = ref.watch(deviceLinkProvider);
  final status = dataOf(ref.watch(deviceStatusProvider));
  final now = ref.watch(serverNowMsProvider);
  final active = ref.watch(activeRequestsProvider);
  final me = ref.watch(authProvider);

  PumpRequest? mine;
  if (me != null) {
    for (final r in active) {
      if (r.uid == me.uid) mine = r;
    }
  }

  final online = link == DeviceLink.connected;
  final running = online && (status?.pumpRunning ?? false);
  final endsAt = running ? status?.pumpEndsAt : null;

  int secondsUntil(int? ms) => ms == null ? 0 : math.max(0, ((ms - now) / 1000).ceil());

  return PumpView(
    link: link, 
    running: running, 
    starting: online && !running && mine != null, 
    endsAt: endsAt, 
    remainingSeconds: secondsUntil(endsAt), 
    mine: mine, 
    myRemainingSeconds: secondsUntil(mine?.endsAt), 
    active: active, 
    failsafe: status?.failsafe ?? 'none',
  );
});