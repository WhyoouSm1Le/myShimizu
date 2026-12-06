enum MemberRole { none, pending, member, owner }

extension MemberRoleX on MemberRole {
  bool get isMember => this == MemberRole.member || this == MemberRole.owner;
  bool get isOwner => this == MemberRole.owner;
}

class MemberInfo {
  final MemberRole role;
  final String? name;
  
  const MemberInfo({required this.role, required this.name});
}

class Membership {
  final MemberRole role;
  final String? name;

  const Membership({required this.role, this.name});
}

class JoinRequest {
  final String uid;
  final String name;
  final String email;
  final int requestedAt;

  const JoinRequest({
    required this.uid,
    required this.name,
    required this.email,
    required this.requestedAt,
  });
}