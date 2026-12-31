import 'package:flutter_test/flutter_test.dart';
import 'package:simple_auth_app/features/tickets/data/ticket_html_parser.dart';

/// Fixtures are invented-but-realistic copies of the site's pages.
/// No real credentials, no network.
void main() {
  final base = Uri.parse('http://192.168.21.231/ticketing/index.php');

  group('login form discovery', () {
    const html = '''
      <html><body>
      <h1>SAWATA IT Ticketing System</h1>
      <form action="login_check.php" method="post">
        <input type="hidden" name="token" value="abc123">
        <label>Emp ID</label>
        <input type="text" name="emp_code">
        <label>Password</label>
        <input type="password" name="pass_word">
        <input type="submit" name="login_btn" value="Login">
      </form>
      </body></html>''';

    test('finds action, method and field names', () {
      final doc = TicketHtmlParser.parse(html);
      expect(TicketHtmlParser.isLoginPage(doc), isTrue);
      final discovered = TicketHtmlParser.loginForm(doc, base)!;
      expect(discovered.form.action.path, '/ticketing/login_check.php');
      expect(discovered.form.method, 'post');
      expect(discovered.empIdField, 'emp_code');
      expect(discovered.passwordField, 'pass_word');
      // Hidden + named submit fields are carried through.
      final names = discovered.form.fields.map((f) => f.name);
      expect(
        names,
        containsAll(['token', 'emp_code', 'pass_word', 'login_btn']),
      );
    });

    test('welcome name is read from the home page', () {
      final doc = TicketHtmlParser.parse(
        '<html><body>Welcome, Waleed - IT</body></html>',
      );
      expect(TicketHtmlParser.welcomeName(doc), 'Waleed - IT');
      expect(TicketHtmlParser.isLoginPage(doc), isFalse);
    });
  });

  group('pending list parsing', () {
    const html = '''
      <html><body>
      <form action="pendinglist.php" method="post">
        <label>Status</label>
        <select name="status_filter">
          <option value="">Select here</option>
          <option value="Waiting List">Waiting List</option>
          <option value="On Progress">On Progress</option>
        </select>
        <label>Factory</label>
        <select name="factory_filter">
          <option value="">Select here</option>
          <option>RNF</option><option>BNF</option>
        </select>
        <a href="#"><button type="button">Load Data</button></a>
      </form>
      <script>fetch("filterticket.php", {method: "POST"});</script>
      <table>
        <tr><th>Issue No</th><th>Date</th><th>Emp Name</th><th>Email</th>
            <th>Factory</th><th>Department</th><th>Type of Issue</th>
            <th>Detail of Issue</th><th>Status</th><th>Update</th></tr>
        <tr><td>1213</td><td>09/12/2025</td><td>Ahmed</td>
            <td>dummy@mail.com</td><td>RNF</td><td>RNF - Production</td>
            <td>Navision Issue - Error</td><td>PO number problem</td>
            <td>Waiting List</td>
            <td><a href="updateticket.php?Issue_No=1213">Update</a></td></tr>
        <tr><td>1955</td><td>21/01/2026</td><td>Mona</td>
            <td>mona@sawata.com.eg</td><td>BNF</td><td>BNF - PPIC</td>
            <td>General Support - Printer</td><td>Change ribbon</td>
            <td>On Progress</td>
            <td><a href="updateticket.php?Issue_No=1955">Update</a></td></tr>
      </table>
      </body></html>''';

    test('parses rows by header names', () {
      final doc = TicketHtmlParser.parse(html);
      final tickets = TicketHtmlParser.tickets(
        doc,
        Uri.parse('http://192.168.21.231/ticketing/pendinglist.php'),
      );
      expect(tickets, hasLength(2));
      expect(tickets.first.issueNo, '1213');
      expect(tickets.first.department, 'RNF - Production');
      expect(tickets.first.status, 'Waiting List');
      expect(tickets.first.updateUrl!.queryParameters['Issue_No'], '1213');
      expect(tickets.last.factory, 'BNF');
    });

    test('discovers filter form and script endpoint', () {
      final doc = TicketHtmlParser.parse(html);
      final url = Uri.parse('http://192.168.21.231/ticketing/pendinglist.php');
      final filter = TicketHtmlParser.filterForm(doc, url)!;
      final selects = filter.fields.where((f) => f.isSelect).toList();
      expect(
        selects.map((f) => f.name),
        containsAll(['status_filter', 'factory_filter']),
      );
      expect(selects.first.options, contains('Waiting List'));
      final endpoints = TicketHtmlParser.scriptEndpoints(doc, url);
      expect(
        endpoints.map((e) => e.path),
        contains('/ticketing/filterticket.php'),
      );
    });
  });

  group('update form parsing', () {
    const html = '''
      <html><body>
      <form action="updateticket.php?Issue_No=1955" method="post">
        <table>
        <tr><td>Emp ID</td><td><input name="emp_id" value="683" readonly></td></tr>
        <tr><td>Department</td><td><input name="dept" value="RNF - PPIC" readonly></td></tr>
        <tr><td>Type of Issue</td><td>
          <select name="issue_type">
            <optgroup label="Navision Issue">
              <option>Open Period</option><option>Access</option>
            </optgroup>
            <optgroup label="General Support">
              <option selected>Printer</option><option>Network</option>
            </optgroup>
          </select></td></tr>
        <tr><td>Detail of Issue</td><td>
          <textarea name="detail" readonly>Change Epson ribbon</textarea></td></tr>
        <tr><td>Action</td><td><textarea name="action_taken" required></textarea></td></tr>
        <tr><td>Status</td><td>
          <select name="status">
            <option selected>Waiting List</option>
            <option>On Progress</option><option>Solved</option>
          </select></td></tr>
        </table>
        <input type="submit" name="update_btn" value="Update Ticket">
      </form>
      </body></html>''';

    test('discovers fields, labels, options and editability', () {
      final doc = TicketHtmlParser.parse(html);
      final form = TicketHtmlParser.mainForm(
        doc,
        Uri.parse(
          'http://192.168.21.231/ticketing/updateticket.php?Issue_No=1955',
        ),
      )!;
      expect(form.method, 'post');
      final action = form.fieldWhere((f) => f.isAction)!;
      expect(action.name, 'action_taken');
      expect(action.editable, isTrue);
      final status = form.fieldWhere((f) => f.isStatus)!;
      expect(status.options, ['Waiting List', 'On Progress', 'Solved']);
      expect(status.value, 'Waiting List');
      final type = form.fieldWhere((f) => f.isType)!;
      expect(type.value, 'Printer');
      expect(type.options, containsAll(['Open Period', 'Network']));
      final detail = form.fields.firstWhere((f) => f.label.contains('Detail'));
      expect(detail.editable, isFalse);
      expect(detail.value, 'Change Epson ribbon');
    });
  });
}
