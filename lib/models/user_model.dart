enum UserRole { customer, vendor, admin }

class UserModel {
  const UserModel({
    required this.uid,
    required this.fullName,
    required this.email,
    required this.createdAt,
    this.photoUrl = '',
    this.phoneNumber = '',
    this.country = 'India',
    this.role = UserRole.customer,
  });

  final String uid;
  final String fullName;
  final String email;
  final DateTime createdAt;
  final String photoUrl;
  final String phoneNumber;
  final String country;
  final UserRole role;

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      uid: documentId,
      fullName: map['fullName'] as String? ?? '',
      email: map['email'] as String? ?? '',
      createdAt: _readUserDate(map['createdAt']),
      photoUrl: map['photoUrl'] as String? ?? '',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      country: map['country'] as String? ?? 'India',
      role: _readUserRole(map['role']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fullName': fullName,
      'email': email,
      'createdAt': createdAt,
      'photoUrl': photoUrl,
      'phoneNumber': phoneNumber,
      'country': country,
      'role': role.name,
    };
  }

  UserModel copyWith({
    String? fullName,
    String? email,
    DateTime? createdAt,
    String? photoUrl,
    String? phoneNumber,
    String? country,
    UserRole? role,
  }) {
    return UserModel(
      uid: uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      photoUrl: photoUrl ?? this.photoUrl,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      country: country ?? this.country,
      role: role ?? this.role,
    );
  }
}

UserRole _readUserRole(dynamic value) {
  for (final role in UserRole.values) {
    if (role.name == value) {
      return role;
    }
  }

  return UserRole.customer;
}

DateTime _readUserDate(dynamic value) {
  if (value is DateTime) {
    return value;
  }

  if (value != null) {
    try {
      final dynamic timestamp = value;
      return timestamp.toDate() as DateTime;
    } catch (_) {
      final parsed = DateTime.tryParse(value.toString());

      if (parsed != null) {
        return parsed;
      }
    }
  }

  return DateTime.fromMillisecondsSinceEpoch(0);
}
