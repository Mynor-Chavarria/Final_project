import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/dashboard_entity.dart';
import '../providers/dashboard_notifier_provider.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(dashboardNotifierProvider.notifier).loadAccounts();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(dashboardNotifierProvider);
    final session = ref.watch(authNotifierProvider).session;
    final userName =
        session?.firstName?.trim().isNotEmpty == true
            ? session!.firstName!.trim()
            : session?.username.trim();

    if (state.isLoading && state.accounts.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.errorMessage != null && state.accounts.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () {
                  ref.read(dashboardNotifierProvider.notifier).loadAccounts();
                },
                child: Text(l10n.retry),
              ),
            ],
          ),
        ),
      );
    }

    if (state.accounts.isEmpty) {
      return Center(child: Text(l10n.noAccountsData));
    }

    return ListView(
      key: const ValueKey('dashboard'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        Text(
          userName == null || userName.isEmpty
              ? l10n.home
              : l10n.greeting(userName),
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        Text(
          l10n.myAccounts,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        ...state.accounts.expand((account) {
          final localizedAccountName = _resolveAccountName(
            l10n,
            account.accountName,
          );
          final firstCard = state.accounts.firstWhere(
            (item) => item.isCard,
            orElse: () => account,
          );

          return [
            if (account.isCard && identical(account, firstCard)) ...[
              const SizedBox(height: 8),
              Text(
                l10n.myCards,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
            ],
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap:
                    () => context.pushNamed(
                      AppRoutes.accountHistoryName,
                      extra: {
                        'accountId': account.id,
                        'accountName': localizedAccountName,
                      },
                    ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 7,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              localizedAccountName,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              account.accountNumber,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              account.accountHolderName,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: Colors.black54),
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Text(
                                  account.currency,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                const SizedBox(width: 12),
                                _StatusBadge(
                                  active: account.status == 'active',
                                  label:
                                      account.status == 'active'
                                          ? l10n.statusActive
                                          : l10n.statusBlocked,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 5,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color:
                                Theme.of(
                                  context,
                                ).colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              _formatAmount(account),
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ];
        }),
      ],
    );
  }

  String _resolveAccountName(AppLocalizations l10n, String key) {
    switch (key) {
      case 'accountMonetary':
        return l10n.accountMonetary;
      case 'accountSaving':
        return l10n.accountSaving;
      case 'creditCard':
        return l10n.creditCard;
      default:
        return key;
    }
  }

  String _formatAmount(DashboardEntity account) {
    final symbol = account.currency == 'USD' ? r'$' : 'Q';
    final formatter = NumberFormat('$symbol #,##0.00', 'en_US');
    return formatter.format(account.availableBalance);
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.active, required this.label});

  final bool active;
  final String label;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.success : AppColors.error;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color),
        ),
      ],
    );
  }
}
