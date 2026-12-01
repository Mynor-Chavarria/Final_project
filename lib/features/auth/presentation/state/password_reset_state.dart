class PasswordResetState {
  const PasswordResetState({
    this.isSending = false,
    this.sent = false,
    this.errorMessage,
  });

  final bool isSending;

  /// El correo se envió (o el correo no existe: no se revela).
  final bool sent;
  final String? errorMessage;

  PasswordResetState copyWith({
    bool? isSending,
    bool? sent,
    Object? errorMessage = _noChange,
  }) {
    return PasswordResetState(
      isSending: isSending ?? this.isSending,
      sent: sent ?? this.sent,
      errorMessage:
          identical(errorMessage, _noChange)
              ? this.errorMessage
              : errorMessage as String?,
    );
  }
}

const _noChange = Object();
