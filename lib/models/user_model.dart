/// Model data pengguna dari respons login backend GarongDex.
class User {
  final int id;
  final String username;
  final String displayName;
  final String role;
  final DateTime? createdAt;

  const User({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    this.createdAt,
  });

  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isWarga => role.toLowerCase() == 'warga';

  String get roleLabel => isAdmin ? 'Admin' : 'Warga';

  factory User.fromJson(Map<String, dynamic> json) {
    final username = (json['username'] ?? '').toString();
    final rawDisplayName =
        (json['display_name'] ?? username).toString().trim();
    final normalizedDisplayName =
        (username.toLowerCase() == 'ketuart' &&
                rawDisplayName.toLowerCase() == 'bang rt')
            ? 'Ketua RT'
            : rawDisplayName;

    return User(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: username,
      displayName: normalizedDisplayName,
      role: (json['role'] ?? 'warga').toString().toLowerCase(),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'display_name': displayName,
      'role': role,
      if (createdAt != null) 'created_at': createdAt!.toIso8601String(),
    };
  }
}

/// Respons lengkap dari endpoint POST /api/auth/login.
class LoginResponse {
  final String status;
  final String message;
  final String token;
  final User user;

  const LoginResponse({
    required this.status,
    required this.message,
    required this.token,
    required this.user,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>?) ?? json;
    final token = (data['token'] ?? '').toString();
    final userMap =
        (data['user'] as Map<String, dynamic>?) ?? <String, dynamic>{};

    return LoginResponse(
      status: (json['status'] ?? 'success').toString(),
      message: (json['message'] ?? 'Login berhasil').toString(),
      token: token,
      user: User.fromJson(userMap),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'status': status,
      'message': message,
      'data': {
        'token': token,
        'user': user.toJson(),
      },
    };
  }
}
