import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/ticket.dart';
import '../../domain/ticket_repository.dart';

enum TicketsStatus { initial, loading, ready, failure }

class TicketsState extends Equatable {
  const TicketsState({
    this.status = TicketsStatus.initial,
    this.tickets = const [],
    this.welcomeName,
    this.empId,
    this.message,
    this.sessionExpired = false,
    this.refreshing = false,
    this.lastUpdated,
  });

  final TicketsStatus status;
  final List<Ticket> tickets;
  final String? welcomeName;
  final String? empId;
  final String? message;
  final bool sessionExpired;
  final bool refreshing;
  final DateTime? lastUpdated;

  bool get isLoading => status == TicketsStatus.loading;

  TicketsState copyWith({
    TicketsStatus? status,
    List<Ticket>? tickets,
    String? welcomeName,
    String? empId,
    String? message,
    bool? sessionExpired,
    bool? refreshing,
    DateTime? lastUpdated,
    bool clearMessage = false,
  }) {
    return TicketsState(
      status: status ?? this.status,
      tickets: tickets ?? this.tickets,
      welcomeName: welcomeName ?? this.welcomeName,
      empId: empId ?? this.empId,
      message: clearMessage ? null : (message ?? this.message),
      sessionExpired: sessionExpired ?? this.sessionExpired,
      refreshing: refreshing ?? this.refreshing,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  @override
  List<Object?> get props => [
    status,
    tickets,
    welcomeName,
    empId,
    message,
    sessionExpired,
    refreshing,
    lastUpdated,
  ];
}

class TicketsCubit extends Cubit<TicketsState> {
  TicketsCubit(this._repository) : super(const TicketsState());

  final TicketRepository _repository;

  Future<void> login({required String empId, required String password}) async {
    emit(
      state.copyWith(
        status: TicketsStatus.loading,
        clearMessage: true,
        sessionExpired: false,
      ),
    );
    try {
      final name = await _repository.login(empId: empId, password: password);
      emit(
        state.copyWith(
          status: TicketsStatus.ready,
          welcomeName: name,
          empId: empId,
        ),
      );
      await refresh();
    } on TicketFailure catch (failure) {
      emit(
        state.copyWith(status: TicketsStatus.failure, message: failure.message),
      );
    }
  }

  /// Silent restore on app start; returns true when signed in.
  Future<bool> restore() async {
    try {
      final name = await _repository.restoreSession();
      if (name == null) return false; // nothing stored
      emit(
        state.copyWith(
          status: TicketsStatus.ready,
          welcomeName: name.isEmpty ? null : name,
        ),
      );
      await refresh();
      return state.status == TicketsStatus.ready;
    } on TicketFailure catch (failure) {
      emit(
        state.copyWith(status: TicketsStatus.failure, message: failure.message),
      );
      return false;
    }
  }

  Future<void> refresh({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(refreshing: true, clearMessage: true));
    }
    try {
      final tickets = await _repository.fetchTickets();
      emit(
        state.copyWith(
          status: TicketsStatus.ready,
          tickets: tickets,
          refreshing: false,
          lastUpdated: DateTime.now(),
          sessionExpired: false,
        ),
      );
    } on TicketFailure catch (failure) {
      emit(
        state.copyWith(
          status: state.tickets.isEmpty
              ? TicketsStatus.failure
              : TicketsStatus.ready,
          refreshing: false,
          message: failure.message,
          sessionExpired: failure.kind == TicketFailureKind.sessionExpired,
        ),
      );
    }
  }

  Future<void> logout() async {
    await _repository.logout();
    emit(const TicketsState());
  }
}
