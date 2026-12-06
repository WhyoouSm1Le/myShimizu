import 'package:firebase_database/firebase_database.dart';
import 'package:myshimizu/data/firebase/firebase_helpers.dart';
import 'package:myshimizu/models/pump_history.dart';
import 'package:myshimizu/repositories/history_repository.dart';

class FirebaseHistoryRepository implements HistoryRepository {
  final FirebaseDatabase _db;
  final String _deviceId;

  FirebaseHistoryRepository(this._db, this._deviceId);

  @override
  Stream<List<PumpHistory>> watchRecent({int limit = 50}) => _db
          .ref('devices/$_deviceId/history')
          .orderByChild('startedAt')
          .limitToLast(limit)
          .onValue
          .map((event) {
        final map = asMap(event.snapshot.value);
        if (map == null) return <PumpHistory>[];
        final list = <PumpHistory>[];
        map.forEach((id, value) {
          if (value is Map<String, dynamic>) list.add(PumpHistory.fromMap(id, value));
        });
        list.sort((a, b) => b.startedAt.compareTo(a.startedAt));
        return list;
      });
}