import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

/// What we learn from a PDF before uploading it: its page count and small
/// pictures of the first pages, to choose the cover from.
class PdfInfo {
  const PdfInfo({required this.pages, required this.thumbs, required this.suggestedCover});
  final int pages;

  /// PNG pictures of the first pages (about 300 px wide).
  final List<Uint8List> thumbs;

  /// Index in [thumbs] of the first page that is not (nearly) blank.
  final int suggestedCover;

  Uint8List? get coverPng => thumbs.isEmpty ? null : thumbs[suggestedCover];
}

/// Read a PDF: count pages and render the first [maxThumbs] pages small.
/// Scans often start with a blank or library-stamp page, so the suggested
/// cover is the first page with real ink on it.
Future<PdfInfo> readPdf(Uint8List bytes, String name, {int maxThumbs = 6}) async {
  await pdfrxFlutterInitialize();
  final doc = await PdfDocument.openData(bytes, sourceName: name);
  try {
    final thumbs = <Uint8List>[];
    final inks = <double>[];
    for (final page in doc.pages.take(maxThumbs)) {
      const w = 300;
      final h = (w * page.height / page.width).round();
      final img = await page.render(
        fullWidth: w.toDouble(),
        fullHeight: h.toDouble(),
        width: w,
        height: h,
        backgroundColor: 0xffffffff,
      );
      if (img == null) continue;
      final ink = inkAmount(img.pixels);
      final uiImage = await img.createImage();
      final png = await uiImage.toByteData(format: ui.ImageByteFormat.png);
      img.dispose();
      uiImage.dispose();
      if (png != null) {
        thumbs.add(png.buffer.asUint8List());
        inks.add(ink);
      }
    }
    var pick = inks.indexWhere((v) => v > 0.02);
    if (pick < 0) pick = 0;
    return PdfInfo(
      pages: doc.pages.length,
      thumbs: thumbs,
      suggestedCover: thumbs.isEmpty ? 0 : pick.clamp(0, thumbs.length - 1),
    );
  } finally {
    await doc.dispose();
  }
}

/// Share of dark pixels in an RGBA/BGRA buffer (0 = blank page).
double inkAmount(Uint8List px) {
  var dark = 0, n = 0;
  for (var i = 0; i + 2 < px.length; i += 16) {
    final lum = (px[i] + px[i + 1] + px[i + 2]) / 3;
    if (lum < 160) dark++;
    n++;
  }
  return n == 0 ? 0 : dark / n;
}
