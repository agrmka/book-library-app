import 'dart:io';

import 'package:pdfrx/pdfrx.dart';

/// Books opened from the internet are cached so re-opening is instant.
/// We cap the cache so large scans don't fill the reader's phone.
const maxCacheBytes = 500 * 1024 * 1024;

Future<Directory?> _cacheDir() async {
  await pdfrxFlutterInitialize();
  final base = Pdfrx.cacheDirectoryPath;
  if (base == null) return null;
  final dir = Directory('$base/pdfrx.cache');
  return await dir.exists() ? dir : null;
}

/// Delete the oldest cached books until the cache is under [maxBytes].
Future<void> trimBookCache({int maxBytes = maxCacheBytes}) async {
  try {
    final dir = await _cacheDir();
    if (dir == null) return;
    final files = <File>[];
    await for (final e in dir.list(recursive: true)) {
      if (e is File) files.add(e);
    }
    final stats = {for (final f in files) f: await f.stat()};
    var total = stats.values.fold<int>(0, (a, s) => a + s.size);
    if (total <= maxBytes) return;
    files.sort((a, b) => stats[a]!.accessed.compareTo(stats[b]!.accessed));
    for (final f in files) {
      if (total <= maxBytes) break;
      total -= stats[f]!.size;
      await f.delete();
    }
  } catch (_) {
    // Cache trimming must never stop the app from starting.
  }
}

Future<void> clearBookCache() async {
  try {
    final dir = await _cacheDir();
    if (dir != null) await dir.delete(recursive: true);
  } catch (_) {}
}
