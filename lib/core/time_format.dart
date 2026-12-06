String _two(int n) => n.toString().padLeft(2, '0');

String formatAgo(int seconds) {
  if (seconds < 60) return seconds == 1 ? '1 seconds ago' : '$seconds seconds ago';
  if (seconds < 3600) return '${seconds ~/ 60} min ago';
  return '${seconds ~/ 3600} h ago';
}

String formatClock(int epochMs) {
  final d = DateTime.fromMillisecondsSinceEpoch(epochMs);
  return '${_two(d.hour)}:${_two(d.minute)}';
}

String formatMinutes(int minutes) {
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return h > 0 ? '${h}h ${_two(m)}m' : '${m}m';
}