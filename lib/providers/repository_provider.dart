import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/data/firebase/firebase_auth_repository.dart';
import 'package:myshimizu/data/firebase/firebase_cloud_repository.dart';
import 'package:myshimizu/data/firebase/firebase_history_repository.dart';
import 'package:myshimizu/data/firebase/firebase_membership_repository.dart';
import 'package:myshimizu/data/firebase/firebase_pump_repository.dart';
import 'package:myshimizu/repositories/auth_repository.dart';
import 'package:myshimizu/repositories/cloud_repository.dart';
import 'package:myshimizu/repositories/history_repository.dart';
import 'package:myshimizu/repositories/membership_repository.dart';
import 'package:myshimizu/repositories/pump_repository.dart';

const kDeviceId = 'pump-01';

final firebaseDatabaseProvider = Provider<FirebaseDatabase>(
  (ref) => FirebaseDatabase.instance,
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(FirebaseAuth.instance),
);

final cloudRepositoryProvider = Provider<CloudRepository>(
  (ref) => FirebaseCloudRepository(ref.watch(firebaseDatabaseProvider)),
);

final pumpRepositoryProvider = Provider<PumpRepository>(
  (ref) => FirebasePumpRepository(ref.watch(firebaseDatabaseProvider), kDeviceId),
);

final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => FirebaseHistoryRepository(ref.watch(firebaseDatabaseProvider), kDeviceId),
);

final membershipRepositoryProvider = Provider<MembershipRepository>(
  (ref) => FirebaseMembershipRepository(ref.watch(firebaseDatabaseProvider), kDeviceId),
);