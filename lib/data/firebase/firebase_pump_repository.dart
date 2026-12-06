import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:myshimizu/data/firebase/firebase_helpers.dart';
import 'package:myshimizu/models/app_user.dart';
import 'package:myshimizu/models/device_status.dart';
import 'package:myshimizu/repositories/pump_repository.dart';

class FirebasePumpRepository implements PumpRepository{
  final FirebaseDatabase _db;
  final String _deviceId;

  FirebasePumpRepository(this._db, this._deviceId);

  DatabaseReference get _device => _db.ref('devices/$_deviceId');

  @override
  Stream<DeviceStatus?> watchStatus() => _device.child('status').onValue.map((event) {
        final map = asMap(event.snapshot.value);
        return map == null ? null : DeviceStatus.fromMap(map);
      });

  @override
  Stream<CommandsSnapShot> watchCommands() => _device
      .child('commands')
      .onValue
      .map((event) => CommandsSnapShot.fromMap(asMap(event.snapshot.value)));

  @override
  Future<void> requestRun({required AppUser user, required int minutes}) async {
    final historyKey = _device.child('history').push().key;
    try {
      await _device.update(<String, Object?>{
        'commands/requests/${user.uid}' : <String, Object?>{
          'durationMinutes': minutes,
          'requestedAt': ServerValue.timestamp,
        },
        'history/$historyKey': <String, Object?>{
          'uid': user.uid,
          'userName': user.name,
          'startedAt': ServerValue.timestamp,
          'durationMinutes': minutes,
        },
      }); 
    } on FirebaseException catch (e) {
      throw toFailure(
        e, 
        onDenied: 'The pump can’t be started right now. The ESP32 may be offline, '
            'or your account has no access.',
      );
    }
  }

  @override
  Future<void> withdraw(String uid) async {
    try {
      await _device.child('commands/requests/$uid').remove();
    } on FirebaseException catch (e) {
      throw toFailure(e, onDenied: 'You don’t have permission to cancel this request.');
    }
  }

  @override
  Future<void> stopAll() async {
    try {
      await _device.child('commands/stopAllAt').set(ServerValue.timestamp);
    } on FirebaseException catch (e) {
      throw toFailure(e, onDenied: 'Only the owner can use emergency stop.');
    }
  }
}