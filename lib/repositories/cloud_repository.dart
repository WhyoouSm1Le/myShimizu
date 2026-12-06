abstract interface class CloudRepository {
  Stream<bool> watchConnected();
  Stream<int> watchServerOffsetMs();
}