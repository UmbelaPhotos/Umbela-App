import 'package:flutter_test/flutter_test.dart';
import 'package:umbela_app/core/security/profile.dart';
import 'package:umbela_app/core/security/security_controller.dart';
import 'package:umbela_app/features/auth/presentation/login_screen.dart'
    show demoPairing;
import 'package:umbela_app/core/network/bridges.dart';

const fp = '0123456789abcdef0123456789abcdef01234567';

void main() {
  test('accepts plain bridges, with or without the Bridge prefix', () {
    final r = parseBridges(
      '# my bridges\n'
      'Bridge 203.0.113.7:443 $fp\n'
      '\n'
      '[2001:db8::1]:9001 $fp\n',
    );
    expect(r.error, isNull);
    expect(r.lines, [
      '203.0.113.7:443 ${fp.toUpperCase()}',
      '[2001:db8::1]:9001 ${fp.toUpperCase()}',
    ]);
  });

  test('empty text means no bridges', () {
    expect(parseBridges('  \n').lines, isEmpty);
    expect(parseBridges('').error, isNull);
  });

  test('says why a line is refused', () {
    expect(
      parseBridges('obfs4 1.2.3.4:443 $fp cert=x').error,
      contains('obfs4'),
    );
    expect(
      parseBridges('mi-servidor.com:443 $fp').error,
      contains('IP:port'),
    );
    expect(parseBridges('999.1.1.1:443 $fp').error, contains('IP:port'));
    expect(parseBridges('1.2.3.4:0 $fp').error, contains('IP:port'));
    expect(parseBridges('1.2.3.4:443').error, contains('fingerprint'));
    expect(parseBridges('1.2.3.4:443 abc').error, contains('fingerprint'));
    expect(parseBridges('ok\n1.2.3.4:443 $fp').error, contains('Line 1'));
  });

  test('a profile keeps its bridges; old profiles have none', () {
    final p = Profile(
      id: 'a',
      name: 'Ana',
      color: ProfileColor.blue,
      pairing: demoPairing(),
      bridges: const ['1.2.3.4:443 AB'],
    );
    expect(Profile.fromMap(p.toMap()).bridges, ['1.2.3.4:443 AB']);
    final old = p.toMap()..remove('bridges');
    expect(Profile.fromMap(old).bridges, isEmpty);
  });

  test('own bridges win, then the default, then none', () {
    Profile profile(List<String> b) => Profile(
      id: 'a',
      name: 'Ana',
      color: ProfileColor.blue,
      pairing: demoPairing(),
      bridges: b,
    );
    const withDefault = SecurityState(defaultBridges: ['9.9.9.9:9 DEF']);
    expect(withDefault.bridgesFor(profile(['1.1.1.1:1 OWN'])), [
      '1.1.1.1:1 OWN',
    ]);
    expect(withDefault.bridgesFor(profile([])), ['9.9.9.9:9 DEF']);
    expect(withDefault.bridgesFor(null), [
      '9.9.9.9:9 DEF',
    ]); // pairing a new server
    expect(const SecurityState().bridgesFor(profile([])), isEmpty);
  });
}
