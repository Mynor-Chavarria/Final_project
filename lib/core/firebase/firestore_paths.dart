class FirestorePaths {
  const FirestorePaths._();

  static String user(String uid) => 'users/$uid';

  static String userAccounts(String uid) => '${user(uid)}/accounts';

  static String userAccount(String uid, String accountId) =>
      '${userAccounts(uid)}/$accountId';

  static String accountMovements(String uid, String accountId) =>
      isCardId(accountId)
          ? '${userCards(uid)}/$accountId/movements'
          : '${userAccount(uid, accountId)}/movements';

  /// Las tarjetas viven en `cards` y su id siempre empieza con `card-`.
  static bool isCardId(String id) => id.startsWith('card-');

  static String userFcmTokens(String uid) => '${user(uid)}/fcmTokens';

  static String userCards(String uid) => '${user(uid)}/cards';
}
