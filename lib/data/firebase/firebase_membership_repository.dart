import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import 'package:myshimizu/data/firebase/firebase_helpers.dart';
import 'package:myshimizu/models/app_user.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/repositories/membership_repository.dart';

class FirebaseMembershipRepository implements MembershipRepository {
  FirebaseMembershipRepository(this._db, this._deviceId);

  final FirebaseDatabase _db;
  final String _deviceId;

  DatabaseReference get _device => _db.ref('devices/$_deviceId');

  @override
  Stream<MemberInfo?> watchMember(String uid) =>
      _device.child('members/$uid').onValue.map((event) {
        final map = asMap(event.snapshot.value);
        if (map == null) return null;
        final role = map['role'] == 'owner' ? MemberRole.owner : MemberRole.member;
        return MemberInfo(role: role, name: map['name'] as String?);
      });

  @override
  Stream<bool> watchJoinRequestExists(String uid) =>
      _device.child('joinRequests/$uid').onValue.map((event) => event.snapshot.exists);

  @override
  Stream<Map<String, String>> watchMemberNames() =>
      _device.child('members').onValue.map((event) {
        final map = asMap(event.snapshot.value);
        final names = <String, String>{};
        map?.forEach((uid, value) {
          if (value is Map<String, dynamic>) {
            names[uid] = (value['name'] as String?) ?? 'Member';
          }
        });
        return names;
      });

  @override
  Stream<List<JoinRequest>> watchJoinRequests() =>
      _device.child('joinRequests').onValue.map((event) {
        final map = asMap(event.snapshot.value);
        final list = <JoinRequest>[];
        map?.forEach((uid, value) {
          if (value is Map<String, dynamic>) {
            list.add(JoinRequest(
              uid: uid,
              name: (value['name'] as String?) ?? 'Unknown',
              email: (value['email'] as String?) ?? '',
              requestedAt: value['requestedAt'] is num ? (value['requestedAt'] as num).toInt() : 0,
            ));
          }
        });
        list.sort((a, b) => a.requestedAt.compareTo(b.requestedAt));
        return list;
      });

  @override
  Future<void> requestJoin(AppUser user) async {
    try {
      await _device.child('joinRequests/${user.uid}').set(<String, Object?>{
        'name': user.name,
        'email': user.email,
        'requestedAt': ServerValue.timestamp,
      });
    } on FirebaseException catch (e) {
      throw toFailure(e, onDenied: 'Your access request was rejected by the server.');
    }
  }

  @override
  Future<void> approve(JoinRequest request) async {
    try {
      await _device.update(<String, Object?>{
        'members/${request.uid}': <String, Object?>{'role': 'member', 'name': request.name},
        'joinRequests/${request.uid}': null,
      });
    } on FirebaseException catch (e) {
      throw toFailure(e, onDenied: 'Only the owner can approve members.');
    }
  }

  @override
  Future<void> reject(String uid) async {
    try {
      await _device.child('joinRequests/$uid').remove();
    } on FirebaseException catch (e) {
      throw toFailure(e, onDenied: 'Only the owner can decline requests.');
    }
  }
}
