import 'package:connectrpc/connect.dart';

/// Adds `authorization: Bearer <token>` to every call and reports
/// `unauthenticated` replies, which means the server wants a new `Login`.
Interceptor sessionInterceptor({
  required String? Function() token,
  required void Function() onUnauthenticated,
  void Function()? onSuccess,
}) {
  void check(Object error) {
    if (error is ConnectException && error.code == Code.unauthenticated) {
      onUnauthenticated();
    }
  }

  return <I extends Object, O extends Object>(AnyFn<I, O> next) =>
      (Request<I, O> req) async {
        final t = token();
        if (t != null && t.isNotEmpty) {
          req.headers.set('authorization', ['Bearer $t']);
        }
        try {
          final res = await next(req);
          onSuccess?.call();
          // A streamed reply fails while it is read.
          if (res is StreamResponse<I, O>) {
            return StreamResponse(
              res.spec,
              res.headers,
              res.message.handleError((Object e, StackTrace s) {
                check(e);
                Error.throwWithStackTrace(e, s);
              }),
              res.trailers,
            );
          }
          return res;
        } catch (e) {
          check(e);
          rethrow;
        }
      };
}
