import 'ticket.dart';

/// Session against the internal SAWATA IT Ticketing System.
/// The site only exists on the company network; off-network every
/// call fails with [TicketFailureKind.network].
abstract interface class TicketRepository {
  /// Logs in with Emp ID + password. Returns the welcome name if the
  /// site shows one. Persists credentials in secure storage so the
  /// session can be restored silently.
  Future<String?> login({required String empId, required String password});

  /// Tries a silent re-login with stored credentials.
  /// Returns the welcome name, or null when nothing is stored.
  Future<String?> restoreSession();

  Future<List<Ticket>> fetchTickets({String? status, String? factory});

  Future<TicketFormData> fetchUpdateForm(Ticket ticket);

  Future<void> submitUpdate(
    TicketFormData form, {
    required String action,
    required String status,
    String? type,
  });

  Future<TicketFormData> fetchCreateForm();

  Future<void> submitCreate(
    TicketFormData form, {
    required String factory,
    required String type,
    required String detail,
  });

  Future<void> logout();
}
