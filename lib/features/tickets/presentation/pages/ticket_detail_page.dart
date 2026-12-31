import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/widgets/gradient_auth_button.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../../domain/ticket.dart';
import '../../domain/ticket_repository.dart';

/// Ticket detail + update. Fields come from the site's own update
/// form (discovered at runtime); Action and Status are editable,
/// Type too when the site enables it. Submitting posts back to the
/// site, so the change is visible there immediately.
class TicketDetailPage extends StatefulWidget {
  const TicketDetailPage({super.key, required this.ticket});

  final Ticket ticket;

  @override
  State<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketDetailPage> {
  final _actionController = TextEditingController();
  TicketFormData? _form;
  String? _status;
  String? _type;
  String? _error;
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _actionController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final form = await context.read<TicketRepository>().fetchUpdateForm(
        widget.ticket,
      );
      if (!mounted) return;
      final statusField = form.fieldWhere((f) => f.isStatus);
      final typeField = form.fieldWhere((f) => f.isType);
      setState(() {
        _form = form;
        _status = statusField?.value.isNotEmpty == true
            ? statusField!.value
            : widget.ticket.status;
        _type = typeField?.value;
        _loading = false;
      });
    } on TicketFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _error = failure.message;
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    final form = _form;
    if (form == null) return;
    if (_actionController.text.trim().isEmpty) {
      _show('Please write the action taken.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<TicketRepository>().submitUpdate(
        form,
        action: _actionController.text.trim(),
        status: _status ?? widget.ticket.status,
        type: _type,
      );
      if (!mounted) return;
      _show('Ticket updated on the site.');
      Navigator.of(context).pop(true);
    } on TicketFailure catch (failure) {
      if (!mounted) return;
      setState(() => _submitting = false);
      _show(failure.message);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: AppColors.muted),
    filled: true,
    fillColor: AppColors.field,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.accent),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: AppColors.muted.withValues(alpha: 0.4)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;
    final form = _form;
    final statusOptions =
        form?.fieldWhere((f) => f.isStatus)?.options ?? const <String>[];
    final typeField = form?.fieldWhere((f) => f.isType);
    final readOnlyFields = (form?.fields ?? const <TicketFormField>[])
        .where(
          (f) =>
              !f.isAction &&
              !f.isStatus &&
              !f.isType &&
              f.label != '__submit__' &&
              f.value.isNotEmpty,
        )
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text('Ticket #${ticket.issueNo}')),
      body: NeoTokyoBackground(
        child: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.accent),
                )
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_error != null) ...[
                      Text(
                        _error!,
                        style: const TextStyle(color: Colors.amber),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Try again'),
                        onPressed: () {
                          setState(() {
                            _loading = true;
                            _error = null;
                          });
                          _load();
                        },
                      ),
                      const SizedBox(height: 16),
                    ],
                    Card(
                      color: AppColors.card,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: AppColors.muted.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              ticket.type,
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              ticket.detail,
                              style: const TextStyle(color: AppColors.text),
                            ),
                            const SizedBox(height: 12),
                            for (final entry in <String, String>{
                              'Status': ticket.status,
                              'Department': ticket.department,
                              'Factory': ticket.factory,
                              'Requested by': ticket.empName,
                              'Emp ID': ticket.empId,
                              'Email': ticket.email,
                              'Date': ticket.date,
                            }.entries)
                              if (entry.value.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Text(
                                    '${entry.key}: ${entry.value}',
                                    style: const TextStyle(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                            for (final field in readOnlyFields)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: Text(
                                  '${field.label}: ${field.value}',
                                  style: const TextStyle(
                                    color: AppColors.muted,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (typeField != null && typeField.editable) ...[
                      DropdownButtonFormField<String>(
                        initialValue: typeField.options.contains(_type)
                            ? _type
                            : null,
                        decoration: _decoration('Type of Issue'),
                        dropdownColor: AppColors.card,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontFamily: 'Roboto',
                        ),
                        iconEnabledColor: AppColors.accent,
                        items: [
                          for (final option in typeField.options)
                            DropdownMenuItem(
                              value: option,
                              child: Text(option),
                            ),
                        ],
                        onChanged: (value) => setState(() => _type = value),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _actionController,
                      maxLines: 4,
                      style: const TextStyle(color: AppColors.text),
                      decoration: _decoration('Action taken *').copyWith(
                        hintText: 'What did you do to solve it?',
                        hintStyle: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: statusOptions.contains(_status)
                          ? _status
                          : null,
                      decoration: _decoration('Status'),
                      dropdownColor: AppColors.card,
                      style: const TextStyle(
                        color: AppColors.text,
                        fontFamily: 'Roboto',
                      ),
                      iconEnabledColor: AppColors.accent,
                      items: [
                        for (final option in statusOptions)
                          DropdownMenuItem(value: option, child: Text(option)),
                      ],
                      onChanged: (value) => setState(() => _status = value),
                    ),
                    const SizedBox(height: 24),
                    GradientAuthButton(
                      label: 'Update Ticket',
                      isLoading: _submitting,
                      onPressed: form == null ? null : _submit,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
