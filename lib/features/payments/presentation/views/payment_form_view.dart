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
import '../../domain/entities/payment_favorite_entity.dart';
import '../../domain/entities/payment_kind.dart';
import '../providers/payments_notifier_provider.dart';
import '../state/payment_form_state.dart';
import '../widgets/payment_confirm_sheet.dart';
import '../widgets/payment_favorites_sheet.dart';

/// Montos rápidos de recarga.
const _quickAmounts = [10, 20, 30, 50, 100];

class PaymentFormView extends ConsumerStatefulWidget {
  const PaymentFormView({required this.kind, super.key});

  final PaymentKind kind;

  @override
  ConsumerState<PaymentFormView> createState() => _PaymentFormViewState();
}

class _PaymentFormViewState extends ConsumerState<PaymentFormView> {
  final _formKey = GlobalKey<FormState>();
  final _reference = TextEditingController();
  final _amount = TextEditingController();
  final _alias = TextEditingController();

  String? _fromId;
  String? _providerId;
  bool _saveFavorite = false;

  PaymentKind get _kind => widget.kind;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(paymentFormNotifierProvider(_kind).notifier).load();
    });
  }

  @override
  void dispose() {
    _reference.dispose();
    _amount.dispose();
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

  String get _normalizedReference => _kind.normalizeReference(_reference.text);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(paymentFormNotifierProvider(_kind));
    final accounts = _accounts;

    if (_byId(accounts, _fromId) == null) {
      _fromId = accounts.isEmpty ? null : accounts.first.id;
    }

    return Scaffold(
      appBar: AppBar(title: Text(_title(l10n))),
      body: SafeArea(child: _body(context, l10n, state, accounts)),
    );
  }

  Widget _body(
    BuildContext context,
    AppLocalizations l10n,
    PaymentFormState state,
    List<DashboardEntity> accounts,
  ) {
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
                          .read(paymentFormNotifierProvider(_kind).notifier)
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
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.star_outline),
              label: Text(
                '${l10n.transferFavorites} (${state.favorites.length})',
              ),
              onPressed: _pickFavorite,
            ),
          ),
          const SizedBox(height: 16),
          _accountDropdown(l10n, accounts),
          const SizedBox(height: 16),
          _providerDropdown(l10n, state),
          const SizedBox(height: 16),
          _referenceField(l10n),
          const SizedBox(height: 16),
          if (_kind.isRecharge) ...[
            Text(
              l10n.paymentQuickAmounts,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final amount in _quickAmounts)
                  ActionChip(
                    label: Text('Q $amount'),
                    onPressed: () => setState(() => _amount.text = '$amount'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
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
          if (!_isKnownFavorite(state.favorites)) ..._favoriteSaveFields(l10n),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => _continue(context, l10n, state, accounts),
            child: Text(l10n.transferContinue),
          ),
        ],
      ),
    );
  }

  Widget _accountDropdown(
    AppLocalizations l10n,
    List<DashboardEntity> accounts,
  ) {
    return DropdownButtonFormField<String>(
      key: ValueKey('from-$_fromId'),
      isExpanded: true,
      initialValue: _fromId,
      decoration: InputDecoration(
        labelText: l10n.transferFromAccount,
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
      onChanged: (id) => setState(() => _fromId = id),
      validator: (v) => v == null ? l10n.transferRequired : null,
    );
  }

  Widget _providerDropdown(AppLocalizations l10n, PaymentFormState state) {
    return DropdownButtonFormField<String>(
      key: ValueKey('provider-$_providerId'),
      isExpanded: true,
      initialValue:
          state.providers.any((p) => p.id == _providerId) ? _providerId : null,
      decoration: InputDecoration(
        labelText:
            _kind.isRecharge
                ? l10n.paymentProviderOperator
                : l10n.paymentProviderService,
        border: const OutlineInputBorder(),
      ),
      items: [
        for (final provider in state.providers)
          DropdownMenuItem(
            value: provider.id,
            child: Text(provider.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (id) => setState(() => _providerId = id),
      validator: (v) => v == null ? l10n.transferRequired : null,
    );
  }

  Widget _referenceField(AppLocalizations l10n) {
    final recharge = _kind.isRecharge;
    return TextFormField(
      controller: _reference,
      keyboardType: recharge ? TextInputType.phone : TextInputType.text,
      textCapitalization: TextCapitalization.characters,
      inputFormatters: [
        FilteringTextInputFormatter.allow(
          RegExp(recharge ? r'[\d\s+-]' : r'[A-Za-z0-9-]'),
        ),
        LengthLimitingTextInputFormatter(recharge ? 16 : 30),
      ],
      decoration: InputDecoration(
        labelText:
            recharge ? l10n.paymentPhoneNumber : l10n.paymentContractNumber,
        prefixText: recharge ? '+502 ' : null,
        border: const OutlineInputBorder(),
      ),
      onChanged: (_) => setState(() {}),
      validator: (value) {
        if (_kind.isValidReference(_kind.normalizeReference(value ?? ''))) {
          return null;
        }
        return recharge
            ? l10n.paymentPhoneInvalid
            : l10n.paymentContractInvalid;
      },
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
            _alias.text = _providerName(
              ref.read(paymentFormNotifierProvider(_kind)),
            );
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

  String _providerName(PaymentFormState state) {
    for (final provider in state.providers) {
      if (provider.id == _providerId) return provider.name;
    }
    return '';
  }

  /// Si el servicio o teléfono ya está guardado no se ofrece guardarlo otra vez.
  bool _isKnownFavorite(List<PaymentFavoriteEntity> favorites) {
    final reference = _normalizedReference;
    return favorites.any(
      (f) => f.providerId == _providerId && f.reference == reference,
    );
  }

  Future<void> _pickFavorite() async {
    final favorite = await showModalBottomSheet<PaymentFavoriteEntity>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => PaymentFavoritesSheet(kind: _kind),
    );
    if (favorite == null || !mounted) return;

    setState(() {
      _providerId = favorite.providerId;
      _reference.text = favorite.reference;
      _saveFavorite = false;
    });
  }

  String? _validateAmount(
    AppLocalizations l10n,
    String? value,
    List<DashboardEntity> accounts,
  ) {
    final amount = parseAmount(value ?? '');
    if (amount == null || amount <= 0) return l10n.transferInvalidAmount;
    if (!_kind.isValidAmount(amount)) return l10n.paymentRechargeRange;
    final from = _byId(accounts, _fromId);
    if (from != null && amount > from.availableBalance) {
      return l10n.transferInsufficient;
    }
    return null;
  }

  Future<void> _continue(
    BuildContext context,
    AppLocalizations l10n,
    PaymentFormState state,
    List<DashboardEntity> accounts,
  ) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final from = _byId(accounts, _fromId)!;
    final amount = parseAmount(_amount.text)!;
    final reference = _normalizedReference;
    final providerId = _providerId!;
    final alias = _saveFavorite ? _alias.text.trim() : null;
    final notifier = ref.read(paymentFormNotifierProvider(_kind).notifier);
    final recharge = _kind.isRecharge;

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      showDragHandle: true,
      builder:
          (_) => PaymentConfirmSheet(
            kind: _kind,
            rows: [
              (l10n.transferFromAccount, accountTitle(l10n, from)),
              (
                recharge
                    ? l10n.paymentProviderOperator
                    : l10n.paymentProviderService,
                _providerName(state),
              ),
              (
                recharge ? l10n.paymentPhoneNumber : l10n.paymentContractNumber,
                recharge ? '+502 $reference' : reference,
              ),
              (l10n.transferAmount, formatMoney(from.currency, amount)),
              if (alias != null && alias.isNotEmpty)
                (l10n.transferFavoriteSave, alias),
            ],
            onConfirm:
                () => notifier.submit(
                  biometricReason: l10n.paymentBiometricReason,
                  fromAccountId: from.id,
                  providerId: providerId,
                  reference: reference,
                  amount: amount,
                  favoriteAlias: alias,
                ),
          ),
    );

    if (confirmed == true && context.mounted) await _showSuccess(context, l10n);
  }

  Future<void> _showSuccess(BuildContext context, AppLocalizations l10n) async {
    final receipt = ref.read(paymentFormNotifierProvider(_kind)).receipt;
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
            title: Text(
              _kind.isRecharge
                  ? l10n.rechargeSuccessTitle
                  : l10n.paymentSuccessTitle,
            ),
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
    return _kind.isRecharge
        ? l10n.paymentMobileRecharge
        : l10n.paymentServicePayment;
  }
}
