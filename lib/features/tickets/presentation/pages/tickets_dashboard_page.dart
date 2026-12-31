import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/widgets/neo_tokyo_background.dart';
import '../../../updates/presentation/update_banner.dart';
import '../../domain/ticket.dart';
import '../cubit/tickets_cubit.dart';
import 'create_ticket_page.dart';
import 'ticket_detail_page.dart';
import 'ticket_login_page.dart';

class TicketsDashboardPage extends StatefulWidget {
  const TicketsDashboardPage({super.key});

  @override
  State<TicketsDashboardPage> createState() => _TicketsDashboardPageState();
}

class _TicketsDashboardPageState extends State<TicketsDashboardPage> {
  Timer? _timer;
  String _statusFilter = 'All';
  String _factoryFilter = 'All';
  String _search = '';

  static const _statuses = ['All', 'Waiting List', 'On Progress'];
  static const _factories = ['All', 'RNF', 'BNF'];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (mounted) context.read<TicketsCubit>().refresh(silent: true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<Ticket> _visible(List<Ticket> tickets) {
    return tickets.where((ticket) {
      if (_statusFilter != 'All' &&
          ticket.status.toLowerCase() != _statusFilter.toLowerCase()) {
        return false;
      }
      if (_factoryFilter != 'All' &&
          ticket.factory.toUpperCase() != _factoryFilter) {
        return false;
      }
      if (_search.isNotEmpty) {
        final haystack =
            '${ticket.issueNo} ${ticket.empName} ${ticket.department} '
                    '${ticket.type} ${ticket.detail} ${ticket.email}'
                .toLowerCase();
        if (!haystack.contains(_search.toLowerCase())) return false;
      }
      return true;
    }).toList();
  }

  Color _statusColor(String status) {
    return switch (status.toLowerCase()) {
      'solved' => AppColors.accent,
      'on progress' => AppColors.accent2,
      _ => Colors.amber,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('New ticket'),
        onPressed: () async {
          final created = await Navigator.of(context).push<bool>(
            MaterialPageRoute(builder: (_) => const CreateTicketPage()),
          );
          if (created == true && context.mounted) {
            context.read<TicketsCubit>().refresh();
          }
        },
      ),
      body: NeoTokyoBackground(
        child: SafeArea(
          child: BlocConsumer<TicketsCubit, TicketsState>(
            listenWhen: (a, b) =>
                a.message != b.message || a.sessionExpired != b.sessionExpired,
            listener: (context, state) {
              if (state.sessionExpired) {
                Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const TicketLoginPage(),
                  ),
                );
              } else if (state.message != null) {
                ScaffoldMessenger.of(context)
                  ..hideCurrentSnackBar()
                  ..showSnackBar(SnackBar(content: Text(state.message!)));
              }
            },
            builder: (context, state) {
              final tickets = _visible(state.tickets);
              return RefreshIndicator(
                color: AppColors.accent,
                onRefresh: () => context.read<TicketsCubit>().refresh(),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                  children: [
                    const UpdateBanner(),
                    Row(
                      children: [
                        const Icon(
                          Icons.confirmation_number_outlined,
                          color: AppColors.accent,
                          size: 30,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'IT Tickets',
                                style: TextStyle(
                                  color: AppColors.text,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                state.welcomeName == null
                                    ? 'Pending tickets'
                                    : 'Welcome, ${state.welcomeName}',
                                style: const TextStyle(color: AppColors.muted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.refresh,
                            color: AppColors.accent2,
                          ),
                          tooltip: 'Refresh',
                          onPressed: state.refreshing
                              ? null
                              : () => context.read<TicketsCubit>().refresh(),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.logout,
                            color: AppColors.muted,
                          ),
                          tooltip: 'Sign out',
                          onPressed: () async {
                            await context.read<TicketsCubit>().logout();
                            if (context.mounted) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute<void>(
                                  builder: (_) => const TicketLoginPage(),
                                ),
                              );
                            }
                          },
                        ),
                      ],
                    ),
                    if (state.refreshing)
                      const Padding(
                        padding: EdgeInsets.only(top: 10),
                        child: LinearProgressIndicator(
                          color: AppColors.accent,
                          backgroundColor: AppColors.field,
                        ),
                      ),
                    const SizedBox(height: 14),
                    TextField(
                      style: const TextStyle(color: AppColors.text),
                      decoration: InputDecoration(
                        hintText: 'Search tickets…',
                        hintStyle: const TextStyle(color: AppColors.muted),
                        prefixIcon: const Icon(
                          Icons.search,
                          color: AppColors.muted,
                        ),
                        filled: true,
                        fillColor: AppColors.field,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.accent),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: AppColors.muted.withValues(alpha: 0.4),
                          ),
                        ),
                      ),
                      onChanged: (value) =>
                          setState(() => _search = value.trim()),
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final status in _statuses)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(status),
                                selected: _statusFilter == status,
                                selectedColor: AppColors.accent,
                                backgroundColor: AppColors.field,
                                labelStyle: TextStyle(
                                  color: _statusFilter == status
                                      ? Colors.white
                                      : AppColors.text,
                                ),
                                onSelected: (_) =>
                                    setState(() => _statusFilter = status),
                              ),
                            ),
                          const SizedBox(width: 8),
                          for (final factory in _factories)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(factory),
                                selected: _factoryFilter == factory,
                                selectedColor: AppColors.accent2,
                                backgroundColor: AppColors.field,
                                labelStyle: TextStyle(
                                  color: _factoryFilter == factory
                                      ? Colors.black
                                      : AppColors.text,
                                ),
                                onSelected: (_) =>
                                    setState(() => _factoryFilter = factory),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${tickets.length} ticket(s)'
                      '${state.lastUpdated == null ? '' : ' • updated ${TimeOfDay.fromDateTime(state.lastUpdated!).format(context)}'}',
                      style: const TextStyle(
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (state.isLoading && state.tickets.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 60),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: AppColors.accent,
                          ),
                        ),
                      )
                    else if (tickets.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 60),
                        child: Column(
                          children: [
                            const Icon(
                              Icons.inbox_outlined,
                              color: AppColors.muted,
                              size: 48,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              state.status == TicketsStatus.failure
                                  ? (state.message ?? 'Could not load tickets.')
                                  : 'No tickets match.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              icon: const Icon(Icons.refresh),
                              label: const Text('Try again'),
                              onPressed: () =>
                                  context.read<TicketsCubit>().refresh(),
                            ),
                          ],
                        ),
                      )
                    else
                      for (final ticket in tickets)
                        Card(
                          color: AppColors.card,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: AppColors.muted.withValues(alpha: 0.35),
                            ),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            leading: CircleAvatar(
                              backgroundColor: AppColors.field,
                              child: Icon(
                                Icons.confirmation_number_outlined,
                                color: _statusColor(ticket.status),
                              ),
                            ),
                            title: Text(
                              '#${ticket.issueNo} • ${ticket.type}',
                              style: const TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              [
                                if (ticket.detail.isNotEmpty) ticket.detail,
                                [
                                  if (ticket.department.isNotEmpty)
                                    ticket.department,
                                  if (ticket.factory.isNotEmpty) ticket.factory,
                                  if (ticket.date.isNotEmpty) ticket.date,
                                ].join(' • '),
                              ].where((s) => s.isNotEmpty).join('\n'),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                            trailing: Chip(
                              label: Text(ticket.status),
                              backgroundColor: AppColors.field,
                              side: BorderSide(
                                color: _statusColor(ticket.status),
                              ),
                              labelStyle: TextStyle(
                                color: _statusColor(ticket.status),
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onTap: () async {
                              final updated = await Navigator.of(context)
                                  .push<bool>(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          TicketDetailPage(ticket: ticket),
                                    ),
                                  );
                              if (updated == true && context.mounted) {
                                context.read<TicketsCubit>().refresh();
                              }
                            },
                          ),
                        ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
