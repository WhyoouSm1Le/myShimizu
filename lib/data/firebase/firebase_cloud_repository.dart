import 'package:firebase_database/firebase_database.dart';
import 'package:myshimizu/repositories/cloud_repository.dart';

class FirebaseCloudRepository implements CloudRepository{
  final FirebaseDatabase _db;

  FirebaseCloudRepository(this._db);

  @override
  Stream<bool> watchConnected() =>
    _db.ref('.info/connected').onValue.map((e) => e.snapshot.value == true);

  @override
  Stream<int> watchServerOffsetMs() => _db
    .ref('.info/serverTimeOffset')
    .onValue
    .map((e) => (e.snapshot.value as num?)?.toInt() ?? 0);
}