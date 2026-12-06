import 'dart:math' as math;

const kMaxMinutesPerRequests = 60;

int? _asInt(Object? v) => v is num ? v.toInt() : null;

class DeviceStatus {
  final int? lastSeen;
  final String? firmware;
  final int? rssi;
  final bool pumpRunning;
  final int? pumpEndsAt;
  final int activeRequests;
  final String failsafe;
  final int ignoreBefore;
  final String fanMode;
  final bool fanAuto;
  final bool sensorOk;
  final bool pzemOk;
  final String alert;

  DeviceStatus({
    this.lastSeen,
    this.firmware,
    this.rssi,
    this.pumpRunning = false,
    this.pumpEndsAt,
    this.activeRequests = 0,
    this.failsafe = 'none',
    this.ignoreBefore = 0,
    this.fanMode = 'off',
    this.fanAuto = true,
    this.sensorOk = true,
    this.pzemOk = true,
    this.alert = 'none',
  });

  int get signalLevel {
    final r = rssi;
    if (r == null) return 0;
    if (r >= -55) return 4;
    if (r >= -65) return 3;
    if (r >= -75) return 2;
    return 1;
  }

  factory DeviceStatus.fromMap(Map<String, dynamic> m) {
    final pump = (m['pump'] as Map<String, dynamic>?) ?? const <String, dynamic>{};
    final fan = (m['fan'] as Map<String, dynamic>?) ?? const <String, dynamic>{};

    return DeviceStatus(
      lastSeen: _asInt(m['lastSeen']),
      firmware: m['firmware'] as String?,
      rssi: _asInt(m['rssi']),
      pumpRunning: pump['running'] == true,
      pumpEndsAt: _asInt(pump['edsAt']),
      activeRequests: _asInt(pump['activeRequests']) ?? 0,
      failsafe: (pump['failsafe'] as String?) ?? 'none',
      ignoreBefore: _asInt(pump['ignoreBefore']) ?? 0,
      fanMode: (fan['mode'] as String?) ?? 'off',
      fanAuto: fan['auto'] != false,
      sensorOk: m['sensorOk'] != false,
      pzemOk: m['pzemOk'] != false,
      alert: (m['alert'] as String?) ?? 'none',
    );
  } 
}

class PumpRequest {
  final String uid;
  final int durationMinutes;
  final int requestedAt;

  const PumpRequest({
    required this.uid,
    required this.durationMinutes,
    required this.requestedAt,
  });

  int get endsAt => requestedAt + math.min(math.max(durationMinutes, 1), kMaxMinutesPerRequests) * 60000;
}

class CommandsSnapShot {
  final List<PumpRequest> requests;
  final int stopAllAt;
  final String fanMode;

  const CommandsSnapShot({
    this.requests = const [],
    this.stopAllAt = 0,
    this.fanMode = 'auto',
  });

  factory CommandsSnapShot.fromMap(Map<String, dynamic>? m) {
    if (m == null) return const CommandsSnapShot();
    final requests = <PumpRequest>[];
    final raw = m ['requests'];
    if (raw is Map<String, dynamic>) {
      raw.forEach((uid, value) {
        if (value is Map<String, dynamic>) {
          requests.add(PumpRequest(
            uid: uid, 
            durationMinutes: _asInt(value['durationMinutes']) ?? 0, 
            requestedAt: _asInt(value['requestedAt']) ?? 0,
          ));
        }
      });
    }
    return CommandsSnapShot(
      requests: requests,
      stopAllAt: _asInt(m['stopAllAt']) ?? 0,
      fanMode: (m['fanMode'] as String?) ?? 'auto',
    );
  }
}