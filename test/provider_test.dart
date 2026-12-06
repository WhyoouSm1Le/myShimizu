import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:myshimizu/domain/device_logic.dart';
import 'package:myshimizu/models/app_user.dart';
import 'package:myshimizu/models/device_status.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/models/pump_history.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/controllers.dart';
import 'package:myshimizu/providers/device_providers.dart';
import 'package:myshimizu/providers/membership_providers.dart';
import 'package:myshimizu/providers/repository_provider.dart';
import 'package:myshimizu/repositories/auth_repository.dart';
import 'package:myshimizu/repositories/cloud_repository.dart';
import 'package:myshimizu/repositories/failures.dart';
import 'package:myshimizu/repositories/history_repository.dart';
import 'package:myshimizu/repositories/membership_repository.dart';
import 'package:myshimizu/repositories/pump_repository.dart';

import 'device_logic.dart';

const rizky = AppUser(
  uid: 'uid-rizky',
  name: 'Rizky Pratama',
  email: 'rizky@aquacontrol.id',
);

/// Auth palsu: tanpa Firebase, tanpa internet.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.user});
  AppUser? user;
  String? failWith;
  final _controller = StreamController<AppUser?>.broadcast();

  @override
  Stream<AppUser?> userChanges() async* {
    yield user;
    yield* _controller.stream;
  }

  void _emit(AppUser? next) {
    user = next;
    _controller.add(next);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    if (failWith != null) throw AuthFailure(failWith!);
    _emit(AppUser(uid: 'uid-1', name: 'Rizky Pratama', email: email));
  }

  @override
  Future<void> register({required String name, required String email, required String password}) async {
    _emit(AppUser(uid: 'uid-2', name: name, email: email));
  }

  @override
  Future<void> signOut() async => _emit(null);
}

class FakeCloudRepository implements CloudRepository {
  FakeCloudRepository({this.connected = true, this.offsetMs = 0});
  final bool connected;
  final int offsetMs;

  @override
  Stream<bool> watchConnected() => Stream<bool>.value(connected);

  @override
  Stream<int> watchServerOffsetMs() => Stream<int>.value(offsetMs);
}

class FakePumpRepository implements PumpRepository {
  FakePumpRepository({this.status, this.commands = const CommandsSnapShot()});
  final DeviceStatus? status;
  final CommandsSnapShot commands;

  final requestedMinutes = <int>[];
  final withdrawnUids = <String>[];
  var stopAllCalls = 0;
  RepositoryFailure? failNext;

  @override
  Stream<DeviceStatus?> watchStatus() => Stream<DeviceStatus?>.value(status);

  @override
  Stream<CommandsSnapShot> watchCommands() => Stream<CommandsSnapShot>.value(commands);

  @override
  Future<void> requestRun({required AppUser user, required int minutes}) async {
    if (failNext != null) throw failNext!;
    requestedMinutes.add(minutes);
  }

  @override
  Future<void> withdraw(String uid) async => withdrawnUids.add(uid);

  @override
  Future<void> stopAll() async => stopAllCalls++;
}

class FakeMembershipRepository implements MembershipRepository {
  FakeMembershipRepository({this.member = const MemberInfo(role: MemberRole.owner, name: 'Rizky')});
  final MemberInfo? member;

  @override
  Stream<MemberInfo?> watchMember(String uid) => Stream<MemberInfo?>.value(member);

  @override
  Stream<bool> watchJoinRequestExists(String uid) => Stream<bool>.value(false);

  @override
  Stream<Map<String, String>> watchMemberNames() =>
      Stream<Map<String, String>>.value({'uid-rizky': 'Rizky', 'uid-dinda': 'Dinda'});

  @override
  Stream<List<JoinRequest>> watchJoinRequests() => Stream<List<JoinRequest>>.value(const []);

  @override
  Future<void> requestJoin(AppUser user) async {}

  @override
  Future<void> approve(JoinRequest request) async {}

  @override
  Future<void> reject(String uid) async {}
}

