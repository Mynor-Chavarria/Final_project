import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/payment_kind.dart';
import '../providers/payments_notifier_provider.dart';

/// Lista de favoritos del tipo de pago; permite elegir uno o eliminarlo.
class PaymentFavoritesSheet extends ConsumerWidget {
  const PaymentFavoritesSheet({required this.kind, super.key});

  final PaymentKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(
      paymentFormNotifierProvider(kind).select((s) => s.favorites),
    );

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.transferFavorites,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (favorites.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text(l10n.transferFavoritesEmpty)),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: favorites.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final favorite = favorites[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        kind.isRecharge ? Icons.smartphone : Icons.receipt_long,
                      ),
                      title: Text(favorite.alias),
                      subtitle: Text(
                        '${favorite.providerName}\n${favorite.reference}',
                      ),
                      onTap: () => Navigator.of(context).pop(favorite),
                      trailing: IconButton(
                        tooltip: l10n.transferFavoriteDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed:
                            () => ref
                                .read(
                                  paymentFormNotifierProvider(kind).notifier,
                                )
                                .deleteFavorite(favorite.id),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
