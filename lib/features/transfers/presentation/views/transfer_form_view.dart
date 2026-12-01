import 'package:banca_app/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../../dashboard/domain/entities/dashboard_entity.dart';
import '../../../dashboard/presentation/providers/dashboard_notifier_provider.dart';
import '../../../dashboard/presentation/widgets/account_labels.dart';
import '../../domain/entities/favorite_entity.dart';
import '../../domain/entities/transfer_kind.dart';
import '../providers/transfers_notifier_provider.dart';
import '../state/transfer_form_state.dart';
import '../widgets/favorites_sheet.dart';
import '../widgets/transfer_confirm_sheet.dart';
import '../widgets/transfer_formatters.dart';

class TransferFormView extends ConsumerStatefulWidget {
  const TransferFormView({required this.kind, super.key});

  final TransferKind kind;

  @override
  ConsumerState<TransferFormView> createState() => _TransferFormViewState();
}

class _TransferFormViewState extends ConsumerState<TransferFormView> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _holder = TextEditingController();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _alias = TextEditingController();

  String? _fromId;
  String? _toId;
  String? _bankId;
  DestinationAccountType _type = DestinationAccountType.monetaria;
  bool _saveFavorite = false;

  TransferKind get _kind => widget.kind;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(transferFormNotifierProvider(_kind).notifier).load();
    });
  }

  @override
  void dispose() {
    _number.dispose();
    _holder.dispose();
    _amount.dispose();
    _note.dispose();
    _alias.dispose();
    super.dispose();
  }

  List<DashboardEntity> get _accounts {
    return ref
        .watch(dashboardNotifierProvider)
        .accounts
        .where((account) => !account.isCard && account.status == 'active')
        .toList(growable: false);
  }

  DashboardEntity? _byId(List<DashboardEntity> accounts, String? id) {
    for (final account in accounts) {
      if (account.id == id) return account;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(transferFormNotifierProvider(_kind));
    final accounts = _accounts;

    if (_byId(accounts, _fromId) == null) {
      _fromId = accounts.isEmpty ? null : accounts.first.id;
    }
    if (_toId == _fromId) _toId = null;

    return Scaffold(
      appBar: AppBar(title: Text(_title(l10n))),
      body: SafeArea(child: _body(context, l10n, state, accounts)),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    TransferFormState state,
    List<DashboardEntity> accounts,
  ) {
    if (_kind == TransferKind.own && accounts.length < 2) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Center(child: Text(l10n.transferNeedTwoAccounts)),
      );
    }

    if (state.loadFailed) {
      return Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l10n.transferLoadError, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed:
                  () =>
                      ref
                          .read(transferFormNotifierProvider(_kind).notifier)
                          .load(),
              child: Text(l10n.retry),
            ),
          ],
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (_kind.supportsFavorites) ...[
            _favoritesButton(l10n, state.favorites),
            const SizedBox(height: 16),
          ],
          _accountDropdown(
            label: l10n.transferFromAccount,
            accounts: accounts,
            value: _fromId,
            onChanged: (id) => setState(() => _fromId = id),
          ),
          const SizedBox(height: 16),
          ..._destinationFields(l10n, state, accounts),
          TextFormField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*[.,]?\d{0,2}')),
            ],
            decoration: InputDecoration(
              labelText: l10n.transferAmount,
              border: const OutlineInputBorder(),
            ),
            validator: (value) => _validateAmount(l10n, value, accounts),
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _note,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: l10n.transferNote,
              border: const OutlineInputBorder(),
            ),
          ),
          if (_kind.supportsFavorites && !_isKnownFavorite(state.favorites))
            ..._favoriteSaveFields(l10n),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => _continue(context, l10n, state, accounts),
            child: Text(l10n.transferContinue),
          ),
        ],
      ),
    );
  }

  Widget _favoritesButton(AppLocalizations l10n, List<FavoriteEntity> favs) {
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.star_outline),
        label: Text('${l10n.transferFavorites} (${favs.length})'),
        onPressed: _pickFavorite,
      ),
    );
  }

  Widget _accountDropdown({
    required String label,
    required List<DashboardEntity> accounts,
    required String? value,
    required ValueChanged<String?> onChanged,
  }) {
    final l10n = AppLocalizations.of(context)!;
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$value'),
      isExpanded: true,
      initialValue: value,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final account in accounts)
          DropdownMenuItem(
            value: account.id,
            child: Text(
              '${accountTitle(l10n, account)}  ·  '
              '${formatMoney(account.currency, account.availableBalance)}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
      validator: (v) => v == null ? l10n.transferRequired : null,
    );
  }

  List<Widget> _destinationFields(
    AppLocalizations l10n,
    TransferFormState state,
    List<DashboardEntity> accounts,
  ) {
    switch (_kind) {
      case TransferKind.own:
        return [
          _accountDropdown(
            label: l10n.transferToAccount,
            accounts: accounts.where((a) => a.id != _fromId).toList(),
            value: _toId,
            onChanged: (id) => setState(() => _toId = id),
          ),
          const SizedBox(height: 16),
        ];
      case TransferKind.thirdParty:
        return [
          _numberField(l10n, withValidate: true, state: state),
          const SizedBox(height: 16),
        ];
      case TransferKind.ach:
        final banks = state.banks;
        return [
          DropdownButtonFormField<String>(
            key: ValueKey('bank-$_bankId'),
            isExpanded: true,
            initialValue: banks.any((b) => b.id == _bankId) ? _bankId : null,
            decoration: InputDecoration(
              labelText: l10n.transferBank,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final bank in banks)
                DropdownMenuItem<String>(
                  value: bank.id,
                  child: Text(bank.name),
                ),
            ],
            onChanged: (id) => setState(() => _bankId = id),
            validator: (v) => v == null ? l10n.transferRequired : null,
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<DestinationAccountType>(
            key: ValueKey('type-$_type'),
            initialValue: _type,
            decoration: InputDecoration(
              labelText: l10n.transferAccountType,
              border: const OutlineInputBorder(),
            ),
            items: [
              for (final type in DestinationAccountType.values)
                DropdownMenuItem(
                  value: type,
                  child: Text(destinationTypeLabel(l10n, type)),
                ),
            ],
            onChanged: (type) => setState(() => _type = type ?? _type),
          ),
          const SizedBox(height: 16),
          _numberField(l10n, withValidate: false, state: state),
          const SizedBox(height: 16),
          TextFormField(
            controller: _holder,
            textCapitalization: TextCapitalization.words,
            maxLength: 60,
            decoration: InputDecoration(
              labelText: l10n.transferHolderName,
              border: const OutlineInputBorder(),
            ),
            validator:
                (v) =>
                    (v ?? '').trim().length < 3 ? l10n.transferRequired : null,
          ),
          const SizedBox(height: 4),
        ];
    }
  }

  Widget _numberField(
    AppLocalizations l10n, {
    required bool withValidate,
    required TransferFormState state,
  }) {
    final digits = digitsOf(_number.text);
    final validNumber = _kind.isValidAccountNumber(digits);
    final lookup = state.lookup;
    final lookupError = state.lookupError;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextFormField(
                controller: _number,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[\d\s-]')),
                  LengthLimitingTextInputFormatter(30),
                ],
                decoration: InputDecoration(
                  labelText: l10n.transferAccountNumber,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) {
                  ref
                      .read(transferFormNotifierProvider(_kind).notifier)
                      .clearLookup();
                  setState(() {});
                },
                validator: (v) {
                  final d = digitsOf(v ?? '');
                  if (!_kind.isValidAccountNumber(d)) {
                    return _kind == TransferKind.thirdParty
                        ? l10n.transferInvalidBamAccount
                        : l10n.transferInvalidAccount;
                  }
                  if (withValidate && lookup?.accountNumber != d) {
                    return l10n.transferValidateFirst;
                  }
                  return null;
                },
              ),
            ),
            if (withValidate) ...[
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.tonal(
                  onPressed:
                      validNumber && !state.isLookingUp
                          ? () => ref
                              .read(
                                transferFormNotifierProvider(_kind).notifier,
                              )
                              .lookupAccount(digits)
                          : null,
                  child:
                      state.isLookingUp
                          ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : Text(l10n.transferValidateAccount),
                ),
              ),
            ],
          ],
        ),
        if (withValidate && lookup != null && lookup.accountNumber == digits)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle,
                  size: 18,
                  color: AppColors.success,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${l10n.transferAccountValidated}: ${lookup.holderName} · '
                    '${destinationTypeLabel(l10n, lookup.accountType)}',
                    style: const TextStyle(color: AppColors.success),
                  ),
                ),
              ],
            ),
          ),
        if (withValidate && lookupError != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              transferErrorText(l10n, lookupError),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
      ],
    );
  }

  List<Widget> _favoriteSaveFields(AppLocalizations l10n) {
    return [
      const SizedBox(height: 8),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        value: _saveFavorite,
        title: Text(l10n.transferFavoriteSave),
        onChanged: (value) {
          setState(() => _saveFavorite = value ?? false);
          if (_saveFavorite && _alias.text.isEmpty) {
            _alias.text = _suggestAlias();
          }
        },
      ),
      if (_saveFavorite)
        TextFormField(
          controller: _alias,
          maxLength: 40,
          decoration: InputDecoration(
            labelText: l10n.transferFavoriteAlias,
            border: const OutlineInputBorder(),
          ),
          validator:
              (v) => (v ?? '').trim().isEmpty ? l10n.transferRequired : null,
        ),
    ];
  }

  String _suggestAlias() {
    if (_kind == TransferKind.ach) return _holder.text.trim();
    return ref.read(transferFormNotifierProvider(_kind)).lookup?.holderName ??
        '';
  }

  /// Si el destino ya está guardado no se ofrece guardarlo otra vez.
  bool _isKnownFavorite(List<FavoriteEntity> favorites) {
    final digits = digitsOf(_number.text);
    return favorites.any(
      (f) =>
          digitsOf(f.accountNumber) == digits &&
          (_kind != TransferKind.ach || f.bankId == _bankId),
    );
  }

  Future<void> _pickFavorite() async {
    final favorite = await showModalBottomSheet<FavoriteEntity>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => FavoritesSheet(kind: _kind),
    );
    if (favorite == null || !mounted) return;

    setState(() {
      _number.text = favorite.accountNumber;
      _holder.text = favorite.holderName;
      _type = favorite.accountType;
      _bankId = favorite.bankId;
      _saveFavorite = false;
    });
    final notifier = ref.read(transferFormNotifierProvider(_kind).notifier);
    notifier.clearLookup();
    if (_kind == TransferKind.thirdParty) {
      // El titular se vuelve a validar: la cuenta pudo cambiar desde que se guardó.
      await notifier.lookupAccount(favorite.accountNumber);
    }
  }

  String? _validateAmount(
    AppLocalizations l10n,
    String? value,
    List<DashboardEntity> accounts,
  ) {
    final amount = parseAmount(value ?? '');
    if (amount == null || amount <= 0) return l10n.transferInvalidAmount;
    final from = _byId(accounts, _fromId);
    if (from != null && amount > from.availableBalance) {
      return l10n.transferInsufficient;
    }
    return null;
  }

  Future<void> _continue(
    BuildContext context,
    AppLocalizations l10n,
    TransferFormState state,
    List<DashboardEntity> accounts,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final from = _byId(accounts, _fromId)!;
    final amount = parseAmount(_amount.text)!;
    final note = _note.text.trim();
    final alias =
        _kind.supportsFavorites && _saveFavorite ? _alias.text.trim() : null;
    final notifier = ref.read(transferFormNotifierProvider(_kind).notifier);
    final bankName =
        state.banks
            .where((b) => b.id == _bankId)
            .map((b) => b.name)
            .firstOrNull;
    final lookup = state.lookup;

    final to = _byId(accounts, _toId);
    final destination = switch (_kind) {
      TransferKind.own => accountTitle(l10n, to!),
      TransferKind.thirdParty =>
        '${lookup?.holderName ?? ''}\n${digitsOf(_number.text)}',
      TransferKind.ach =>
        '$bankName\n${_holder.text.trim()}\n'
            '${destinationTypeLabel(l10n, _type)} · ${digitsOf(_number.text)}',
    };

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      showDragHandle: true,
      builder:
          (_) => TransferConfirmSheet(
            kind: _kind,
            rows: [
              (l10n.transferFromAccount, accountTitle(l10n, from)),
              (l10n.transferDestination, destination),
              (l10n.transferAmount, formatMoney(from.currency, amount)),
              if (note.isNotEmpty) (l10n.transferNote, note),
              if (alias != null && alias.isNotEmpty)
                (l10n.transferFavoriteSave, alias),
            ],
            onConfirm:
                () => notifier.submit(
                  biometricReason: l10n.transferBiometricReason,
                  fromAccountId: from.id,
                  amount: amount,
                  note: note,
                  toAccountId: to?.id,
                  accountNumber:
                      _kind == TransferKind.own ? null : _number.text,
                  bankId: _bankId,
                  holderName: _kind == TransferKind.ach ? _holder.text : null,
                  accountType: _kind == TransferKind.ach ? _type : null,
                  favoriteAlias: alias,
                ),
          ),
    );

    if (confirmed == true && context.mounted) await _showSuccess(context, l10n);
  }

  Future<void> _showSuccess(BuildContext context, AppLocalizations l10n) async {
    final receipt = ref.read(transferFormNotifierProvider(_kind)).receipt;
    if (receipt == null) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => AlertDialog(
            icon: const Icon(
              Icons.check_circle,
              color: AppColors.success,
              size: 48,
            ),
            title: Text(l10n.transferSuccessTitle),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  formatMoney(receipt.currency, receipt.amount),
                  style: Theme.of(dialogContext).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                Text('${l10n.transferReference}: ${receipt.reference}'),
                if (receipt.favoriteSaved) ...[
                  const SizedBox(height: 8),
                  Text(l10n.transferFavoriteSaved, textAlign: TextAlign.center),
                ],
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(l10n.accept),
              ),
            ],
          ),
    );
    if (context.mounted) context.pop();
  }

  String _title(AppLocalizations l10n) {
    return switch (_kind) {
      TransferKind.own => l10n.transferOwn,
      TransferKind.thirdParty => l10n.transferThirdParty,
      TransferKind.ach => l10n.transferACH,
    };
  }
}
