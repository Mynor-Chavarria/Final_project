import '../../domain/entities/account_lookup_entity.dart';
import '../../domain/entities/transfer_kind.dart';

class AccountLookupModel {
  const AccountLookupModel({
    required this.accountNumber,
    required this.holderName,
    required this.accountType,
    required this.currency,
  });

  factory AccountLookupModel.fromJson(Map<String, dynamic> json) {
    return AccountLookupModel(
      accountNumber: json['accountNumber'] as String? ?? '',
      holderName: json['holderName'] as String? ?? '',
      accountType: DestinationAccountType.fromId(
        json['accountType'] as String?,
      ),
      currency: json['currency'] as String? ?? 'GTQ',
    );
  }

  final String accountNumber;
  final String holderName;
  final DestinationAccountType accountType;
  final String currency;

  AccountLookupEntity toEntity() {
    return AccountLookupEntity(
      accountNumber: accountNumber,
      holderName: holderName,
      accountType: accountType,
      currency: currency,
    );
  }
}
