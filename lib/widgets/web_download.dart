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

// =========================================================
// SHARE AN IMAGE + CAPTION (phone share sheet)
// =========================================================
//
// Uses the browser's Web Share API, so on a phone the
// student can pick WhatsApp, Instagram, TikTok, Telegram...
// and the badge picture + caption are sent together.
//
// Returns:
//   'shared'      -> the share sheet was used
//   'cancelled'   -> the student closed the share sheet
//   'unsupported' -> this browser cannot share files
//                    (most laptops) -> download instead
// =========================================================

Future<String> shareImageWithText(
  Uint8List bytes, {
  required String fileName,
  required String text,
  String title = '',
}) async {
  try {
    final web.File file =
        web.File(
      <JSAny>[
        bytes.toJS,
      ].toJS,
      fileName,
      web.FilePropertyBag(
        type: 'image/png',
      ),
    );

    final web.ShareData data =
        web.ShareData(
      title: title,
      text: text,
      files: <web.File>[
        file,
      ].toJS,
    );

    final web.Navigator navigator =
        web.window.navigator;

    if (!navigator.canShare(data)) {
      return 'unsupported';
    }

    await navigator.share(data).toDart;

    return 'shared';
  } catch (error) {
    if (error.toString().contains('AbortError')) {
      return 'cancelled';
    }

    return 'unsupported';
  }
}
