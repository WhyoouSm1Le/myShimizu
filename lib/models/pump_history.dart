class PumpHistory {
  final String id;
  final String user;
  final DateTime startedAt;
  final int durationMinutes;
  
  const PumpHistory({
    required this.id,
    required this.user,
    required this.startedAt,
    required this.durationMinutes
  });

  factory PumpHistory.fromMap(String id, Map<String, dynamic> m) => PumpHistory(
    id: id, 
    user: (m['userName'] as String?) ?? 'Unknown',  
    startedAt: DateTime.fromMillisecondsSinceEpoch(
        m['startedAt'] is num ? (m['startedAt'] as num).toInt() : 0,
    ), 
    durationMinutes: m['durationMinutes'] is num ? (m['durationMinutes'] as num).toInt() : 0,
  );
}