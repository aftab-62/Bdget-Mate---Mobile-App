/// Lightweight local authentication & profile store for Budget Mate.
class AuthUser {
  final String fullName;
  final String email;
  final String password;
  final String phone;

  const AuthUser({
    required this.fullName,
    required this.email,
    required this.password,
    this.phone = '+92 300 1234567',
  });

  AuthUser copyWith({
    String? fullName,
    String? email,
    String? password,
    String? phone,
  }) {
    return AuthUser(
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      password: password ?? this.password,
      phone: phone ?? this.phone,
    );
  }

  /// Returns uppercase avatar initials (1-2 letters).
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'A';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  /// First name for warm dashboard greeting.
  String get firstName {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return parts.isNotEmpty && parts.first.isNotEmpty ? parts.first : 'Aftab';
  }
}

class AuthResult {
  final bool success;
  final String? errorMessage;

  const AuthResult._({required this.success, this.errorMessage});

  factory AuthResult.ok() => const AuthResult._(success: true);
  factory AuthResult.fail(String message) =>
      AuthResult._(success: false, errorMessage: message);
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const AuthUser _defaultSeedUser = AuthUser(
    fullName: 'Aftab',
    email: 'hub.aftab@gmail.com',
    password: '1234',
    phone: '+92 300 1234567',
  );

  final Map<String, AuthUser> _registeredUsers = {
    'hub.aftab@gmail.com': _defaultSeedUser,
    'dailyflutterui@gmail.com': const AuthUser(
      fullName: 'DailyFlutterUI',
      email: 'dailyflutterui@gmail.com',
      password: 'password123',
      phone: '+92 321 7654321',
    ),
  };

  AuthUser? _currentUser;

  AuthUser? get currentUser => _currentUser;

  /// Active user (falls back to default Aftab profile if HomeScreen is opened directly).
  AuthUser get activeUser => _currentUser ?? _defaultSeedUser;

  static bool isValidEmail(String value) {
    final trimmed = value.trim();
    return RegExp(r'^[\w\.\-+]+@([\w\-]+\.)+[\w\-]{2,}$').hasMatch(trimmed);
  }

  AuthResult login({required String email, required String password}) {
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();

    if (!isValidEmail(normalizedEmail)) {
      return AuthResult.fail('Please enter a valid email address.');
    }
    if (trimmedPassword.length < 4) {
      return AuthResult.fail('Password must be at least 4 characters.');
    }

    final existing = _registeredUsers[normalizedEmail];
    if (existing != null) {
      if (existing.password != trimmedPassword) {
        return AuthResult.fail(
          'Incorrect password for $normalizedEmail.',
        );
      }
      _currentUser = existing;
      return AuthResult.ok();
    }

    final derivedName = normalizedEmail.split('@').first;
    _currentUser = AuthUser(
      fullName: derivedName,
      email: normalizedEmail,
      password: trimmedPassword,
    );
    return AuthResult.ok();
  }

  AuthResult register({
    required String fullName,
    required String email,
    required String password,
  }) {
    final trimmedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPassword = password.trim();

    if (trimmedName.isEmpty) {
      return AuthResult.fail('Please enter your full name.');
    }
    if (!isValidEmail(normalizedEmail)) {
      return AuthResult.fail('Please enter a valid email address.');
    }
    if (trimmedPassword.length < 4) {
      return AuthResult.fail('Password must be at least 4 characters.');
    }

    final user = AuthUser(
      fullName: trimmedName,
      email: normalizedEmail,
      password: trimmedPassword,
    );
    _registeredUsers[normalizedEmail] = user;
    _currentUser = user;
    return AuthResult.ok();
  }

  void loginWithProvider(String providerName) {
    _currentUser = AuthUser(
      fullName: 'Aftab',
      email: 'hub.aftab@gmail.com',
      password: '',
      phone: '+92 300 1234567',
    );
  }

  /// Updates the active user's profile details cleanly.
  AuthResult updateProfile({
    required String fullName,
    required String email,
    required String phone,
  }) {
    final trimmedName = fullName.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final trimmedPhone = phone.trim();

    if (trimmedName.length < 2) {
      return AuthResult.fail('Name must be at least 2 characters.');
    }
    if (!isValidEmail(normalizedEmail)) {
      return AuthResult.fail('Please enter a valid email address.');
    }

    final current = activeUser;
    final updated = current.copyWith(
      fullName: trimmedName,
      email: normalizedEmail,
      phone: trimmedPhone.isEmpty ? current.phone : trimmedPhone,
    );

    if (current.email != normalizedEmail) {
      _registeredUsers.remove(current.email);
    }
    _registeredUsers[normalizedEmail] = updated;
    _currentUser = updated;
    return AuthResult.ok();
  }

  /// Updates the active user's password after checking the current password.
  AuthResult changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    final current = activeUser;
    if (current.password.isNotEmpty &&
        currentPassword.trim() != current.password) {
      return AuthResult.fail('Current password is incorrect.');
    }
    if (newPassword.trim().length < 4) {
      return AuthResult.fail('New password must be at least 4 characters.');
    }
    final updated = current.copyWith(password: newPassword.trim());
    _registeredUsers[updated.email] = updated;
    _currentUser = updated;
    return AuthResult.ok();
  }

  void signOut() {
    _currentUser = null;
  }

  void resetForTesting() {
    _registeredUsers
      ..clear()
      ..addAll({
        'hub.aftab@gmail.com': _defaultSeedUser,
        'dailyflutterui@gmail.com': const AuthUser(
          fullName: 'DailyFlutterUI',
          email: 'dailyflutterui@gmail.com',
          password: 'password123',
          phone: '+92 321 7654321',
        ),
      });
    _currentUser = null;
  }
}
