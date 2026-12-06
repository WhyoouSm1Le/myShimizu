import 'package:firebase_core/firebase_core.dart';
import 'package:myshimizu/repositories/failures.dart';

Map<String, dynamic>? asMap(Object? value) {
  if (value is! Map) return null;
  return value.map<String, dynamic>(
    (key, v) => MapEntry(key.toString(), v is Map ? asMap(v) : v),
  );
}

RepositoryFailure toFailure(FirebaseException e, {required String onDenied}) {
  switch (e.code) {
    case 'permission-denied':
      return RepositoryFailure(onDenied);
    case 'network-error':
    case 'unavaible':
    case 'disconnected':
      return const RepositoryFailure('No connection to the cloud. Check your internet and try again.');
    default:
      return RepositoryFailure('Something went wrong (${e.code}). Please try again.');
  }
}