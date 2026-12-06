import 'package:flutter_test/flutter_test.dart';
import 'package:myshimizu/core/time_format.dart';
import 'package:myshimizu/domain/device_logic.dart';
import 'package:myshimizu/models/device_status.dart';

const now = 1800000000000;

PumpRequest req(String uid, int minutes, int requestedAt) =>
    PumpRequest(uid: uid, durationMinutes: minutes, requestedAt: requestedAt);

void main() {
  group('computeDeviceLink', () {
    test('HP sendiri offline -> checking (jangan menuduh ESP32)', () {
      expect(
        computeDeviceLink(cloudConnected: false, statusLoaded: true, lastSeen: now, serverNowMs: now),
        DeviceLink.checking,
      );
    });

    test('status belum datang -> checking', () {
      expect(
        computeDeviceLink(cloudConnected: true, statusLoaded: false, lastSeen: null, serverNowMs: now),
        DeviceLink.checking,
      );
    });

    test('denyut baru (< 30 detik) -> connected', () {
      expect(
        computeDeviceLink(cloudConnected: true, statusLoaded: true, lastSeen: now - 10000, serverNowMs: now),
        DeviceLink.connected,
      );
    });

    test('denyut lama (>= 30 detik) -> offline', () {
      expect(
        computeDeviceLink(cloudConnected: true, statusLoaded: true, lastSeen: now - 30000, serverNowMs: now),
        DeviceLink.offline,
      );
    });

    test('belum pernah berdenyut -> offline', () {
      expect(
        computeDeviceLink(cloudConnected: true, statusLoaded: true, lastSeen: null, serverNowMs: now),
        DeviceLink.offline,
      );
    });
  });

  group('activeRequestsAt (gerbang OR, sama dengan firmware)', () {
    test('permintaan yang belum habis dianggap aktif', () {
      final active = activeRequestsAt(
        requests: [req('a', 10, now - 60000)],
        stopAllAt: 0,
        ignoreBefore: 0,
        serverNowMs: now,
      );
      expect(active.length, 1);
    });

    test('permintaan kedaluwarsa tidak aktif', () {
      final active = activeRequestsAt(
        requests: [req('a', 1, now - 120000)], // 1 menit, sudah 2 menit lalu
        stopAllAt: 0,
        ignoreBefore: 0,
        serverNowMs: now,
      );
      expect(active, isEmpty);
    });

    test('stopAllAt membatalkan permintaan yang lebih lama', () {
      final active = activeRequestsAt(
        requests: [req('a', 10, now - 60000), req('b', 10, now - 5000)],
        stopAllAt: now - 20000,
        ignoreBefore: 0,
        serverNowMs: now,
      );
      expect(active.map((r) => r.uid), ['b']); // hanya yang dibuat SETELAH stop
    });

    test('ignoreBefore (failsafe/boot perangkat) membatalkan permintaan lama', () {
      final active = activeRequestsAt(
        requests: [req('a', 10, now - 60000)],
        stopAllAt: 0,
        ignoreBefore: now - 30000,
        serverNowMs: now,
      );
      expect(active, isEmpty);
    });

    test('durasi dipotong maksimal 60 menit', () {
      expect(req('a', 999, now).endsAt, now + 60 * 60000);
    });
  });

  group('parsing data Firebase', () {
    test('DeviceStatus.fromMap membaca struktur bersarang', () {
      final s = DeviceStatus.fromMap({
        'lastSeen': now,
        'rssi': -60,
        'pump': {'running': true, 'endsAt': now + 1000, 'activeRequests': 2, 'failsafe': 'none', 'ignoreBefore': 5},
        'fan': {'mode': 'slow', 'auto': true},
        'alert': 'none',
      });
      expect(s.lastSeen, now);
      expect(s.pumpRunning, isTrue);
      expect(s.pumpEndsAt, now + 1000);
      expect(s.ignoreBefore, 5);
      expect(s.fanMode, 'slow');
      expect(s.signalLevel, 3); // -60 dBm
    });

    test('DeviceStatus.fromMap tahan data kosong', () {
      final s = DeviceStatus.fromMap(<String, dynamic>{});
      expect(s.lastSeen, isNull);
      expect(s.pumpRunning, isFalse);
      expect(s.signalLevel, 0);
    });

    test('CommandsSnapshot.fromMap membaca requests, stopAllAt, fanMode', () {
      final c = CommandsSnapShot.fromMap({
        'requests': {
          'uid-1': {'durationMinutes': 10, 'requestedAt': now},
        },
        'stopAllAt': 42,
        'fanMode': 'fast',
      });
      expect(c.requests.single.uid, 'uid-1');
      expect(c.stopAllAt, 42);
      expect(c.fanMode, 'fast');
    });

    test('CommandsSnapshot.fromMap(null) = kosong', () {
      final c = CommandsSnapShot.fromMap(null);
      expect(c.requests, isEmpty);
      expect(c.fanMode, 'auto');
    });
  });

  group('format waktu', () {
    test('formatAgo', () {
      expect(formatAgo(1), '1 second ago');
      expect(formatAgo(12), '12 seconds ago');
      expect(formatAgo(180), '3 min ago');
      expect(formatAgo(7300), '2 h ago');
    });

    test('formatMinutes', () {
      expect(formatMinutes(45), '45m');
      expect(formatMinutes(65), '1h 05m');
    });
  });
}
