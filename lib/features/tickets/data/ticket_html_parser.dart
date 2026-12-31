import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;

import '../domain/ticket.dart';

/// Runtime discovery of the ticketing site's forms and tables.
///
/// The site's form actions and input names could not be verified from
/// outside, so nothing here hard-codes them: forms, fields, labels,
/// select options and table columns are read from the live HTML and
/// submitted back exactly as discovered.
abstract final class TicketHtmlParser {
  static Document parse(String body) => html_parser.parse(body);

  static String _clean(String? text) =>
      (text ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

  /// True when the page is (or contains) the login form.
  static bool isLoginPage(Document doc) =>
      doc.querySelector('input[type="password"]') != null;

  /// "Welcome, Waleed - IT" style greeting, if present.
  static String? welcomeName(Document doc) {
    final match = RegExp(r'Welcome,?\s*([A-Za-z][^<\n]{0,60})')
        .firstMatch(doc.body?.text ?? '');
    final name = _clean(match?.group(1));
    return name.isEmpty ? null : name;
  }

  static String _labelFor(Document doc, Element element) {
    final id = element.attributes['id'];
    if (id != null && id.isNotEmpty) {
      final label = doc.querySelector('label[for="$id"]');
      if (label != null && _clean(label.text).isNotEmpty) {
        return _clean(label.text);
      }
    }
    final placeholder = _clean(element.attributes['placeholder']);
    if (placeholder.isNotEmpty) return placeholder;
    // Nearest preceding text inside the same container (table cell,
    // div, fieldset row...), which is how this site lays out forms.
    Element? node = element;
    for (var depth = 0; depth < 4 && node != null; depth++) {
      var sibling = node.previousElementSibling;
      while (sibling != null) {
        final text = _clean(sibling.text);
        if (text.isNotEmpty && text.length <= 60) return text;
        sibling = sibling.previousElementSibling;
      }
      node = node.parent;
    }
    return _clean(element.attributes['name']);
  }

  static List<TicketFormField> _fieldsOf(Document doc, Element form) {
    final fields = <TicketFormField>[];
    for (final element in form.querySelectorAll('input, select, textarea')) {
      final name = element.attributes['name'];
      if (name == null || name.isEmpty) continue;
      final type = (element.attributes['type'] ?? '').toLowerCase();
      if (type == 'submit' || type == 'button' || type == 'image') {
        // Keep named submit buttons: some PHP forms branch on them.
        fields.add(
          TicketFormField(
            name: name,
            label: '__submit__',
            value: element.attributes['value'] ?? '',
            editable: false,
          ),
        );
        continue;
      }
      if ((type == 'checkbox' || type == 'radio') &&
          !element.attributes.containsKey('checked')) {
        continue;
      }
      final disabled = element.attributes.containsKey('disabled');
      final readonly = element.attributes.containsKey('readonly');
      if (element.localName == 'select') {
        final options = <String>[];
        var selected = '';
        for (final option in element.querySelectorAll('option')) {
          final value = option.attributes['value'] ?? _clean(option.text);
          final text = _clean(option.text);
          if (text.isEmpty) continue;
          options.add(value.isEmpty ? text : value);
          if (option.attributes.containsKey('selected')) {
            selected = value.isEmpty ? text : value;
          }
        }
        fields.add(
          TicketFormField(
            name: name,
            label: _labelFor(doc, element),
            value: selected.isNotEmpty
                ? selected
                : (options.isEmpty ? '' : options.first),
            options: options,
            isSelect: true,
            editable: !disabled,
          ),
        );
      } else {
        fields.add(
          TicketFormField(
            name: name,
            label: _labelFor(doc, element),
            value: element.localName == 'textarea'
                ? element.text.trim()
                : (element.attributes['value'] ?? ''),
            isTextarea: element.localName == 'textarea',
            editable: !disabled && !readonly && type != 'hidden',
          ),
        );
      }
    }
    return fields;
  }

  static TicketFormData _formData(Document doc, Element form, Uri base) {
    final action = form.attributes['action'];
    return TicketFormData(
      action: (action == null || action.isEmpty) ? base : base.resolve(action),
      method: (form.attributes['method'] ?? 'get').toLowerCase(),
      fields: _fieldsOf(doc, form),
    );
  }

  static List<TicketFormData> forms(Document doc, Uri base) => [
    for (final form in doc.querySelectorAll('form')) _formData(doc, form, base),
  ];

  /// The form containing a password input, with the Emp ID field
  /// identified as the text-like input before it.
  static ({TicketFormData form, String empIdField, String passwordField})?
  loginForm(Document doc, Uri base) {
    for (final form in doc.querySelectorAll('form')) {
      final password = form.querySelector('input[type="password"]');
      final passwordName = password?.attributes['name'];
      if (password == null || passwordName == null) continue;
      String? empIdName;
      for (final input in form.querySelectorAll('input')) {
        if (identical(input, password)) break;
        final type = (input.attributes['type'] ?? 'text').toLowerCase();
        final name = input.attributes['name'];
        if (name != null &&
            name.isNotEmpty &&
            (type == 'text' || type == 'number' || type == 'tel')) {
          empIdName = name;
        }
      }
      if (empIdName == null) continue;
      return (
        form: _formData(doc, form, base),
        empIdField: empIdName,
        passwordField: passwordName,
      );
    }
    return null;
  }

  /// The main data-entry form on update/create pages: the form with
  /// the most fields, preferring one that has a textarea or select.
  static TicketFormData? mainForm(Document doc, Uri base) {
    final all = forms(doc, base);
    if (all.isEmpty) return null;
    all.sort((a, b) {
      int score(TicketFormData f) =>
          f.fields.length +
          (f.fields.any((x) => x.isTextarea) ? 5 : 0) +
          (f.fields.any((x) => x.isSelect) ? 5 : 0);
      return score(b).compareTo(score(a));
    });
    return all.first;
  }

  /// Filter form on the pending list (Status / Factory selects).
  static TicketFormData? filterForm(Document doc, Uri base) {
    for (final form in forms(doc, base)) {
      final labels = form.fields.map((f) => f.label.toLowerCase()).join(' ');
      if (form.fields.any((f) => f.isSelect) &&
          (labels.contains('status') || labels.contains('factory'))) {
        return form;
      }
    }
    return null;
  }

  /// .php endpoints mentioned in inline scripts (AJAX loaders).
  static List<Uri> scriptEndpoints(Document doc, Uri base) {
    final found = <Uri>{};
    final pattern = RegExp(r'''["']([^"']+\.php(?:\?[^"']*)?)["']''');
    for (final script in doc.querySelectorAll('script')) {
      for (final match in pattern.allMatches(script.text)) {
        found.add(base.resolve(match.group(1)!));
      }
    }
    return found.toList();
  }

  /// Parse the tickets table generically by its header row.
  static List<Ticket> tickets(Document doc, Uri base) {
    for (final table in doc.querySelectorAll('table')) {
      final rows = table.querySelectorAll('tr');
      if (rows.isEmpty) continue;
      var headerIndex = -1;
      var headers = <String>[];
      for (var i = 0; i < rows.length; i++) {
        final cells = rows[i].querySelectorAll('th, td');
        final texts = cells.map((c) => _clean(c.text).toLowerCase()).toList();
        if (texts.any((t) => t.contains('issue')) &&
            texts.any((t) => t.contains('status') || t.contains('detail'))) {
          headerIndex = i;
          headers = texts;
          break;
        }
      }
      if (headerIndex < 0) continue;

      String cell(List<Element> cells, String key) {
        final index = headers.indexWhere((h) => h.contains(key));
        if (index < 0 || index >= cells.length) return '';
        return _clean(cells[index].text);
      }

      final tickets = <Ticket>[];
      for (var i = headerIndex + 1; i < rows.length; i++) {
        final cells = rows[i].querySelectorAll('td');
        if (cells.length < 3) continue;
        final issueNo = cell(cells, 'issue no').isNotEmpty
            ? cell(cells, 'issue no')
            : _clean(cells.first.text);
        if (!RegExp(r'^\d+$').hasMatch(issueNo)) continue;
        Uri? updateUrl;
        for (final link in rows[i].querySelectorAll('a[href]')) {
          final href = link.attributes['href']!;
          if (href.contains('updateticket')) {
            updateUrl = base.resolve(href);
            break;
          }
        }
        tickets.add(
          Ticket(
            issueNo: issueNo,
            date: cell(cells, 'date'),
            empId: cell(cells, 'emp id'),
            empName: cell(cells, 'emp name'),
            email: cell(cells, 'email'),
            factory: cell(cells, 'factory'),
            department: cell(cells, 'department'),
            type: cell(cells, 'type'),
            detail: cell(cells, 'detail'),
            status: cell(cells, 'status'),
            updateUrl: updateUrl,
          ),
        );
      }
      if (tickets.isNotEmpty) return tickets;
    }
    return const [];
  }
}
