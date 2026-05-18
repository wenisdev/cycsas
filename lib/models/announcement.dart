class Announcement {
  final int? announcementId;
  final String title;
  final String message;
  final String targetGroup;
  final int createdBy;
  final DateTime createdDate;
  final String status;

  const Announcement({
    this.announcementId,
    required this.title,
    required this.message,
    required this.targetGroup,
    required this.createdBy,
    required this.createdDate,
    required this.status,
  });

  Announcement copyWith({
    int? announcementId,
    String? title,
    String? message,
    String? targetGroup,
    int? createdBy,
    DateTime? createdDate,
    String? status,
  }) {
    return Announcement(
      announcementId: announcementId ?? this.announcementId,
      title: title ?? this.title,
      message: message ?? this.message,
      targetGroup: targetGroup ?? this.targetGroup,
      createdBy: createdBy ?? this.createdBy,
      createdDate: createdDate ?? this.createdDate,
      status: status ?? this.status,
    );
  }

  factory Announcement.fromMap(Map<String, Object?> map) {
    return Announcement(
      announcementId: map['AnnouncementID'] as int?,
      title: map['Title'] as String,
      message: map['Message'] as String,
      targetGroup: map['TargetGroup'] as String,
      createdBy: map['CreatedBy'] as int,
      createdDate: DateTime.parse(map['CreatedDate'] as String),
      status: (map['Status'] as String?) ?? 'Draft',
    );
  }

  Map<String, Object?> toMap() {
    return {
      'AnnouncementID': announcementId,
      'Title': title,
      'Message': message,
      'TargetGroup': targetGroup,
      'CreatedBy': createdBy,
      'CreatedDate': createdDate.toIso8601String(),
      'Status': status,
    };
  }
}
