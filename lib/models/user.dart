enum UserRole { admin, youth, choir }

extension UserRoleX on UserRole {
  String get value => switch (this) {
    UserRole.admin => 'Admin',
    UserRole.youth => 'Youth',
    UserRole.choir => 'Choir',
  };

  static UserRole fromValue(String value) {
    switch (value.toLowerCase()) {
      case 'admin':
        return UserRole.admin;
      case 'youth':
        return UserRole.youth;
      case 'choir':
        return UserRole.choir;
      default:
        return UserRole.youth;
    }
  }
}

class User {
  final int? userId;
  final String firstName;
  final String lastName;
  final String username;
  final String passwordHash;
  final String role;
  final String status;
  final DateTime createdDate;

  const User({
    this.userId,
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.passwordHash,
    required this.role,
    required this.status,
    required this.createdDate,
  });

  UserRole get roleEnum => UserRoleX.fromValue(role);
  bool get isActive => status.toLowerCase() == 'active';
  String get fullName => '${firstName.trim()} ${lastName.trim()}'.trim();
  String get displayName => fullName.isNotEmpty ? fullName : username;

  User copyWith({
    int? userId,
    String? firstName,
    String? lastName,
    String? username,
    String? passwordHash,
    String? role,
    String? status,
    DateTime? createdDate,
  }) {
    return User(
      userId: userId ?? this.userId,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      username: username ?? this.username,
      passwordHash: passwordHash ?? this.passwordHash,
      role: role ?? this.role,
      status: status ?? this.status,
      createdDate: createdDate ?? this.createdDate,
    );
  }

  factory User.fromMap(Map<String, Object?> map) {
    return User(
      userId: map['UserID'] as int?,
      firstName: (map['FirstName'] as String?) ?? '',
      lastName: (map['LastName'] as String?) ?? '',
      username: map['Username'] as String,
      passwordHash: map['PasswordHash'] as String,
      role: map['Role'] as String,
      status: (map['Status'] as String?) ?? 'Active',
      createdDate: DateTime.parse(map['CreatedDate'] as String),
    );
  }

  Map<String, Object?> toMap() {
    return {
      'UserID': userId,
      'FirstName': firstName,
      'LastName': lastName,
      'Username': username,
      'PasswordHash': passwordHash,
      'Role': role,
      'Status': status,
      'CreatedDate': createdDate.toIso8601String(),
    };
  }
}