class FakeHistoryRepository implements HistoryRepository {
  @override
  Stream<List<PumpHistory>> watchRecent({int limit = 50}) =>
      Stream<List<PumpHistory>>.value(const []);
}

/// Membangun ProviderContainer dengan semua sumber data diganti repository palsu
/// dan jam diganti jam tetap (supaya hasil tes tidak bergantung waktu sungguhan).
Future<ProviderContainer> makeContainer({
  FakeAuthRepository? auth,
  FakeCloudRepository? cloud,
  FakePumpRepository? pump,
  FakeMembershipRepository? membership,
}) async {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
      cloudRepositoryProvider.overrideWithValue(cloud ?? FakeCloudRepository()),
      pumpRepositoryProvider.overrideWithValue(pump ?? FakePumpRepository()),
      membershipRepositoryProvider.overrideWithValue(membership ?? FakeMembershipRepository()),
      historyRepositoryProvider.overrideWithValue(FakeHistoryRepository()),
      clockProvider.overrideWith(
        (ref) => Stream<DateTime>.value(DateTime.fromMillisecondsSinceEpoch(now)),
      ),
    ],
  );
  addTearDown(container.dispose);

  // Di Riverpod 3, container.read() BUKAN pendengar: provider stream yang tidak
  // didengarkan di-pause. container.listen() menjaganya tetap aktif seperti UI asli.
  container.listen(authStateProvider, (previous, next) {});
  container.listen(pumpViewProvider, (previous, next) {});
  container.listen(membershipProvider, (previous, next) {});

  await pumpEventQueue(); // beri waktu semua stream palsu mengirim nilai awal
  return container;
}

