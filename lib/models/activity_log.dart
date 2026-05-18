class ActivityLog {
  final int? logId;
  final int userId;
  final String actionType;
  final int? targetId;
  final DateTime timestamp;
  final String? description;
  final String userDisplayName;

  const ActivityLog({
    this.logId,
    required this.userId,
    required this.actionType,
    this.targetId,
    required this.timestamp,
    this.description,
    required this.userDisplayName,
  });

  factory ActivityLog.fromMap(Map<String, Object?> map) {
    return ActivityLog(
      logId: map['LogID'] as int?,
      userId: map['UserID'] as int,
      actionType: map['ActionType'] as String,
      targetId: map['TargetID'] as int?,
      timestamp: DateTime.parse(map['Timestamp'] as String),
      description: map['Description'] as String?,
      userDisplayName: (map['UserDisplayName'] as String?) ?? 'Unknown user',
    );
  }
}
