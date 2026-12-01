// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Banca App';

  @override
  String get balance => 'Saldo';

  @override
  String get transactions => 'Transacciones';

  @override
  String get welcome => '¡Bienvenido!';

  @override
  String get login => 'Iniciar sesión';

  @override
  String get createAccount => 'Crear cuenta';

  @override
  String get username => 'Usuario';

  @override
  String get emailAddress => 'Correo electrónico';

  @override
  String get password => 'Contraseña';

  @override
  String get forgotPassword => '¿Olvidaste tu contraseña?';

  @override
  String get forgotPasswordTitle => 'Restablecer contraseña';

  @override
  String get forgotPasswordDescription =>
      'Ingresa tu correo y te enviaremos un enlace para crear una nueva contraseña.';

  @override
  String get forgotPasswordSend => 'Enviar enlace';

  @override
  String get forgotPasswordSent =>
      'Si el correo está registrado, recibirás un enlace para restablecer tu contraseña. Revisa también la carpeta de spam.';

  @override
  String get forgotPasswordFailed =>
      'No se pudo enviar el correo. Intenta de nuevo más tarde.';

  @override
  String get notUser => '¿No tienes un usuario?';

  @override
  String get registerNow => 'Regístrate ahora';

  @override
  String get alreadyHaveAccount => '¿Ya tienes una cuenta?';

  @override
  String get orContinueWith => 'O continúa con';

  @override
  String get dashboard => 'Tablero';

  @override
  String get home => 'Inicio';

  @override
  String greeting(String name) {
    return 'Hola, $name';
  }

  @override
  String get history => 'Historial';

  @override
  String get transfers => 'Transferencias';

  @override
  String get settings => 'Configuración';

  @override
  String get profile => 'Perfil';

  @override
  String get language => 'Idioma';

  @override
  String get english => 'Inglés';

  @override
  String get spanish => 'Español';

  @override
  String get logout => 'Cerrar sesión';

  @override
  String get logoutConfirmDescription =>
      '¿Estás seguro de que deseas cerrar sesión?';

  @override
  String get loggingIn => 'Iniciando sesión...';

  @override
  String get loggingOut => 'Cerrando sesión...';

  @override
  String get creatingAccount => 'Creando cuenta...';

  @override
  String get accept => 'Aceptar';

  @override
  String get cancel => 'Cancelar';

  @override
  String get emailRequired => 'El correo electronico es obligatorio.';

  @override
  String get emailInvalid => 'Ingresa un correo electronico valido.';

  @override
  String get fullNameRequired => 'El nombre completo es obligatorio.';

  @override
  String get genderRequired => 'El genero es obligatorio.';

  @override
  String get usernameRequired => 'El usuario es obligatorio.';

  @override
  String get passwordRequired => 'La contraseña es obligatoria.';

  @override
  String get passwordMinLength =>
      'La contraseña debe tener al menos 6 caracteres.';

  @override
  String get loginFailed =>
      'No fue posible iniciar sesión. Verifica tus credenciales.';

  @override
  String get registrationFailed =>
      'No fue posible crear la cuenta. Verifica los datos.';

  @override
  String get sessionExpired =>
      'Tu sesión expiró. Por favor inicia sesión nuevamente.';

  @override
  String get sessionEnded => 'Sesión finalizada';

  @override
  String get fullName => 'Nombre completo';

  @override
  String get userId => 'ID de usuario';

  @override
  String get gender => 'Género';

  @override
  String get genderFemale => 'Femenino';

  @override
  String get genderMale => 'Masculino';

  @override
  String get genderOther => 'Otro';

  @override
  String get myAccounts => 'Mis productos';

  @override
  String get myCards => 'Mis tarjetas';

  @override
  String get accountName => 'Nombre de la cuenta';

  @override
  String get accountMonetary => 'Cuenta Monetaria';

  @override
  String get accountSaving => 'Cuenta de Ahorro';

  @override
  String get creditCard => 'Tarjeta de Crédito';

  @override
  String get accountNumber => 'Número de cuenta';

  @override
  String get accountHolderName => 'Nombre asociado';

  @override
  String get amountInQuetzales => 'Monto en quetzales';

  @override
  String get noAccountsData => 'No hay cuentas disponibles.';

  @override
  String get payments => 'Pagos';

  @override
  String get paymentServicePayment => 'Pago de Servicios';

  @override
  String get paymentMobileRecharge => 'Recarga Móvil';

  @override
  String get accountHistory => 'Historial';

  @override
  String get allMovements => 'Todos';

  @override
  String get credit => 'Crédito';

  @override
  String get debit => 'Débito';

  @override
  String get filterFrom => 'Desde';

  @override
  String get filterTo => 'Hasta';

  @override
  String get noTransactions => 'Sin movimientos en este período.';

  @override
  String get selectDate => 'Seleccionar fecha';

  @override
  String get clearFilters => 'Limpiar filtros';

  @override
  String get loadMore => 'Cargar más';

  @override
  String get movementType => 'Tipo de movimiento';

  @override
  String get transferThirdParty => 'Terceros';

  @override
  String get transferOwn => 'Propias';

  @override
  String get transferACH => 'Otros Bancos ACH';

  @override
  String get transferFromAccount => 'Cuenta origen';

  @override
  String get transferToAccount => 'Cuenta destino';

  @override
  String get transferDestination => 'Destino';

  @override
  String get transferAmount => 'Monto';

  @override
  String get transferNote => 'Descripción (opcional)';

  @override
  String get transferContinue => 'Continuar';

  @override
  String get transferConfirmTitle => 'Confirmar transferencia';

  @override
  String get transferConfirmAction => 'Confirmar';

  @override
  String get transferAccountNumber => 'Número de cuenta';

  @override
  String get transferValidateAccount => 'Validar';

  @override
  String get transferAccountValidated => 'Cuenta validada';

  @override
  String get transferValidateFirst => 'Valida la cuenta antes de continuar';

  @override
  String get transferHolderName => 'Nombre del titular';

  @override
  String get transferBank => 'Banco';

  @override
  String get transferAccountType => 'Tipo de cuenta';

  @override
  String get transferTypeMonetary => 'Monetaria';

  @override
  String get transferTypeSaving => 'Ahorro';

  @override
  String get transferFavorites => 'Favoritos';

  @override
  String get transferFavoritesEmpty => 'Aún no tienes favoritos guardados';

  @override
  String get transferFavoriteSave => 'Guardar como favorito';

  @override
  String get transferFavoriteAlias => 'Alias del favorito';

  @override
  String get transferFavoriteDelete => 'Eliminar favorito';

  @override
  String get transferFavoriteSaved => 'Destino guardado en tus favoritos';

  @override
  String get transferSuccessTitle => 'Transferencia realizada';

  @override
  String get transferReference => 'Referencia';

  @override
  String get transferBiometricReason => 'Confirma la transferencia';

  @override
  String get transferNeedTwoAccounts =>
      'Necesitas al menos dos cuentas activas para transferir entre tus cuentas.';

  @override
  String get transferInvalidAmount => 'Ingresa un monto válido';

  @override
  String get transferInsufficient => 'El monto supera el saldo disponible';

  @override
  String get transferRequired => 'Campo requerido';

  @override
  String get transferInvalidAccount => 'Número de cuenta inválido';

  @override
  String get transferInvalidBamAccount => 'Las cuentas BAM tienen 10 dígitos';

  @override
  String get transferLoadError =>
      'No se pudo cargar la información. Verifica que el servidor esté disponible.';

  @override
  String get transferAvailable => 'Disponible';

  @override
  String get paymentProviderService => 'Servicio';

  @override
  String get paymentProviderOperator => 'Operador';

  @override
  String get paymentContractNumber => 'Número de contrato o contador';

  @override
  String get paymentContractInvalid =>
      'Ingresa un número válido (3 a 30 letras, números o guiones)';

  @override
  String get paymentPhoneNumber => 'Número de teléfono';

  @override
  String get paymentPhoneInvalid => 'El teléfono debe tener 8 dígitos';

  @override
  String get paymentRechargeRange => 'La recarga debe estar entre Q5 y Q500';

  @override
  String get paymentQuickAmounts => 'Montos rápidos';

  @override
  String get paymentConfirmTitle => 'Confirmar pago';

  @override
  String get paymentSuccessTitle => 'Pago realizado';

  @override
  String get rechargeSuccessTitle => 'Recarga realizada';

  @override
  String get paymentBiometricReason => 'Confirma el pago';

  @override
  String get transferServicePayment => 'Pago de Servicios';

  @override
  String get transferMobileRecharge => 'Recarga Móvil';

  @override
  String get retry => 'Reintentar';

  @override
  String get noProfileData => 'No hay datos de perfil disponibles.';

  @override
  String get profileLoadFailed => 'No fue posible cargar tu perfil.';

  @override
  String get assistant => 'Asistente';

  @override
  String get assistantWelcome =>
      '¡Hola! Puedo avisar de tu viaje al banco, hacer depósitos entre tus cuentas y pagar servicios. Cada operación te pedirá confirmación biométrica.';

  @override
  String get assistantHint => 'Escribe al asistente…';

  @override
  String get assistantError =>
      'El asistente no pudo responder. Intenta de nuevo.';

  @override
  String get confirmWithBiometrics => 'Confirmar';

  @override
  String get rejectAction => 'Cancelar';

  @override
  String get biometricReason => 'Confirma esta operación';

  @override
  String get biometricFailed =>
      'No se completó la confirmación. La operación no se ejecutó.';

  @override
  String get actionExecuted => 'Operación realizada';

  @override
  String get actionRejected => 'Operación cancelada';

  @override
  String get actionExpired =>
      'Esta operación expiró. Pídela de nuevo al asistente.';

  @override
  String get actionFailed => 'No fue posible completar la operación.';

  @override
  String get actionTravelNotice => 'Aviso de viaje';

  @override
  String get actionDeposit => 'Depósito / transferencia';

  @override
  String get actionServicePayment => 'Pago de servicio';

  @override
  String get actionCardBlock => 'Bloquear tarjeta';

  @override
  String get statusActive => 'Activa';

  @override
  String get statusBlocked => 'Bloqueada';
}
