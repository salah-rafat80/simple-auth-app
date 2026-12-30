import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth/domain/entities/app_user.dart';
import '../../domain/admin_repository.dart';

enum AdminStatus { initial, loading, loaded, failure }

class AdminState extends Equatable {
  const AdminState({
    this.status = AdminStatus.initial,
    this.users = const [],
    this.message,
  });

  final AdminStatus status;
  final List<AppUser> users;
  final String? message;

  bool get isLoading => status == AdminStatus.loading;

  @override
  List<Object?> get props => [status, users, message];
}

/// Drives the admin panel: list everyone, change roles, activate or
/// deactivate accounts. No code knowledge needed to use the panel;
/// Supabase RLS is what actually enforces who may do this.
class AdminCubit extends Cubit<AdminState> {
  AdminCubit(this._repository) : super(const AdminState());

  final AdminRepository _repository;

  Future<void> loadUsers() async {
    emit(const AdminState(status: AdminStatus.loading));
    try {
      final users = await _repository.listUsers();
      emit(AdminState(status: AdminStatus.loaded, users: users));
    } catch (_) {
      emit(
        const AdminState(
          status: AdminStatus.failure,
          message: 'Could not load users. Check your connection and retry.',
        ),
      );
    }
  }

  Future<void> setRole(AppUser user, UserRole role) async {
    await _update(
      () => _repository.setRole(user.id, role),
      user.copyWith(role: role),
    );
  }

  Future<void> setActive(AppUser user, bool isActive) async {
    await _update(
      () => _repository.setActive(user.id, isActive),
      user.copyWith(isActive: isActive),
    );
  }

  Future<void> _update(Future<void> Function() action, AppUser updated) async {
    try {
      await action();
      final users = state.users
          .map((user) => user.id == updated.id ? updated : user)
          .toList();
      emit(AdminState(status: AdminStatus.loaded, users: users));
    } catch (_) {
      emit(
        AdminState(
          status: AdminStatus.failure,
          users: state.users,
          message: 'Update failed. Only admins can change permissions.',
        ),
      );
    }
  }
}
