class RepositoryFailure implements Exception {
  final String message;
  const RepositoryFailure(this.message);

  @override
  String toString() => message;
}