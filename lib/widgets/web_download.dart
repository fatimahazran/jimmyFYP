import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

// =========================================================
// DOWNLOAD A FILE IN THE BROWSER (Flutter Web only)
// =========================================================
//
// Used to download the achievement card as a PNG image
// (lib/widgets/achievement_widgets.dart).
//
// Needs the "web" package. Run once in the terminal:
//   flutter pub add web
// =========================================================

void downloadBytes(
  Uint8List bytes, {
  required String fileName,
  String mimeType = 'image/png',
}) {
  final web.Blob blob =
      web.Blob(
    <JSAny>[
      bytes.toJS,
    ].toJS,
    web.BlobPropertyBag(
      type: mimeType,
    ),
  );

  final String url =
      web.URL.createObjectURL(
    blob,
  );

  final web.HTMLAnchorElement anchor =
      web.HTMLAnchorElement()
        ..href = url
        ..download = fileName;

  web.document.body?.appendChild(
    anchor,
  );

  anchor.click();

  anchor.remove();

  web.URL.revokeObjectURL(
    url,
  );
}