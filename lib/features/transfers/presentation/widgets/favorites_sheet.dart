import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/favorite_entity.dart';
import '../../domain/entities/transfer_kind.dart';
import '../providers/transfers_notifier_provider.dart';
import 'transfer_formatters.dart';

/// Lista de favoritos del tipo de transferencia; permite elegir uno o eliminarlo.
class FavoritesSheet extends ConsumerWidget {
  const FavoritesSheet({required this.kind, super.key});

  final TransferKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final favorites = ref.watch(
      transferFormNotifierProvider(kind).select((s) => s.favorites),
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
                      leading: const Icon(Icons.star),
                      title: Text(favorite.alias),
                      subtitle: Text(_subtitle(l10n, favorite)),
                      onTap: () => Navigator.of(context).pop(favorite),
                      trailing: IconButton(
                        tooltip: l10n.transferFavoriteDelete,
                        icon: const Icon(Icons.delete_outline),
                        onPressed:
                            () => ref
                                .read(
                                  transferFormNotifierProvider(kind).notifier,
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

  String _subtitle(AppLocalizations l10n, FavoriteEntity favorite) {
    final bank = favorite.bankName;
    final account =
        '${destinationTypeLabel(l10n, favorite.accountType)} · ${favorite.accountNumber}';
    return [if (bank != null) bank, favorite.holderName, account].join('\n');
  }
}
