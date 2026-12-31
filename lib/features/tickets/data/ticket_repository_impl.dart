import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../domain/ticket.dart';
import '../domain/ticket_repository.dart';
import 'ticket_html_parser.dart';
import 'ticket_site_client.dart';

class TicketRepositoryImpl implements TicketRepository {
  TicketRepositoryImpl({
    TicketSiteClient? client,
    FlutterSecureStorage? storage,
  }) : _client = client ?? TicketSiteClient(),
       _storage = storage ?? const FlutterSecureStorage();

  final TicketSiteClient _client;
  final FlutterSecureStorage _storage;

  static const _empIdKey = 'ticket_emp_id';
  static const _passwordKey = 'ticket_password';

  String? _empId;
  String? _password;

  static const _networkMessage =
      'Cannot reach the ticketing system. Connect to the company '
      'network (Wi-Fi) and try again.';

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on TicketFailure {
      rethrow;
    } on SocketException {
      throw const TicketFailure(TicketFailureKind.network, _networkMessage);
    } on TimeoutException {
      throw const TicketFailure(TicketFailureKind.network, _networkMessage);
    } on http.ClientException {
      throw const TicketFailure(TicketFailureKind.network, _networkMessage);
    } catch (_) {
      throw const TicketFailure(
        TicketFailureKind.unknown,
        'Something went wrong. Please try again.',
      );
    }
  }

  Map<String, String> _formFields(
    TicketFormData form, {
    Map<String, String> overrides = const {},
  }) {
    return {
      for (final field in form.fields)
        field.name: overrides[field.name] ?? field.value,
    };
  }

  @override
  Future<String?> login({required String empId, required String password}) {
    return _guard(() async {
      _client.clearSession();
      final loginPage = await _client.get(_client.page('index.php'));
      final doc = TicketHtmlParser.parse(loginPage.body);
      final discovered = TicketHtmlParser.loginForm(doc, loginPage.url);
      if (discovered == null) {
        throw const TicketFailure(
          TicketFailureKind.site,
          'Could not read the login page. The site may have changed.',
        );
      }
      final result = await _client.submit(
        discovered.form.action,
        method: discovered.form.method,
        fields: _formFields(
          discovered.form,
          overrides: {
            discovered.empIdField: empId,
            discovered.passwordField: password,
          },
        ),
      );
      final resultDoc = TicketHtmlParser.parse(result.body);
      if (TicketHtmlParser.isLoginPage(resultDoc)) {
        throw const TicketFailure(
          TicketFailureKind.credentials,
          'Wrong Emp ID or password.',
        );
      }
      _empId = empId;
      _password = password;
      try {
        await _storage.write(key: _empIdKey, value: empId);
        await _storage.write(key: _passwordKey, value: password);
      } catch (_) {
        // Secure storage unavailable (e.g. desktop test): session
        // still works for this run.
      }
      return TicketHtmlParser.welcomeName(resultDoc);
    });
  }

  @override
  Future<String?> restoreSession() async {
    try {
      final empId = await _storage.read(key: _empIdKey);
      final password = await _storage.read(key: _passwordKey);
      if (empId == null || password == null) return null;
      final name = await login(empId: empId, password: password);
      return name ?? '';
    } on TicketFailure {
      rethrow;
    } catch (_) {
      return null;
    }
  }

  /// GET a page; if the session expired, re-login once and retry.
  Future<({Uri url, String body})> _getAuthed(Uri url) async {
    var result = await _client.get(url);
    if (TicketHtmlParser.isLoginPage(TicketHtmlParser.parse(result.body))) {
      final empId = _empId;
      final password = _password;
      if (empId == null || password == null) {
        throw const TicketFailure(
          TicketFailureKind.sessionExpired,
          'Session expired. Please sign in again.',
        );
      }
      await login(empId: empId, password: password);
      result = await _client.get(url);
      if (TicketHtmlParser.isLoginPage(TicketHtmlParser.parse(result.body))) {
        throw const TicketFailure(
          TicketFailureKind.sessionExpired,
          'Session expired. Please sign in again.',
        );
      }
    }
    return result;
  }

  @override
  Future<List<Ticket>> fetchTickets({String? status, String? factory}) {
    return _guard(() async {
      final pendingUrl = _client.page('pendinglist.php');
      final page = await _getAuthed(pendingUrl);
      final doc = TicketHtmlParser.parse(page.body);
      var tickets = TicketHtmlParser.tickets(doc, page.url);

      if (tickets.isEmpty) {
        // Table may load through the filter form or an AJAX endpoint.
        final filter = TicketHtmlParser.filterForm(doc, page.url);
        final overrides = <String, String>{};
        if (filter != null) {
          for (final field in filter.fields) {
            if (!field.isSelect) continue;
            final label = field.label.toLowerCase();
            if (label.contains('status') && status != null) {
              overrides[field.name] = status;
            }
            if (label.contains('factory') && factory != null) {
              overrides[field.name] = factory;
            }
          }
          final submitted = await _client.submit(
            filter.action,
            method: filter.method,
            fields: _formFields(filter, overrides: overrides),
          );
          tickets = TicketHtmlParser.tickets(
            TicketHtmlParser.parse(submitted.body),
            submitted.url,
          );
        }
        if (tickets.isEmpty) {
          for (final endpoint in TicketHtmlParser.scriptEndpoints(
            doc,
            page.url,
          )) {
            if (!endpoint.path.contains('filter') &&
                !endpoint.path.contains('pending') &&
                !endpoint.path.contains('ticket')) {
              continue;
            }
            final fields = filter == null
                ? const <String, String>{}
                : _formFields(filter, overrides: overrides);
            final result = await _client.submit(
              endpoint,
              method: 'post',
              fields: fields,
            );
            tickets = TicketHtmlParser.tickets(
              TicketHtmlParser.parse(result.body),
              result.url,
            );
            if (tickets.isNotEmpty) break;
          }
        }
      }

      return tickets.where((ticket) {
        if (status != null &&
            status.isNotEmpty &&
            ticket.status.toLowerCase() != status.toLowerCase()) {
          return false;
        }
        if (factory != null &&
            factory.isNotEmpty &&
            ticket.factory.toUpperCase() != factory.toUpperCase()) {
          return false;
        }
        return true;
      }).toList();
    });
  }

  @override
  Future<TicketFormData> fetchUpdateForm(Ticket ticket) {
    return _guard(() async {
      final url =
          ticket.updateUrl ??
          _client.page('updateticket.php?Issue_No=${ticket.issueNo}');
      final page = await _getAuthed(url);
      final form = TicketHtmlParser.mainForm(
        TicketHtmlParser.parse(page.body),
        page.url,
      );
      if (form == null) {
        throw const TicketFailure(
          TicketFailureKind.site,
          'Could not read the ticket form. The site may have changed.',
        );
      }
      return TicketFormData(
        action: form.action,
        method: form.method,
        fields: form.fields,
        issueNo: ticket.issueNo,
      );
    });
  }

  @override
  Future<void> submitUpdate(
    TicketFormData form, {
    required String action,
    required String status,
    String? type,
  }) {
    return _guard(() async {
      final overrides = <String, String>{};
      for (final field in form.fields) {
        if (field.isAction) overrides[field.name] = action;
        if (field.isStatus) overrides[field.name] = status;
        if (field.isType && type != null) overrides[field.name] = type;
      }
      final result = await _client.submit(
        form.action,
        method: form.method,
        fields: _formFields(form, overrides: overrides),
      );
      final body = result.body.toLowerCase();
      if (TicketHtmlParser.isLoginPage(TicketHtmlParser.parse(result.body))) {
        throw const TicketFailure(
          TicketFailureKind.sessionExpired,
          'Session expired. Please sign in again.',
        );
      }
      if (!body.contains('successfully updated') &&
          !body.contains('successfully') &&
          !body.contains('pendinglist')) {
        // No success marker: verify by re-reading the list is left to
        // the caller refresh; surface a soft failure only when the
        // site clearly rejected it.
        if (body.contains('error') || body.contains('failed')) {
          throw const TicketFailure(
            TicketFailureKind.site,
            'The site rejected the update. Please try again.',
          );
        }
      }
    });
  }

  @override
  Future<TicketFormData> fetchCreateForm() {
    return _guard(() async {
      final page = await _getAuthed(_client.page('newticket.php'));
      final form = TicketHtmlParser.mainForm(
        TicketHtmlParser.parse(page.body),
        page.url,
      );
      if (form == null) {
        throw const TicketFailure(
          TicketFailureKind.site,
          'Could not read the new ticket form. The site may have changed.',
        );
      }
      return form;
    });
  }

  @override
  Future<void> submitCreate(
    TicketFormData form, {
    required String factory,
    required String type,
    required String detail,
  }) {
    return _guard(() async {
      final overrides = <String, String>{};
      for (final field in form.fields) {
        final label = field.label.toLowerCase();
        if (label.contains('factory')) overrides[field.name] = factory;
        if (field.isType) overrides[field.name] = type;
        if (label.contains('detail')) overrides[field.name] = detail;
      }
      final result = await _client.submit(
        form.action,
        method: form.method,
        fields: _formFields(form, overrides: overrides),
      );
      if (TicketHtmlParser.isLoginPage(TicketHtmlParser.parse(result.body))) {
        throw const TicketFailure(
          TicketFailureKind.sessionExpired,
          'Session expired. Please sign in again.',
        );
      }
      final body = result.body.toLowerCase();
      if (body.contains('error') || body.contains('failed')) {
        throw const TicketFailure(
          TicketFailureKind.site,
          'The site rejected the ticket. Please try again.',
        );
      }
    });
  }

  @override
  Future<void> logout() async {
    try {
      await _client.get(_client.page('logout.php'));
    } catch (_) {
      // Best effort; local session is cleared regardless.
    }
    _client.clearSession();
    _empId = null;
    _password = null;
    try {
      await _storage.delete(key: _empIdKey);
      await _storage.delete(key: _passwordKey);
    } catch (_) {}
  }
}
