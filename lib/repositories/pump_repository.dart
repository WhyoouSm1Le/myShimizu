import 'package:myshimizu/models/app_user.dart';
import 'package:myshimizu/models/device_status.dart';

abstract interface class PumpRepository {
  Stream<DeviceStatus?> watchStatus();
  Stream<CommandsSnapShot> watchCommands();

  Future<void> requestRun({required AppUser user, required int minutes});
  Future<void> withdraw(String uid);
  Future<void> stopAll();
}