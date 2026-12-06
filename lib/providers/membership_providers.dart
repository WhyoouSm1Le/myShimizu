import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:myshimizu/models/membership.dart';
import 'package:myshimizu/providers/auth_provider.dart';
import 'package:myshimizu/providers/repository_provider.dart';

T? dataOf<T>(AsyncValue<T> value) =>
    value.maybeWhen<T?>(data: (d) => d, orElse: () => null);

final myMemberInfoProvider = StreamProvider<MemberInfo?>((ref) {
  final user = ref.watch(authProvider);
  if (user == null) return const Stream<MemberInfo?>.empty();
  return ref.watch(membershipRepositoryProvider).watchMember(user.uid);
});

final myJoinRequestProvider = StreamProvider<bool>((ref) {
  final user = ref.watch(authProvider);
  if (user == null) return const Stream<bool>.empty();
  return ref.watch(membershipRepositoryProvider).watchJoinRequestExists(user.uid);
});

final membershipProvider = Provider<AsyncValue<Membership>>((ref) {
  final member = ref.watch(myMemberInfoProvider);
  final pending = ref.watch(myJoinRequestProvider);

  return member.when<AsyncValue<Membership>>(
    loading: () => const AsyncLoading<Membership>(),
    error: (error, stackTrace) => AsyncData<Membership>(const Membership(role: MemberRole.none)),
    data: (info) {
      if (info != null) {
        return AsyncData<Membership>(Membership(role: info.role, name: info.name));
      }
      return pending.when<AsyncValue<Membership>>(
        loading: () => const AsyncLoading<Membership>(),
        error: (error, stackTrace) => AsyncData<Membership>(Membership(role: MemberRole.none)),
        data: (requested) => AsyncData<Membership>(
          Membership(role: requested ? MemberRole.pending : MemberRole.none),
        ),
      );
    }
  );
});

final roleProvider = Provider<MemberRole>(
  (ref) => dataOf(ref.watch(membershipProvider))?.role ?? MemberRole.none,
);

final memberNamesProvider = StreamProvider<Map<String, String>>((ref) {
  if (!ref.watch(roleProvider).isMember) {
    return const Stream<Map<String, String>>.empty();
  }
  return ref.watch(membershipRepositoryProvider).watchMemberNames();
});

final joinRequestsProvider = StreamProvider<List<JoinRequest>>((ref) {
  if (!ref.watch(roleProvider).isOwner) {
    return const Stream<List<JoinRequest>>.empty();
  }
  return ref.watch(membershipRepositoryProvider).watchJoinRequests();
});