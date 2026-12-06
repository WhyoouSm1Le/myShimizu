import 'package:myshimizu/models/pump_history.dart';

abstract interface class HistoryRepository {
  Stream<List<PumpHistory>> watchRecent({int limit = 50});
}