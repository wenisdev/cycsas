class ChoirAssignment {
  final int? assignmentId;
  final DateTime serviceDate;
  final String serviceTime;
  final String location;
  final String notes;
  final String gospelText;
  final int createdBy;
  final DateTime createdDate;

  const ChoirAssignment({
    this.assignmentId,
    required this.serviceDate,
    required this.serviceTime,
    required this.location,
    required this.notes,
    required this.gospelText,
    required this.createdBy,
    required this.createdDate,
  });

  factory ChoirAssignment.fromMap(Map<String, Object?> map) {
    return ChoirAssignment(
      assignmentId: map['AssignmentID'] as int?,
      serviceDate: DateTime.parse(map['ServiceDate'] as String),
      serviceTime: map['ServiceTime'] as String,
      location: map['Location'] as String,
      notes: (map['Notes'] as String?) ?? '',
      gospelText: (map['GospelText'] as String?) ?? '',
      createdBy: map['CreatedBy'] as int,
      createdDate: DateTime.parse(map['CreatedDate'] as String),
    );
  }
}

class ChoirAssignedSinger {
  final int? singerId;
  final int assignmentId;
  final int userId;
  final String rolePart;
  final String displayName;
  final String username;

  const ChoirAssignedSinger({
    this.singerId,
    required this.assignmentId,
    required this.userId,
    required this.rolePart,
    required this.displayName,
    required this.username,
  });

  factory ChoirAssignedSinger.fromMap(Map<String, Object?> map) {
    final firstName = (map['FirstName'] as String?) ?? '';
    final lastName = (map['LastName'] as String?) ?? '';
    final username = map['Username'] as String;
    final fullName = '$firstName $lastName'.trim();
    return ChoirAssignedSinger(
      singerId: map['SingerID'] as int?,
      assignmentId: map['AssignmentID'] as int,
      userId: map['UserID'] as int,
      rolePart: map['RolePart'] as String,
      displayName: fullName.isNotEmpty ? fullName : username,
      username: username,
    );
  }
}

class ChoirSong {
  final int? songId;
  final int assignmentId;
  final String title;
  final String lyrics;
  final int sortOrder;

  const ChoirSong({
    this.songId,
    required this.assignmentId,
    required this.title,
    required this.lyrics,
    required this.sortOrder,
  });

  factory ChoirSong.fromMap(Map<String, Object?> map) {
    return ChoirSong(
      songId: map['SongID'] as int?,
      assignmentId: map['AssignmentID'] as int,
      title: map['Title'] as String,
      lyrics: map['Lyrics'] as String,
      sortOrder: map['SortOrder'] as int,
    );
  }
}

class SongBankItem {
  final int? songId;
  final String title;
  final String lyrics;
  final DateTime createdDate;

  const SongBankItem({
    this.songId,
    required this.title,
    required this.lyrics,
    required this.createdDate,
  });

  factory SongBankItem.fromMap(Map<String, Object?> map) {
    return SongBankItem(
      songId: map['SongID'] as int?,
      title: map['Title'] as String,
      lyrics: map['Lyrics'] as String,
      createdDate: DateTime.parse(map['CreatedDate'] as String),
    );
  }
}

class ChoirAssignmentDetails {
  final ChoirAssignment assignment;
  final List<ChoirAssignedSinger> singers;
  final List<ChoirSong> songs;

  const ChoirAssignmentDetails({
    required this.assignment,
    required this.singers,
    required this.songs,
  });
}

class AppNotification {
  final int? notificationId;
  final int userId;
  final String title;
  final String message;
  final String type;
  final int? targetId;
  final bool isRead;
  final DateTime createdDate;

  const AppNotification({
    this.notificationId,
    required this.userId,
    required this.title,
    required this.message,
    required this.type,
    required this.targetId,
    required this.isRead,
    required this.createdDate,
  });

  factory AppNotification.fromMap(Map<String, Object?> map) {
    return AppNotification(
      notificationId: map['NotificationID'] as int?,
      userId: map['UserID'] as int,
      title: map['Title'] as String,
      message: map['Message'] as String,
      type: map['Type'] as String,
      targetId: map['TargetID'] as int?,
      isRead: (map['IsRead'] as int? ?? 0) == 1,
      createdDate: DateTime.parse(map['CreatedDate'] as String),
    );
  }
}
