import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../models/activity_log.dart';
import '../models/announcement.dart';
import '../models/choir_assignment.dart';
import '../models/schedule.dart';
import '../models/user.dart';

class DashboardCounts {
  final int users;
  final int schedules;
  final int announcements;
  final int logs;
  final int choirAssignments;
  final int unreadNotifications;

  const DashboardCounts({
    required this.users,
    required this.schedules,
    required this.announcements,
    required this.logs,
    required this.choirAssignments,
    required this.unreadNotifications,
  });
}

class DatabaseService {
  DatabaseService._();

  static final DatabaseService instance = DatabaseService._();

  Database? _database;

  Future<void> initialize() async {
    if (_database != null) {
      return;
    }
    if (kIsWeb) {
      throw UnsupportedError('This app is configured for local SQLite only.');
    }

    final factory = await _databaseFactory();
    final databasePath = await _databasePath();

    _database = await factory.openDatabase(
      databasePath,
      options: OpenDatabaseOptions(
        version: 10,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE Users (
              UserID INTEGER PRIMARY KEY AUTOINCREMENT,
              FirstName TEXT NOT NULL DEFAULT '',
              LastName TEXT NOT NULL DEFAULT '',
              Username TEXT NOT NULL UNIQUE,
              PasswordHash TEXT NOT NULL,
              Role TEXT NOT NULL,
              Status TEXT NOT NULL DEFAULT 'Active',
              CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
              ProfilePicturePath TEXT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE ActivityLogs (
              LogID INTEGER PRIMARY KEY AUTOINCREMENT,
              UserID INTEGER NOT NULL,
              ActionType TEXT NOT NULL,
              TargetID INTEGER NULL,
              Timestamp DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
              Description TEXT NULL,
              FOREIGN KEY (UserID) REFERENCES Users(UserID)
            )
          ''');
          await db.execute('''
            CREATE TABLE Schedules (
              ScheduleID INTEGER PRIMARY KEY AUTOINCREMENT,
              EventDate DATE NOT NULL,
              EventType TEXT NOT NULL,
              AssignedUser INTEGER NOT NULL,
              Status TEXT NOT NULL DEFAULT 'Draft',
              CreatedBy INTEGER NOT NULL,
              ParticipantLimit INTEGER NULL,
              TargetGroup TEXT NOT NULL DEFAULT 'Youth',
              Description TEXT NOT NULL DEFAULT '',
              FOREIGN KEY (AssignedUser) REFERENCES Users(UserID),
              FOREIGN KEY (CreatedBy) REFERENCES Users(UserID)
            )
          ''');
          await db.execute('''
            CREATE TABLE ScheduleParticipants (
              ScheduleID INTEGER NOT NULL,
              UserID INTEGER NOT NULL,
              JoinedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
              PRIMARY KEY (ScheduleID, UserID),
              FOREIGN KEY (ScheduleID) REFERENCES Schedules(ScheduleID) ON DELETE CASCADE,
              FOREIGN KEY (UserID) REFERENCES Users(UserID)
            )
          ''');
          await db.execute('''
            CREATE TABLE Announcements (
              AnnouncementID INTEGER PRIMARY KEY AUTOINCREMENT,
              Title TEXT NOT NULL,
              Message TEXT NOT NULL,
              TargetGroup TEXT NOT NULL,
              CreatedBy INTEGER NOT NULL,
              CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
              Status TEXT NOT NULL DEFAULT 'Draft',
              FOREIGN KEY (CreatedBy) REFERENCES Users(UserID)
            )
          ''');
          await _createChoirAssignmentTables(db);
          await _createSongBankTable(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          if (oldVersion < 2) {
            await db.execute(
              "ALTER TABLE Schedules ADD COLUMN Status TEXT NOT NULL DEFAULT 'Published'",
            );
            await db.execute(
              "ALTER TABLE Announcements ADD COLUMN Status TEXT NOT NULL DEFAULT 'Published'",
            );
          }
          if (oldVersion < 3) {
            await db.execute('''
              CREATE TABLE IF NOT EXISTS ScheduleParticipants (
                ScheduleID INTEGER NOT NULL,
                UserID INTEGER NOT NULL,
                JoinedAt DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
                PRIMARY KEY (ScheduleID, UserID),
                FOREIGN KEY (ScheduleID) REFERENCES Schedules(ScheduleID) ON DELETE CASCADE,
                FOREIGN KEY (UserID) REFERENCES Users(UserID)
              )
            ''');
          }
          if (oldVersion < 4) {
            await db.execute(
              'ALTER TABLE Schedules ADD COLUMN ParticipantLimit INTEGER NULL',
            );
          }
          if (oldVersion < 5) {
            // Recreate Schedules table without Role column
            await db.execute('''
              CREATE TABLE Schedules_new (
                ScheduleID INTEGER PRIMARY KEY AUTOINCREMENT,
                EventDate DATE NOT NULL,
                EventType TEXT NOT NULL,
                AssignedUser INTEGER NOT NULL,
                Status TEXT NOT NULL DEFAULT 'Draft',
                CreatedBy INTEGER NOT NULL,
              ParticipantLimit INTEGER NULL,
              TargetGroup TEXT NOT NULL DEFAULT 'Youth',
              Description TEXT NOT NULL DEFAULT '',
              FOREIGN KEY (AssignedUser) REFERENCES Users(UserID),
                FOREIGN KEY (CreatedBy) REFERENCES Users(UserID)
              )
            ''');
            await db.execute('''
              INSERT INTO Schedules_new (ScheduleID, EventDate, EventType, AssignedUser, Status, CreatedBy, ParticipantLimit, TargetGroup, Description)
              SELECT ScheduleID, EventDate, EventType, AssignedUser, Status, CreatedBy, ParticipantLimit, COALESCE(Role, 'Youth'), '' FROM Schedules
            ''');
            await db.execute('DROP TABLE Schedules');
            await db.execute('ALTER TABLE Schedules_new RENAME TO Schedules');
          }
          if (oldVersion < 6) {
            await db.execute(
              "ALTER TABLE Users ADD COLUMN FirstName TEXT NOT NULL DEFAULT ''",
            );
            await db.execute(
              "ALTER TABLE Users ADD COLUMN LastName TEXT NOT NULL DEFAULT ''",
            );
          }
          if (oldVersion < 7) {
            await _createChoirAssignmentTables(db);
          }
          if (oldVersion >= 5 && oldVersion < 8) {
            await db.execute(
              "ALTER TABLE Schedules ADD COLUMN TargetGroup TEXT NOT NULL DEFAULT 'Youth'",
            );
            await db.execute('''
              UPDATE Schedules
              SET TargetGroup = COALESCE(
                (SELECT Role FROM Users WHERE Users.UserID = Schedules.AssignedUser),
                'Youth'
              )
            ''');
          }
          if (oldVersion >= 5 && oldVersion < 9) {
            await db.execute(
              "ALTER TABLE Schedules ADD COLUMN Description TEXT NOT NULL DEFAULT ''",
            );
          }
          if (oldVersion < 10) {
            await _createSongBankTable(db);
          }
        },
      ),
    );

    await _seedDefaults();
  }

  Future<DatabaseFactory> _databaseFactory() async {
    if (Platform.isAndroid || Platform.isIOS) {
      return sqflite.databaseFactory;
    }
    sqfliteFfiInit();
    return databaseFactoryFfi;
  }

  Future<String> _databasePath() async {
    if (Platform.isAndroid || Platform.isIOS) {
      final databasesPath = await sqflite.getDatabasesPath();
      return p.join(databasesPath, 'cycsas_local.db');
    }
    return p.join(Directory.current.path, 'cycsas_local.db');
  }

  Database get _db {
    final db = _database;
    if (db == null) {
      throw StateError('Database not initialized');
    }
    return db;
  }

  Future<void> _createChoirAssignmentTables(dynamic db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ChoirAssignments (
        AssignmentID INTEGER PRIMARY KEY AUTOINCREMENT,
        ServiceDate DATE NOT NULL,
        ServiceTime TEXT NOT NULL,
        Location TEXT NOT NULL,
        Notes TEXT NOT NULL DEFAULT '',
        GospelText TEXT NOT NULL DEFAULT '',
        CreatedBy INTEGER NOT NULL,
        CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (CreatedBy) REFERENCES Users(UserID)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ChoirAssignmentSingers (
        SingerID INTEGER PRIMARY KEY AUTOINCREMENT,
        AssignmentID INTEGER NOT NULL,
        UserID INTEGER NOT NULL,
        RolePart TEXT NOT NULL,
        FOREIGN KEY (AssignmentID) REFERENCES ChoirAssignments(AssignmentID) ON DELETE CASCADE,
        FOREIGN KEY (UserID) REFERENCES Users(UserID)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ChoirAssignmentSongs (
        SongID INTEGER PRIMARY KEY AUTOINCREMENT,
        AssignmentID INTEGER NOT NULL,
        Title TEXT NOT NULL,
        Lyrics TEXT NOT NULL,
        SortOrder INTEGER NOT NULL,
        FOREIGN KEY (AssignmentID) REFERENCES ChoirAssignments(AssignmentID) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS AppNotifications (
        NotificationID INTEGER PRIMARY KEY AUTOINCREMENT,
        UserID INTEGER NOT NULL,
        Title TEXT NOT NULL,
        Message TEXT NOT NULL,
        Type TEXT NOT NULL,
        TargetID INTEGER NULL,
        IsRead INTEGER NOT NULL DEFAULT 0,
        CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
        FOREIGN KEY (UserID) REFERENCES Users(UserID)
      )
    ''');
  }

  Future<void> _createSongBankTable(dynamic db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS SongBank (
        SongID INTEGER PRIMARY KEY AUTOINCREMENT,
        Title TEXT NOT NULL,
        Lyrics TEXT NOT NULL,
        CreatedDate DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
      )
    ''');
  }

  String hashPassword(String password) {
    return sha256.convert(password.codeUnits).toString();
  }

  Future<void> _seedDefaults() async {
    await _db.delete(
      'ScheduleParticipants',
      where: 'UserID IN (SELECT UserID FROM Users WHERE Username IN (?, ?))',
      whereArgs: ['choir_member', 'youth_member'],
    );
    await _db.delete(
      'Schedules',
      where:
          'AssignedUser IN (SELECT UserID FROM Users WHERE Username IN (?, ?)) OR CreatedBy IN (SELECT UserID FROM Users WHERE Username IN (?, ?))',
      whereArgs: [
        'choir_member',
        'youth_member',
        'choir_member',
        'youth_member',
      ],
    );
    await _db.delete(
      'Announcements',
      where: 'CreatedBy IN (SELECT UserID FROM Users WHERE Username IN (?, ?))',
      whereArgs: ['choir_member', 'youth_member'],
    );
    await _db.delete(
      'ActivityLogs',
      where: 'UserID IN (SELECT UserID FROM Users WHERE Username IN (?, ?))',
      whereArgs: ['choir_member', 'youth_member'],
    );
    await _db.delete(
      'Users',
      where: 'Username IN (?, ?)',
      whereArgs: ['choir_member', 'youth_member'],
    );

    final count = _firstIntValue(
      await _db.rawQuery('SELECT COUNT(*) FROM Users'),
    );
    if ((count ?? 0) > 0) {
      return;
    }

    final now = DateTime.now().toIso8601String();
    final batch = _db.batch();
    batch.insert('Users', {
      'FirstName': 'Admin',
      'LastName': 'User',
      'Username': 'admin',
      'PasswordHash': hashPassword('admin123'),
      'Role': 'Admin',
      'Status': 'Active',
      'CreatedDate': now,
    });
    await batch.commit(noResult: true);

    final users = await getUsers();
    final admin = users.firstWhere((user) => user.roleEnum == UserRole.admin);

    await createAnnouncement(
      title: 'Welcome to St. Michael The Archangel Parish Youth Ministry',
      message: 'This system now runs fully offline using local SQLite data.',
      targetGroup: 'Youth',
      createdBy: admin.userId!,
      status: 'Published',
      logAction: false,
    );
    await logActivity(
      userId: admin.userId!,
      actionType: 'SEED_DATABASE',
      description:
          'Created default offline users, schedules, and announcement.',
    );
  }

  Future<User?> authenticate(String username, String password) async {
    final results = await _db.query(
      'Users',
      where: 'LOWER(Username) = ? AND PasswordHash = ? AND Status = ?',
      whereArgs: [username.toLowerCase(), hashPassword(password), 'Active'],
      limit: 1,
    );
    if (results.isEmpty) {
      return null;
    }
    final user = User.fromMap(results.first);
    await logActivity(
      userId: user.userId!,
      actionType: 'LOGIN',
      description: 'User logged in locally.',
    );
    return user;
  }

  Future<List<User>> getUsers({bool includeInactive = true}) async {
    final results = await _db.query(
      'Users',
      where: includeInactive ? null : 'Status = ?',
      whereArgs: includeInactive ? null : ['Active'],
      orderBy: 'LastName ASC, FirstName ASC, Username ASC',
    );
    return results.map(User.fromMap).toList();
  }

  Future<bool> isUsernameTaken(String username) async {
    final count =
        _firstIntValue(
          await _db.rawQuery(
            'SELECT COUNT(*) FROM Users WHERE LOWER(Username) = ?',
            [username.trim().toLowerCase()],
          ),
        ) ??
        0;
    return count > 0;
  }

  Future<DashboardCounts> getDashboardCounts(User user) async {
    final users =
        _firstIntValue(
          await _db.rawQuery(
            user.roleEnum == UserRole.admin
                ? 'SELECT COUNT(*) FROM Users WHERE Status = ?'
                : 'SELECT COUNT(*) FROM Users WHERE Role = ? AND Status = ?',
            user.roleEnum == UserRole.admin ? ['Active'] : [user.role, 'Active'],
          ),
        ) ??
        0;
    final schedules =
        _firstIntValue(
          await _db.rawQuery(
            user.roleEnum == UserRole.admin
                ? 'SELECT COUNT(*) FROM Schedules'
                : '''
                  SELECT COUNT(*)
                  FROM Schedules s
                  WHERE s.TargetGroup IN (?, ?) AND s.Status = ?
                ''',
            user.roleEnum == UserRole.admin
                ? null
                : [user.role, 'Both', 'Published'],
          ),
        ) ??
        0;
    final announcements =
        _firstIntValue(
          await _db.rawQuery(
            user.roleEnum == UserRole.admin
                ? 'SELECT COUNT(*) FROM Announcements'
                : 'SELECT COUNT(*) FROM Announcements WHERE TargetGroup IN (?, ?) AND Status = ?',
            user.roleEnum == UserRole.admin
                ? null
                : [user.role, 'Both', 'Published'],
          ),
        ) ??
        0;
    final logs =
        _firstIntValue(
          await _db.rawQuery(
            user.roleEnum == UserRole.admin
                ? 'SELECT COUNT(*) FROM ActivityLogs'
                : 'SELECT 0',
          ),
        ) ??
        0;
    final choirAssignments =
        _firstIntValue(
          await _db.rawQuery(
            user.roleEnum == UserRole.admin
                ? 'SELECT COUNT(*) FROM ChoirAssignments'
                : user.roleEnum == UserRole.choir
                ? '''
                  SELECT COUNT(DISTINCT ca.AssignmentID)
                  FROM ChoirAssignments ca
                  INNER JOIN ChoirAssignmentSingers cas ON cas.AssignmentID = ca.AssignmentID
                  WHERE cas.UserID = ?
                '''
                : 'SELECT 0',
            user.roleEnum == UserRole.choir ? [user.userId] : null,
          ),
        ) ??
        0;
    final unreadNotifications =
        _firstIntValue(
          await _db.rawQuery(
            'SELECT COUNT(*) FROM AppNotifications WHERE UserID = ? AND IsRead = 0',
            [user.userId],
          ),
        ) ??
        0;
    return DashboardCounts(
      users: users,
      schedules: schedules,
      announcements: announcements,
      logs: logs,
      choirAssignments: choirAssignments,
      unreadNotifications: unreadNotifications,
    );
  }

  Future<User> createUser({
    required String firstName,
    required String lastName,
    required String username,
    required String password,
    required String role,
    required int actingUserId,
  }) async {
    final id = await _db.insert('Users', {
      'FirstName': firstName.trim(),
      'LastName': lastName.trim(),
      'Username': username.trim(),
      'PasswordHash': hashPassword(password),
      'Role': role,
      'Status': 'Active',
      'CreatedDate': DateTime.now().toIso8601String(),
    });
    await logActivity(
      userId: actingUserId,
      actionType: 'CREATE_USER',
      targetId: id,
      description: 'Created user $username.',
    );
    return getUserById(id);
  }

  Future<User> registerUser({
    required String firstName,
    required String lastName,
    required String username,
    required String password,
    required String role,
  }) async {
    final id = await _db.insert('Users', {
      'FirstName': firstName.trim(),
      'LastName': lastName.trim(),
      'Username': username.trim(),
      'PasswordHash': hashPassword(password),
      'Role': role,
      'Status': 'Active',
      'CreatedDate': DateTime.now().toIso8601String(),
    });
    await logActivity(
      userId: id,
      actionType: 'REGISTER_USER',
      targetId: id,
      description: 'User created a $role account.',
    );
    return getUserById(id);
  }

  Future<User> updateUser({
    required int userId,
    required String firstName,
    required String lastName,
    required String username,
    required String role,
    required String status,
    String? newPassword,
    required int actingUserId,
  }) async {
    final values = <String, Object?>{
      'FirstName': firstName.trim(),
      'LastName': lastName.trim(),
      'Username': username.trim(),
      'Role': role,
      'Status': status,
    };
    if (newPassword != null && newPassword.isNotEmpty) {
      values['PasswordHash'] = hashPassword(newPassword);
    }
    await _db.update('Users', values, where: 'UserID = ?', whereArgs: [userId]);
    await logActivity(
      userId: actingUserId,
      actionType: 'UPDATE_USER',
      targetId: userId,
      description: 'Updated user $username.',
    );
    return getUserById(userId);
  }

  Future<void> setUserStatus({
    required int userId,
    required String status,
    required int actingUserId,
  }) async {
    await _db.update(
      'Users',
      {'Status': status},
      where: 'UserID = ?',
      whereArgs: [userId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'SET_USER_STATUS',
      targetId: userId,
      description: 'Changed user status to $status.',
    );
  }

  Future<bool> changePassword({
    required int userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    final user = await getUserById(userId);
    if (user.passwordHash != hashPassword(oldPassword)) {
      return false;
    }
    await _db.update(
      'Users',
      {'PasswordHash': hashPassword(newPassword)},
      where: 'UserID = ?',
      whereArgs: [userId],
    );
    await logActivity(
      userId: userId,
      actionType: 'CHANGE_PASSWORD',
      description: 'User changed their password.',
    );
    return true;
  }

  Future<User> getUserById(int userId) async {
    final results = await _db.query(
      'Users',
      where: 'UserID = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return User.fromMap(results.first);
  }

  Future<List<ChoirAssignment>> getChoirAssignmentsForUser(User user) async {
    final results = user.roleEnum == UserRole.admin
        ? await _db.query('ChoirAssignments', orderBy: 'ServiceDate DESC')
        : user.roleEnum == UserRole.choir
        ? await _db.rawQuery(
            '''
              SELECT DISTINCT ca.*
              FROM ChoirAssignments ca
              INNER JOIN ChoirAssignmentSingers cas ON cas.AssignmentID = ca.AssignmentID
              WHERE cas.UserID = ?
              ORDER BY ca.ServiceDate DESC
            ''',
            [user.userId],
          )
        : <Map<String, Object?>>[];
    return results.map(ChoirAssignment.fromMap).toList();
  }

  Future<ChoirAssignmentDetails> getChoirAssignmentDetails(
    int assignmentId,
  ) async {
    final assignmentRows = await _db.query(
      'ChoirAssignments',
      where: 'AssignmentID = ?',
      whereArgs: [assignmentId],
      limit: 1,
    );
    final singers = await _db.rawQuery(
      '''
        SELECT cas.*, u.FirstName, u.LastName, u.Username
        FROM ChoirAssignmentSingers cas
        INNER JOIN Users u ON u.UserID = cas.UserID
        WHERE cas.AssignmentID = ?
        ORDER BY cas.SingerID ASC
      ''',
      [assignmentId],
    );
    final songs = await _db.query(
      'ChoirAssignmentSongs',
      where: 'AssignmentID = ?',
      whereArgs: [assignmentId],
      orderBy: 'SortOrder ASC',
    );
    return ChoirAssignmentDetails(
      assignment: ChoirAssignment.fromMap(assignmentRows.first),
      singers: singers.map(ChoirAssignedSinger.fromMap).toList(),
      songs: songs.map(ChoirSong.fromMap).toList(),
    );
  }

  Future<int> createChoirAssignment({
    required DateTime serviceDate,
    required String serviceTime,
    required String location,
    required String notes,
    required String gospelText,
    required List<Map<String, Object?>> singers,
    required List<Map<String, Object?>> songs,
    required int createdBy,
  }) async {
    final now = DateTime.now().toIso8601String();
    final id = await _db.transaction((txn) async {
      final assignmentId = await txn.insert('ChoirAssignments', {
        'ServiceDate': serviceDate.toIso8601String().split('T').first,
        'ServiceTime': serviceTime,
        'Location': location.trim(),
        'Notes': notes.trim(),
        'GospelText': gospelText.trim(),
        'CreatedBy': createdBy,
        'CreatedDate': now,
      });
      for (final singer in singers) {
        await txn.insert('ChoirAssignmentSingers', {
          'AssignmentID': assignmentId,
          'UserID': singer['userId'],
          'RolePart': (singer['rolePart'] as String).trim(),
        });
        await txn.insert('AppNotifications', {
          'UserID': singer['userId'],
          'Title': 'Sunday choir assignment',
          'Message': 'You have been assigned for Sunday service.',
          'Type': 'CHOIR_ASSIGNMENT',
          'TargetID': assignmentId,
          'IsRead': 0,
          'CreatedDate': now,
        });
      }
      for (var index = 0; index < songs.length; index++) {
        final song = songs[index];
        await txn.insert('ChoirAssignmentSongs', {
          'AssignmentID': assignmentId,
          'Title': (song['title'] as String).trim(),
          'Lyrics': (song['lyrics'] as String).trim(),
          'SortOrder': index,
        });
      }
      return assignmentId;
    });
    await logActivity(
      userId: createdBy,
      actionType: 'CREATE_CHOIR_ASSIGNMENT',
      targetId: id,
      description: 'Created Sunday choir assignment $id.',
    );
    return id;
  }

  Future<void> deleteChoirAssignment({
    required int assignmentId,
    required int actingUserId,
  }) async {
    await _db.delete(
      'AppNotifications',
      where: 'Type = ? AND TargetID = ?',
      whereArgs: ['CHOIR_ASSIGNMENT', assignmentId],
    );
    await _db.delete(
      'ChoirAssignments',
      where: 'AssignmentID = ?',
      whereArgs: [assignmentId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'DELETE_CHOIR_ASSIGNMENT',
      targetId: assignmentId,
      description: 'Deleted Sunday choir assignment $assignmentId.',
    );
  }

  Future<List<AppNotification>> getNotificationsForUser(int userId) async {
    final results = await _db.query(
      'AppNotifications',
      where: 'UserID = ?',
      whereArgs: [userId],
      orderBy: 'CreatedDate DESC',
    );
    return results.map(AppNotification.fromMap).toList();
  }

  Future<void> markNotificationRead(int notificationId) async {
    await _db.update(
      'AppNotifications',
      {'IsRead': 1},
      where: 'NotificationID = ?',
      whereArgs: [notificationId],
    );
  }

  Future<void> markChoirAssignmentNotificationsRead(int userId) async {
    await _db.update(
      'AppNotifications',
      {'IsRead': 1},
      where: 'UserID = ? AND Type = ?',
      whereArgs: [userId, 'CHOIR_ASSIGNMENT'],
    );
  }

  Future<List<SongBankItem>> getSongBank() async {
    final results = await _db.query('SongBank', orderBy: 'Title ASC');
    return results.map(SongBankItem.fromMap).toList();
  }

  Future<void> createSongBankItem({
    required String title,
    required String lyrics,
    required int createdBy,
  }) async {
    final id = await _db.insert('SongBank', {
      'Title': title.trim(),
      'Lyrics': lyrics.trim(),
      'CreatedDate': DateTime.now().toIso8601String(),
    });
    await logActivity(
      userId: createdBy,
      actionType: 'CREATE_SONG_BANK_ITEM',
      targetId: id,
      description: 'Added song to bank: $title.',
    );
  }

  Future<void> updateSongBankItem({
    required int songId,
    required String title,
    required String lyrics,
    required int actingUserId,
  }) async {
    await _db.update(
      'SongBank',
      {
        'Title': title.trim(),
        'Lyrics': lyrics.trim(),
      },
      where: 'SongID = ?',
      whereArgs: [songId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'UPDATE_SONG_BANK_ITEM',
      targetId: songId,
      description: 'Updated song bank item: $title.',
    );
  }

  Future<void> deleteSongBankItem({
    required int songId,
    required int actingUserId,
  }) async {
    await _db.delete('SongBank', where: 'SongID = ?', whereArgs: [songId]);
    await logActivity(
      userId: actingUserId,
      actionType: 'DELETE_SONG_BANK_ITEM',
      targetId: songId,
      description: 'Deleted song bank item $songId.',
    );
  }

  Future<List<Schedule>> getSchedulesForUser(User user) async {
    final results = user.roleEnum == UserRole.admin
        ? await _db.query('Schedules', orderBy: 'EventDate ASC')
        : await _db.rawQuery(
            '''
              SELECT s.*
              FROM Schedules s
              WHERE s.TargetGroup IN (?, ?) AND s.Status = ?
              ORDER BY s.EventDate ASC
            ''',
            [user.role, 'Both', 'Published'],
          );
    return results.map(Schedule.fromMap).toList();
  }

  Future<Schedule> createSchedule({
    required DateTime eventDate,
    required String eventType,
    required int assignedUser,
    required int createdBy,
    required String targetGroup,
    required String description,
    String status = 'Draft',
    int? participantLimit,
    bool logAction = true,
  }) async {
    final id = await _db.insert('Schedules', {
      'EventDate': eventDate.toIso8601String().split('T').first,
      'EventType': eventType.trim(),
      'AssignedUser': assignedUser,
      'CreatedBy': createdBy,
      'Status': status,
      'ParticipantLimit': participantLimit,
      'TargetGroup': targetGroup,
      'Description': description.trim(),
    });
    if (logAction) {
      await logActivity(
        userId: createdBy,
        actionType: 'CREATE_SCHEDULE',
        targetId: id,
        description: 'Created a $status schedule for user $assignedUser.',
      );
    }
    return getScheduleById(id);
  }

  Future<Schedule> updateSchedule({
    required int scheduleId,
    required DateTime eventDate,
    required String eventType,
    required int assignedUser,
    required String status,
    required String targetGroup,
    required String description,
    int? participantLimit,
    required int actingUserId,
  }) async {
    await _db.update(
      'Schedules',
      {
        'EventDate': eventDate.toIso8601String().split('T').first,
        'EventType': eventType.trim(),
        'AssignedUser': assignedUser,
        'Status': status,
        'ParticipantLimit': participantLimit,
        'TargetGroup': targetGroup,
        'Description': description.trim(),
      },
      where: 'ScheduleID = ?',
      whereArgs: [scheduleId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'UPDATE_SCHEDULE',
      targetId: scheduleId,
      description: 'Updated schedule $scheduleId to $status.',
    );
    return getScheduleById(scheduleId);
  }

  Future<void> deleteSchedule({
    required int scheduleId,
    required int actingUserId,
  }) async {
    await _db.delete(
      'ScheduleParticipants',
      where: 'ScheduleID = ?',
      whereArgs: [scheduleId],
    );
    await _db.delete(
      'Schedules',
      where: 'ScheduleID = ?',
      whereArgs: [scheduleId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'DELETE_SCHEDULE',
      targetId: scheduleId,
      description: 'Deleted schedule $scheduleId.',
    );
  }

  Future<Schedule> getScheduleById(int scheduleId) async {
    final results = await _db.query(
      'Schedules',
      where: 'ScheduleID = ?',
      whereArgs: [scheduleId],
      limit: 1,
    );
    return Schedule.fromMap(results.first);
  }

  Future<List<User>> getScheduleParticipants(int scheduleId) async {
    final results = await _db.rawQuery(
      '''
        SELECT u.*
        FROM ScheduleParticipants sp
        INNER JOIN Users u ON u.UserID = sp.UserID
        WHERE sp.ScheduleID = ?
        ORDER BY sp.JoinedAt ASC, u.Username ASC
      ''',
      [scheduleId],
    );
    return results.map(User.fromMap).toList();
  }

  Future<bool> joinSchedule({
    required int scheduleId,
    required int userId,
  }) async {
    final schedule = await getScheduleById(scheduleId);
    if (schedule.participantLimit != null) {
      final currentCount = (await getScheduleParticipants(scheduleId)).length;
      if (currentCount >= schedule.participantLimit!) {
        return false;
      }
    }
    await _db.insert('ScheduleParticipants', {
      'ScheduleID': scheduleId,
      'UserID': userId,
      'JoinedAt': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await logActivity(
      userId: userId,
      actionType: 'JOIN_SCHEDULE',
      targetId: scheduleId,
      description: 'Marked as going to schedule $scheduleId.',
    );
    return true;
  }

  Future<void> leaveSchedule({
    required int scheduleId,
    required int userId,
  }) async {
    await _db.delete(
      'ScheduleParticipants',
      where: 'ScheduleID = ? AND UserID = ?',
      whereArgs: [scheduleId, userId],
    );
    await logActivity(
      userId: userId,
      actionType: 'LEAVE_SCHEDULE',
      targetId: scheduleId,
      description: 'Removed going status from schedule $scheduleId.',
    );
  }

  Future<List<Announcement>> getAnnouncementsForUser(User user) async {
    final results = await _db.query(
      'Announcements',
      where: user.roleEnum == UserRole.admin
          ? null
          : 'TargetGroup IN (?, ?) AND Status = ?',
      whereArgs: user.roleEnum == UserRole.admin
          ? null
          : [user.role, 'Both', 'Published'],
      orderBy: 'CreatedDate DESC',
    );
    return results.map(Announcement.fromMap).toList();
  }

  Future<Announcement> createAnnouncement({
    required String title,
    required String message,
    required String targetGroup,
    required int createdBy,
    String status = 'Draft',
    bool logAction = true,
  }) async {
    final id = await _db.insert('Announcements', {
      'Title': title.trim(),
      'Message': message.trim(),
      'TargetGroup': targetGroup,
      'CreatedBy': createdBy,
      'CreatedDate': DateTime.now().toIso8601String(),
      'Status': status,
    });
    if (logAction) {
      await logActivity(
        userId: createdBy,
        actionType: 'CREATE_ANNOUNCEMENT',
        targetId: id,
        description: 'Created a $status announcement: $title.',
      );
    }
    return getAnnouncementById(id);
  }

  Future<Announcement> updateAnnouncement({
    required int announcementId,
    required String title,
    required String message,
    required String targetGroup,
    required String status,
    required int actingUserId,
  }) async {
    await _db.update(
      'Announcements',
      {
        'Title': title.trim(),
        'Message': message.trim(),
        'TargetGroup': targetGroup,
        'Status': status,
      },
      where: 'AnnouncementID = ?',
      whereArgs: [announcementId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'UPDATE_ANNOUNCEMENT',
      targetId: announcementId,
      description: 'Updated announcement $announcementId to $status.',
    );
    return getAnnouncementById(announcementId);
  }

  Future<void> deleteAnnouncement({
    required int announcementId,
    required int actingUserId,
  }) async {
    await _db.delete(
      'Announcements',
      where: 'AnnouncementID = ?',
      whereArgs: [announcementId],
    );
    await logActivity(
      userId: actingUserId,
      actionType: 'DELETE_ANNOUNCEMENT',
      targetId: announcementId,
      description: 'Deleted announcement $announcementId.',
    );
  }

  Future<Announcement> getAnnouncementById(int announcementId) async {
    final results = await _db.query(
      'Announcements',
      where: 'AnnouncementID = ?',
      whereArgs: [announcementId],
      limit: 1,
    );
    return Announcement.fromMap(results.first);
  }

  Future<List<ActivityLog>> getActivityLogs() async {
    final results = await _db.rawQuery('''
      SELECT al.*,
        COALESCE(NULLIF(TRIM(COALESCE(u.FirstName, '') || ' ' || COALESCE(u.LastName, '')), ''), u.Username, 'Unknown user') AS UserDisplayName
      FROM ActivityLogs al
      LEFT JOIN Users u ON u.UserID = al.UserID
      ORDER BY al.Timestamp DESC
    ''');
    return results.map(ActivityLog.fromMap).toList();
  }

  Future<String> exportAdminPdfReport() async {
    final schedules = await _db.rawQuery('''
      SELECT s.*, COUNT(sp.UserID) AS JoinerCount
      FROM Schedules s
      LEFT JOIN ScheduleParticipants sp ON sp.ScheduleID = s.ScheduleID
      GROUP BY s.ScheduleID
      ORDER BY s.EventDate DESC
    ''');
    final joiners = await _db.rawQuery('''
      SELECT s.EventType, s.EventDate,
        COALESCE(NULLIF(TRIM(u.FirstName || ' ' || u.LastName), ''), u.Username) AS UserDisplayName,
        u.Role
      FROM ScheduleParticipants sp
      INNER JOIN Schedules s ON s.ScheduleID = sp.ScheduleID
      INNER JOIN Users u ON u.UserID = sp.UserID
      ORDER BY s.EventDate DESC, UserDisplayName ASC
    ''');
    final announcements = await _db.query(
      'Announcements',
      orderBy: 'CreatedDate DESC',
    );
    final logs = await getActivityLogs();

    final lines = <String>[
      'CYC-SAS Admin Report',
      'Generated: ${DateTime.now().toIso8601String().split('.').first}',
      '',
      'SCHEDULES',
      ...schedules.map((row) {
        final limit = row['ParticipantLimit'];
        final joinerCount = row['JoinerCount'] ?? 0;
        return '- ${row['EventDate']} | ${row['EventType']} | Target: ${row['TargetGroup']} | Status: ${row['Status']} | Joiners: $joinerCount/${limit ?? 'No limit'} | ${row['Description']}';
      }),
      '',
      'ANNOUNCEMENTS',
      ...announcements.map(
        (row) =>
            '- ${row['CreatedDate']} | ${row['Title']} | Target: ${row['TargetGroup']} | Status: ${row['Status']}',
      ),
      '',
      'SCHEDULE JOINERS',
      if (joiners.isEmpty) '- No joiners recorded.',
      ...joiners.map(
        (row) =>
            '- ${row['EventDate']} | ${row['EventType']} | ${row['UserDisplayName']} (${row['Role']})',
      ),
      '',
      'ACTIVITY LOGS',
      ...logs.map(
        (log) =>
            '- ${log.timestamp.toIso8601String().split('.').first} | ${log.userDisplayName} | ${log.actionType} | ${log.description ?? 'No description'}',
      ),
    ];

    final bytes = _buildSimplePdf(lines);
    final outputDir = File(await _databasePath()).parent;
    final file = File(
      p.join(
        outputDir.path,
        'cycsas_admin_report_${DateTime.now().millisecondsSinceEpoch}.pdf',
      ),
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  List<int> _buildSimplePdf(List<String> sourceLines) {
    const linesPerPage = 42;
    final sanitized = sourceLines
        .expand((line) => _wrapPdfLine(_pdfText(line), 92))
        .toList();
    final pages = <List<String>>[];
    for (var i = 0; i < sanitized.length; i += linesPerPage) {
      pages.add(sanitized.sublist(i, math.min(i + linesPerPage, sanitized.length)));
    }
    if (pages.isEmpty) {
      pages.add(['No data.']);
    }

    final objects = <String>[];
    final pageObjectNumbers = <int>[];
    objects.add('<< /Type /Catalog /Pages 2 0 R >>');
    objects.add('');
    objects.add('<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>');

    for (final pageLines in pages) {
      final contentObjectNumber = objects.length + 2;
      final pageObjectNumber = objects.length + 1;
      pageObjectNumbers.add(pageObjectNumber);
      final content = StringBuffer('BT\n/F1 10 Tf\n50 790 Td\n14 TL\n');
      for (final line in pageLines) {
        content.writeln('(${_escapePdfString(line)}) Tj');
        content.writeln('T*');
      }
      content.write('ET');
      final stream = content.toString();
      objects.add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 3 0 R >> >> /Contents $contentObjectNumber 0 R >>',
      );
      objects.add('<< /Length ${stream.length} >>\nstream\n$stream\nendstream');
    }

    objects[1] =
        '<< /Type /Pages /Kids [${pageObjectNumbers.map((n) => '$n 0 R').join(' ')}] /Count ${pageObjectNumbers.length} >>';

    final buffer = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(latin1.encode(buffer.toString()).length);
      buffer.writeln('${i + 1} 0 obj');
      buffer.writeln(objects[i]);
      buffer.writeln('endobj');
    }
    final xrefOffset = latin1.encode(buffer.toString()).length;
    buffer.writeln('xref');
    buffer.writeln('0 ${objects.length + 1}');
    buffer.writeln('0000000000 65535 f ');
    for (var i = 1; i < offsets.length; i++) {
      buffer.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    buffer.writeln('trailer');
    buffer.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
    buffer.writeln('startxref');
    buffer.writeln(xrefOffset);
    buffer.write('%%EOF');
    return latin1.encode(buffer.toString());
  }

  List<String> _wrapPdfLine(String line, int maxLength) {
    if (line.length <= maxLength) {
      return [line];
    }
    final result = <String>[];
    var remaining = line;
    while (remaining.length > maxLength) {
      var splitAt = remaining.lastIndexOf(' ', maxLength);
      if (splitAt <= 0) {
        splitAt = maxLength;
      }
      result.add(remaining.substring(0, splitAt));
      remaining = remaining.substring(splitAt).trimLeft();
    }
    if (remaining.isNotEmpty) {
      result.add(remaining);
    }
    return result;
  }

  String _pdfText(String value) {
    return value
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _escapePdfString(String value) {
    return value.replaceAll(r'\', r'\\').replaceAll('(', r'\(').replaceAll(')', r'\)');
  }

  Future<void> logActivity({
    required int userId,
    required String actionType,
    int? targetId,
    String? description,
  }) async {
    await _db.insert('ActivityLogs', {
      'UserID': userId,
      'ActionType': actionType,
      'TargetID': targetId,
      'Timestamp': DateTime.now().toIso8601String(),
      'Description': description,
    });
  }

  int? _firstIntValue(List<Map<String, Object?>> rows) {
    if (rows.isEmpty) {
      return null;
    }
    final value = rows.first.values.first;
    if (value is int) {
      return value;
    }
    return int.tryParse(value.toString());
  }
}
