class Schedule {
  final int? scheduleId;
  final DateTime eventDate;
  final String eventType;
  final int assignedUser;
  final int createdBy;
  final String status;
  final int? participantLimit;
  final String targetGroup;
  final String description;

  const Schedule({
    this.scheduleId,
    required this.eventDate,
    required this.eventType,
    required this.assignedUser,
    required this.createdBy,
    required this.status,
    this.participantLimit,
    required this.targetGroup,
    required this.description,
  });

  Schedule copyWith({
    int? scheduleId,
    DateTime? eventDate,
    String? eventType,
    int? assignedUser,
    int? createdBy,
    String? status,
    int? participantLimit,
    String? targetGroup,
    String? description,
  }) {
    return Schedule(
      scheduleId: scheduleId ?? this.scheduleId,
      eventDate: eventDate ?? this.eventDate,
      eventType: eventType ?? this.eventType,
      assignedUser: assignedUser ?? this.assignedUser,
      createdBy: createdBy ?? this.createdBy,
      status: status ?? this.status,
      participantLimit: participantLimit ?? this.participantLimit,
      targetGroup: targetGroup ?? this.targetGroup,
      description: description ?? this.description,
    );
  }

  factory Schedule.fromMap(Map<String, Object?> map) {
    return Schedule(
      scheduleId: map['ScheduleID'] as int?,
      eventDate: DateTime.parse(map['EventDate'] as String),
      eventType: map['EventType'] as String,
      assignedUser: map['AssignedUser'] as int,
      createdBy: map['CreatedBy'] as int,
      status: (map['Status'] as String?) ?? 'Draft',
      participantLimit: map['ParticipantLimit'] as int?,
      targetGroup: (map['TargetGroup'] as String?) ?? '',
      description: (map['Description'] as String?) ?? '',
    );
  }

  Map<String, Object?> toMap() {
    return {
      'ScheduleID': scheduleId,
      'EventDate': eventDate.toIso8601String().split('T').first,
      'EventType': eventType,
      'AssignedUser': assignedUser,
      'CreatedBy': createdBy,
      'Status': status,
      'ParticipantLimit': participantLimit,
      'TargetGroup': targetGroup,
      'Description': description,
    };
  }
}
