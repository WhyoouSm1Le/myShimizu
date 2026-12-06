import 'dart:math' as math;
import 'package:myshimizu/models/device_status.dart';

const kDeviceFreshMs = 30000;

enum DeviceLink { checking, connected, offline }

DeviceLink computeDeviceLink({
  required bool? cloudConnected,
  required bool statusLoaded,
  required int? lastSeen,
  required int serverNowMs,
}) {
  if (cloudConnected != true) return DeviceLink.checking;
  if (!statusLoaded) return DeviceLink.checking;
  if (lastSeen == null) return DeviceLink.offline;
  return (serverNowMs - lastSeen) < kDeviceFreshMs ? DeviceLink.connected : DeviceLink.offline;
}

List<PumpRequest> activeRequestsAt({
  required List<PumpRequest> requests,
  required int stopAllAt,
  required int ignoreBefore,
  required int serverNowMs,
}) {
  final cutoff = math.max(stopAllAt, ignoreBefore);
  return requests
      .where((r) =>
          r.durationMinutes >= 1 && r.requestedAt > cutoff && r.endsAt > serverNowMs)
      .toList();
}