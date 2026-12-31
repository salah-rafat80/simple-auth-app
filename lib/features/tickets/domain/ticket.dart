import 'package:equatable/equatable.dart';

/// One ticket row as shown on the site's pending list.
class Ticket extends Equatable {
  const Ticket({
    required this.issueNo,
    this.date = '',
    this.empId = '',
    this.empName = '',
    this.email = '',
    this.factory = '',
    this.department = '',
    this.type = '',
    this.detail = '',
    this.status = '',
    this.updateUrl,
  });

  final String issueNo;
  final String date;
  final String empId;
  final String empName;
  final String email;
  final String factory;
  final String department;
  final String type;
  final String detail;
  final String status;
  final Uri? updateUrl;

  @override
  List<Object?> get props => [issueNo, status, detail, date];
}

/// A single field discovered in a site form at runtime. The site's
/// HTML attribute names are not documented, so forms are parsed live
/// and every field is carried through submission unchanged unless the
/// user edits it.
class TicketFormField extends Equatable {
  const TicketFormField({
    required this.name,
    required this.label,
    required this.value,
    this.options = const [],
    this.isSelect = false,
    this.isTextarea = false,
    this.editable = true,
  });

  final String name;
  final String label;
  final String value;
  final List<String> options;
  final bool isSelect;
  final bool isTextarea;
  final bool editable;

  bool get isAction => label.toLowerCase().contains('action');
  bool get isStatus => label.toLowerCase().contains('status');
  bool get isType => label.toLowerCase().contains('type');

  @override
  List<Object?> get props => [name, label, value];
}

/// Full form (update or create) discovered from the site.
class TicketFormData extends Equatable {
  const TicketFormData({
    required this.action,
    required this.method,
    required this.fields,
    this.issueNo = '',
  });

  final Uri action;
  final String method;
  final List<TicketFormField> fields;
  final String issueNo;

  TicketFormField? fieldWhere(bool Function(TicketFormField) test) {
    for (final field in fields) {
      if (test(field)) return field;
    }
    return null;
  }

  @override
  List<Object?> get props => [action, method, fields, issueNo];
}

enum TicketFailureKind { network, credentials, sessionExpired, site, unknown }

class TicketFailure implements Exception {
  const TicketFailure(this.kind, this.message);

  final TicketFailureKind kind;
  final String message;

  @override
  String toString() => message;
}
