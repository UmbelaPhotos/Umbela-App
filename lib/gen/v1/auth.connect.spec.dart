//
//  Generated code. Do not modify.
//  source: v1/auth.proto
//

import "package:connectrpc/connect.dart" as connect;
import "auth.pb.dart" as v1auth;

abstract final class AuthService {
  /// Fully-qualified name of the AuthService service.
  static const name = 'umbela.v1.AuthService';

  /// Prueba la posesión del secreto del servidor (QR)
  static const identify = connect.Spec(
    '/$name/Identify',
    connect.StreamType.unary,
    v1auth.IdentifyRequest.new,
    v1auth.IdentifyResponse.new,
  );

  /// Número al azar que la app firma para entrar
  static const challenge = connect.Spec(
    '/$name/Challenge',
    connect.StreamType.unary,
    v1auth.ChallengeRequest.new,
    v1auth.ChallengeResponse.new,
  );

  /// Comprueba la firma y entrega el token de sesión
  static const login = connect.Spec(
    '/$name/Login',
    connect.StreamType.unary,
    v1auth.LoginRequest.new,
    v1auth.LoginResponse.new,
  );

  /// Botón de pánico: apaga el servidor
  static const shutdown = connect.Spec(
    '/$name/Shutdown',
    connect.StreamType.unary,
    v1auth.ShutdownRequest.new,
    v1auth.ShutdownResponse.new,
  );
}
