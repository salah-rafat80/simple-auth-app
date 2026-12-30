import 'package:equatable/equatable.dart';

enum UserRole { admin, user }

/// The signed-in user as the app needs to know them. [role] and
/// [isActive] are controlled from the admin panel / Supabase dashboard,
/// never by the user themselves.
class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.email,
    this.fullName,
    this.role = UserRole.user,
    this.isActive = true,
  });

  final String id;
  final String email;
  final String? fullName;
  final UserRole role;
  final bool isActive;

  bool get isAdmin => role == UserRole.admin;

  AppUser copyWith({UserRole? role, bool? isActive, String? fullName}) {
    return AppUser(
      id: id,
      email: email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [id, email, fullName, role, isActive];
}
