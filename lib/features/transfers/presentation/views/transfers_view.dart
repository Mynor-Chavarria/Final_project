import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_routes.dart';
import '../../domain/entities/transfer_entity.dart';
import '../providers/transfers_notifier_provider.dart';

class TransfersView extends ConsumerStatefulWidget {
  const TransfersView({super.key});

  @override
  ConsumerState<TransfersView> createState() => _TransfersViewState();
}

class _TransfersViewState extends ConsumerState<TransfersView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(transfersNotifierProvider.notifier).loadTransferTypes(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(transfersNotifierProvider);

    if (state.isLoading && state.transferTypes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    return Padding(
      key: const ValueKey('transfers'),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.transfers,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: GridView.builder(
              itemCount: state.transferTypes.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.2,
              ),
              itemBuilder: (context, index) {
                final type = state.transferTypes[index];
                return _TransferTypeCard(
                  type: type,
                  label: _resolveLabel(l10n, type.labelKey),
                  onTap:
                      () => context.pushNamed(
                        AppRoutes.transferFormName,
                        pathParameters: {'kind': type.id},
                      ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _resolveLabel(AppLocalizations l10n, String key) {
    switch (key) {
      case 'transferThirdParty':
        return l10n.transferThirdParty;
      case 'transferOwn':
        return l10n.transferOwn;
      case 'transferACH':
        return l10n.transferACH;
      default:
        return key;
    }
  }
}

class _TransferTypeCard extends StatelessWidget {
  const _TransferTypeCard({
    required this.type,
    required this.label,
    required this.onTap,
  });

  final TransferTypeEntity type;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
      color: colorScheme.primaryContainer,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconData(type.iconCode, fontFamily: 'MaterialIcons'),
                size: 36,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(height: 10),
              Text(
                label,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