void main() {
  group('auth', () {
    test('belum login: authProvider null', () async {
      final c = await makeContainer();
      expect(c.read(authProvider), isNull);
    });

    test('sesi tersimpan dipulihkan: authProvider berisi user', () async {
      final c = await makeContainer(auth: FakeAuthRepository(user: rizky));
      expect(c.read(authProvider)?.name, 'Rizky Pratama');
    });

    test('signIn gagal menghasilkan AsyncError berisi AuthFailure', () async {
      final auth = FakeAuthRepository()..failWith = 'Incorrect email or password.';
      final c = await makeContainer(auth: auth);

      await c.read(authControllerProvider.notifier).signIn('a@b.id', 'salah');

      final state = c.read(authControllerProvider);
      expect(state.hasError, isTrue);
      expect((state.error as AuthFailure).message, 'Incorrect email or password.');
    });
  });

  group('status perangkat & gerbang OR (pumpViewProvider)', () {
    test('perangkat online, pompa menyala, ada 2 permintaan', () async {
      final c = await makeContainer(
        auth: FakeAuthRepository(user: rizky),
        pump: FakePumpRepository(
          status: DeviceStatus(lastSeen: now - 5000, pumpRunning: true, pumpEndsAt: now + 120000),
          commands: CommandsSnapShot(requests: [
            const PumpRequest(uid: 'uid-rizky', durationMinutes: 10, requestedAt: now - 60000),
            const PumpRequest(uid: 'uid-dinda', durationMinutes: 5, requestedAt: now - 30000),
          ]),
        ),
      );

      final view = c.read(pumpViewProvider);
      expect(view.link, DeviceLink.connected);
      expect(view.running, isTrue);
      expect(view.remainingSeconds, 120);
      expect(view.mine?.uid, 'uid-rizky');
      expect(view.myRemainingSeconds, 540); // 10 menit - 1 menit berjalan
      expect(view.othersCount, 1);
    });

    test('denyut lama -> offline, dan pompa tidak dianggap menyala', () async {
      final c = await makeContainer(
        auth: FakeAuthRepository(user: rizky),
        pump: FakePumpRepository(
          status: DeviceStatus(lastSeen: now - 60000, pumpRunning: true, pumpEndsAt: now + 120000),
        ),
      );

      final view = c.read(pumpViewProvider);
      expect(view.link, DeviceLink.offline);
      expect(view.running, isFalse);
    });

    test('aplikasi sendiri tidak terhubung -> checking, bukan offline', () async {
      final c = await makeContainer(
        auth: FakeAuthRepository(user: rizky),
        cloud: FakeCloudRepository(connected: false),
        pump: FakePumpRepository(status: DeviceStatus(lastSeen: now - 600000)),
      );

      expect(c.read(pumpViewProvider).link, DeviceLink.checking);
    });

    test('stop darurat (stopAllAt) membatalkan permintaan saya', () async {
      final c = await makeContainer(
        auth: FakeAuthRepository(user: rizky),
        pump: FakePumpRepository(
          status: DeviceStatus(lastSeen: now - 1000),
          commands: CommandsSnapShot(
            requests: [const PumpRequest(uid: 'uid-rizky', durationMinutes: 10, requestedAt: now - 60000)],
            stopAllAt: now - 10000,
          ),
        ),
      );

      expect(c.read(pumpViewProvider).mine, isNull);
    });

    test('saya meminta tapi perangkat belum menyala -> starting', () async {
      final c = await makeContainer(
        auth: FakeAuthRepository(user: rizky),
        pump: FakePumpRepository(
          status: DeviceStatus(lastSeen: now - 1000, pumpRunning: false),
          commands: CommandsSnapShot(
            requests: [const PumpRequest(uid: 'uid-rizky', durationMinutes: 10, requestedAt: now - 2000)],
          ),
        ),
      );

      final view = c.read(pumpViewProvider);
      expect(view.starting, isTrue);
      expect(view.running, isFalse);
    });
  });

  group('aksi pompa (PumpController)', () {
    test('requestRun meneruskan durasi ke repository', () async {
      final pump = FakePumpRepository(status: DeviceStatus(lastSeen: now - 1000));
      final c = await makeContainer(auth: FakeAuthRepository(user: rizky), pump: pump);

      await c.read(pumpControllerProvider.notifier).requestRun(15);

      expect(pump.requestedMinutes, [15]);
      expect(c.read(pumpControllerProvider).hasError, isFalse);
    });

    test('requestRun yang ditolak menjadi AsyncError berisi pesan', () async {
      final pump = FakePumpRepository()..failNext = const RepositoryFailure('ESP32 offline');
      final c = await makeContainer(auth: FakeAuthRepository(user: rizky), pump: pump);

      await c.read(pumpControllerProvider.notifier).requestRun(10);

      final state = c.read(pumpControllerProvider);
      expect(state.hasError, isTrue);
      expect((state.error as RepositoryFailure).message, 'ESP32 offline');
    });

    test('withdraw hanya menarik permintaan MILIK SENDIRI', () async {
      final pump = FakePumpRepository();
      final c = await makeContainer(auth: FakeAuthRepository(user: rizky), pump: pump);

      await c.read(pumpControllerProvider.notifier).withdraw();

      expect(pump.withdrawnUids, ['uid-rizky']);
    });

    test('stopAll memanggil repository', () async {
      final pump = FakePumpRepository();
      final c = await makeContainer(auth: FakeAuthRepository(user: rizky), pump: pump);

      await c.read(pumpControllerProvider.notifier).stopAll();

      expect(pump.stopAllCalls, 1);
    });
  });

  group('keanggotaan', () {
    test('pemilik terbaca sebagai owner dan anggota', () async {
      final c = await makeContainer(auth: FakeAuthRepository(user: rizky));
      expect(c.read(roleProvider), MemberRole.owner);
      expect(c.read(roleProvider).isMember, isTrue);
    });

    test('bukan anggota dan belum meminta -> none', () async {
      final c = await makeContainer(
        auth: FakeAuthRepository(user: rizky),
        membership: FakeMembershipRepository(member: null),
      );
      expect(c.read(roleProvider), MemberRole.none);
      expect(c.read(roleProvider).isMember, isFalse);
    });
  });
}
