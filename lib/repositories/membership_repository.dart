import 'package:myshimizu/models/app_user.dart';
import 'package:myshimizu/models/membership.dart';

abstract interface class MembershipRepository {
  Stream<MemberInfo?> watchMember(String uid);
  Stream<bool> watchJoinRequestExists(String uid);
  Stream<Map<String, String>> watchMemberNames();
  Stream<List<JoinRequest>> watchJoinRequests();
  
  Future<void> requestJoin(AppUser user);
  Future<void> approve(JoinRequest request);
  Future<void> reject(String uid);
}