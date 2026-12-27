Future<Map<String, dynamic>> launchCashfreeWebCheckout({
  required String paymentSessionId,
  required String mode,
  String redirectTarget = '_modal',
}) async {
  throw UnsupportedError('Cashfree Web JS SDK is only supported on Web.');
}
