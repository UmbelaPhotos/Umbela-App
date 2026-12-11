import 'package:connectrpc/connect.dart';

/// Adds `authorization: Bearer <token>` to every call and reports
/// `unauthenticated` replies, which means the server wants a new `Unlock`.
/// When [expired] says the token ran out, the call is not even sent.
Interceptor sessionInterceptor({
  required String? Function() token,
  required void Function() onUnauthenticated,
  bool Function()? expired,
  void Function()? onSuccess,
}) {
  return <I extends Object, O extends Object>(AnyFn<I, O> next) =>
      (Request<I, O> req) async {
        final t = token();
        if (t != null && t.isNotEmpty) {
          final procedure = req.spec.procedure;
          final public =
              procedure.endsWith('/Identify') || procedure.endsWith('/Unlock');
          if (!public && expired?.call() == true) {
            onUnauthenticated();
            throw ConnectException(Code.unauthenticated, 'session expired');
          }
          req.headers.set('authorization', ['Bearer $t']);
        }
        try {
          final res = await next(req);
          onSuccess?.call();
          return res;
        } on ConnectException catch (e) {
          if (e.code == Code.unauthenticated) onUnauthenticated();
          rethrow;
        }
      };
}
