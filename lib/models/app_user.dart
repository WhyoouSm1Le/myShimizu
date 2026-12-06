class AppUser {
  final String uid;
  final String name;
  final String email;
  
  const AppUser({
    required this.uid,
    required this.name, 
    required this.email
  });

  @override
  bool operator ==(Object other) =>
      other is AppUser &&
      other.uid == uid &&
      other.name == name &&
      other.email == email;

  @override
  int get hashCode => Object.hash(uid, name, email);
}