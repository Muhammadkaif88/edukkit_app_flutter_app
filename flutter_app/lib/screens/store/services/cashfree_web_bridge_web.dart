import 'dart:async';
import 'dart:js_interop';
import 'package:flutter/foundation.dart';

@JS('launchCashfreeCheckout')
external JSPromise<JSAny?> _launchCashfreeCheckout(
  JSString paymentSessionId,
  JSString mode,
  JSString redirectTarget,
);

Future<Map<String, dynamic>> launchCashfreeWebCheckout({
  required String paymentSessionId,
  required String mode,
  String redirectTarget = '_modal',
}) async {
  try {
    debugPrint(
        '[CashfreeWebBridge] Invoking launchCashfreeCheckout (Mode: $mode, Target: $redirectTarget)...');
    final promise = _launchCashfreeCheckout(
      paymentSessionId.toJS,
      mode.toJS,
      redirectTarget.toJS,
    );
    final result = await promise.toDart;
    debugPrint('[CashfreeWebBridge] Cashfree JS SDK checkout finished: $result');
    return {'status': 'completed', 'data': result?.toString()};
  } catch (e) {
    debugPrint('[CashfreeWebBridge] Cashfree checkout exception: $e');
    return {'status': 'error', 'error': e.toString()};
  }
}
