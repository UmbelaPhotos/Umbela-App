# umbela_app

Cliente Flutter de Umbela (fototeca privada, self-hosted, sobre Tor).

## Modelo de acceso
- El QR de `umbela pair` trae `umbela://pair?onion=<host>.onion&port=<n>&salt=<b64url>&id=<b64url>&auth=<b32>` (id = secreto con el que el servidor demuestra que es él; auth = clave privada x25519 de este teléfono para la autorización de cliente del onion v3, se guarda como secreto).
- Input del usuario: usuario y contraseña. `KEK = Argon2id(u32be(len(usuario)) || usuario || u32be(len(contraseña)) || contraseña, salt)`, con el usuario en NFKC + case fold y la contraseña en NFKC (t=3, m=64 MiB, p=4, 32 B; igual que `DeriveKEK` en Go, con vector de prueba en `test/security_test.dart`).
- La arquitectura completa de la app está en [ARCHITECTURE.md](ARCHITECTURE.md); la del servidor, en `umbela_server/docs/security.md`.
- Antes de enviar la KEK, la app llama `Identify` y verifica un HMAC, hecho con el secreto del QR, sobre un nonce y el certificado TLS de la conexión.
- `Unlock(kek)` se llama una vez; el servidor devuelve un `session_token` (solo RAM) que se manda como `Bearer` y evita volver a exponer la KEK. Si el servidor responde `unauthenticated`, se vuelve a hacer `Unlock`.
- Switch de biometría: ON = KEK tras biometría de hardware, se pide cada vez y la app se bloquea al salir; OFF = KEK guardada sin biometría, la app no se bloquea.

## Desarrollo
- Contrato Connect: `proto/v1`. Regenerar: `protoc -I proto --dart_out=lib/gen --connect-dart_out=lib/gen proto/v1/*.proto` (necesita `protoc-gen-dart` de `protoc_plugin` y `protoc-gen-connect-dart` del paquete `connectrpc` en el PATH).
- Por defecto usa datos mock y el botón de QR empareja un servidor de demostración: `flutter run`. Servidor real: `--dart-define=USE_MOCK=false`.
- Tor: cliente embebido (paquete `tor`, requiere Rust + cargo-ndk). En emulador: `--dart-define=TOR_EXTERNAL=true` con un SOCKS5 en 127.0.0.1:9050.
- Transporte: Connect sobre HTTP/1.1 plano dentro del onion, con `dart:io` HttpClient + túnel SOCKS5 (el nombre .onion lo resuelve Tor).

## Mapa (pestaña Places)
- **Proveedor:** [OpenFreeMap](https://openfreemap.org), tiles vectoriales con el estilo `liberty` (`https://tiles.openfreemap.org/styles/liberty`). No necesita API key, cuenta ni registro.
- **Anonimato a través de Tor:** el mapa no usa el cliente HTTP global. `loadTorMapStyle` ([tor_map_style.dart](lib/core/map/tor_map_style.dart)) descarga el estilo, el TileJSON, los sprites y cada tile con `torHttpClient` ([tor_http.dart](lib/core/network/tor_http.dart)): un túnel SOCKS5 hacia el Tor embebido, con el nombre del host sin resolver (el DNS lo hace Tor). Para `https` se hace TLS encima del túnel con un par de sockets en loopback, porque `SecureSocket.secure` no acepta el `TunnelSocket`; el certificado se valida contra el host real. El `.onion` de la fototeca también va por `https`, para tener el intercambio de claves poscuántico (`X25519MLKEM768`); solo para ese host se acepta un certificado autofirmado, que se fija en la primera conexión y se verifica con `Identify` antes de enviar la KEK.
- **Qué ve OpenFreeMap:** una IP de salida de Tor y las coordenadas de los tiles que se piden (`z/x/y`). No ve tu IP, ni cuenta, ni tus fotos ni sus coordenadas: los marcadores se dibujan en el teléfono con los lugares que da tu servidor. Cloudflare actúa de CDN delante de OpenFreeMap y procesa esas peticiones. Los tiles piden zonas, así que el mapa **no** arranca encuadrando tus fotos: empieza fijo en (0, 0) con zoom 2, que es también el zoom mínimo (con restricción de cámara a ±85° de latitud y ±180° de longitud, para que el mundo no se repita).
- **Marcadores y agrupación:** cada marcador es la portada de un lugar (celda de ~0,05° ≈ 5 km del servidor). Por nivel de zoom se agrupan en pantalla los lugares a menos de 56 px ([place_clusters.dart](lib/core/map/place_clusters.dart)): alejado se juntan los barrios de una ciudad, al acercar se separan. Un grupo muestra la suma de fotos y la portada del lugar con más.
- **Toque en un marcador:** por debajo de z15 anima la cámara a z15 (un grupo, a encuadrar sus lugares); desde z15 abre la pantalla del lugar (`/place/:ids`), con las fotos por fecha como un álbum. Fotos sin ubicación (0, 0) no cuentan: no tienen marcador ni salen en el lugar.
- **Actualizar:** el botón circular de arriba a la derecha vuelve a pedir los lugares y descarta las listas de fotos en caché.
- **Servidor:** `GetTimeline` acepta `place_id` (ids de `ListPlaces`, varios separados por comas) y devuelve las fotos de esas celdas. Hay que recompilar y reiniciar el servidor para que lo use; uno anterior lo ignora y devuelve todo el timeline.
- **Modo mock:** no toca la red y dibuja una cuadrícula.

### Licencias y términos del mapa
- **Sin licencia ni acuerdo que gestionar:** OpenFreeMap es gratuito y sin clave. Sus [términos](https://openfreemap.org/tos/) piden uso legal, no interrumpir el servicio y no extraer datos de forma automatizada, salvo descargas offline (hasta 3 000 tiles y 50 MB por descarga, 4 peticiones en paralelo y un User-Agent propio). Esta app solo pide los tiles que se ven en pantalla, así que encaja; no hay descarga offline. El servicio se da "tal cual", sin garantías, y puede cambiar o cerrar sin aviso.
- **Atribución obligatoria:** los datos son de OpenStreetMap ([ODbL](https://www.openstreetmap.org/copyright)) y el esquema de OpenMapTiles ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)); el estilo Liberty es un fork de OSM Bright/Liberty (BSD 3-Clause el código, CC BY 4.0 el diseño). Por eso el mapa muestra siempre `OpenFreeMap © OpenMapTiles Data from OpenStreetMap`. No quitarla.
- **Dependencias:** `flutter_map`, `vector_map_tiles` y `latlong2` (licencias permisivas); sus avisos salen en la pantalla de licencias de Flutter.
- **Tiles que no cambian:** si se cambia de proveedor hay que revisar sus términos y su atribución.
