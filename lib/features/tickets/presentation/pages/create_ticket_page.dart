import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/widgets/gradient_auth_button.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../../domain/ticket.dart';
import '../../domain/ticket_repository.dart';

/// Create a ticket through the site's newticket.php form
/// (discovered at runtime, submitted back to the site).
class CreateTicketPage extends StatefulWidget {
  const CreateTicketPage({super.key});

  @override
  State<CreateTicketPage> createState() => _CreateTicketPageState();
}

class _CreateTicketPageState extends State<CreateTicketPage> {
  final _detailController = TextEditingController();
  TicketFormData? _form;
  String? _factory;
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
    _detailController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final form = await context.read<TicketRepository>().fetchCreateForm();
      if (!mounted) return;
      setState(() {
        _form = form;
        _factory = form
            .fieldWhere((f) => f.label.toLowerCase().contains('factory'))
            ?.value;
        _type = form.fieldWhere((f) => f.isType)?.value;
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
    if (_detailController.text.trim().isEmpty) {
      _show('Please describe the issue.');
      return;
    }
    setState(() => _submitting = true);
    try {
      await context.read<TicketRepository>().submitCreate(
        form,
        factory: _factory ?? '',
        type: _type ?? '',
        detail: _detailController.text.trim(),
      );
      if (!mounted) return;
      _show('Ticket created on the site.');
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

  Widget _dropdown({
    required String label,
    required List<String> options,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: options.contains(value) ? value : null,
      decoration: _decoration(label),
      dropdownColor: AppColors.card,
      style: const TextStyle(color: AppColors.text, fontFamily: 'Roboto'),
      iconEnabledColor: AppColors.accent,
      items: [
        for (final option in options)
          DropdownMenuItem(value: option, child: Text(option)),
      ],
      onChanged: onChanged,
    );
  }

  @override
  Widget build(BuildContext context) {
    final form = _form;
    final factoryField = form?.fieldWhere(
      (f) => f.label.toLowerCase().contains('factory'),
    );
    final typeField = form?.fieldWhere((f) => f.isType);

    return Scaffold(
      appBar: AppBar(title: const Text('New Ticket')),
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
                      const SizedBox(height: 16),
                    ],
                    if (factoryField != null) ...[
                      _dropdown(
                        label: 'Factory',
                        options: factoryField.options,
                        value: _factory,
                        onChanged: (value) => setState(() => _factory = value),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (typeField != null) ...[
                      _dropdown(
                        label: 'Type of Issue',
                        options: typeField.options,
                        value: _type,
                        onChanged: (value) => setState(() => _type = value),
                      ),
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _detailController,
                      maxLines: 5,
                      style: const TextStyle(color: AppColors.text),
                      decoration: _decoration('Detail of Issue *').copyWith(
                        hintText: 'Describe the issue…',
                        hintStyle: const TextStyle(color: AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 24),
                    GradientAuthButton(
                      label: 'Create Ticket',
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
