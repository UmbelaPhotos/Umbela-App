import 'package:connectrpc/connect.dart';

/// Adds `authorization: Bearer <token>` to every call and reports
/// `unauthenticated` replies, which means the server wants a new `Unlock`.
Interceptor sessionInterceptor({
  required String? Function() token,
  required void Function() onUnauthenticated,
  void Function()? onSuccess,
}) {
  return <I extends Object, O extends Object>(AnyFn<I, O> next) =>
      (Request<I, O> req) async {
        final t = token();
        if (t != null && t.isNotEmpty) {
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
