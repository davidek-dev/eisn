import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../domain/city_map.dart';

/// Where map tiles come from.
abstract interface class MapTiles {
  /// The tile [id] in the OpenMapTiles schema. Empty where there is nothing
  /// on the map. Throws when it cannot be loaded.
  Future<Uint8List> load(TileId id);
}

/// Tiles of OpenFreeMap, free and without a key (ADR 0007).
///
/// The server learns which tiles of about 1.5 km are asked for, and nothing
/// else: no route, no account, no cookies. Loaded tiles stay in the cache
/// folder of the app for a month. Which tiles are loaded is location data:
/// never log it.
class OpenFreeMapTiles implements MapTiles {
  OpenFreeMapTiles({Directory? cache})
    : _cache =
          cache ?? Directory('${Directory.systemTemp.path}/eisn_map_tiles');

  static final Uri _index = Uri.parse('https://tiles.openfreemap.org/planet');
  static const _keep = Duration(days: 30);
  static const _patience = Duration(seconds: 20);
  static const _most = 6 * 1024 * 1024;

  final Directory _cache;
  Future<String>? _template;

  @override
  Future<Uint8List> load(TileId id) async {
    final file = File('${_cache.path}/${id.z}_${id.x}_${id.y}.pbf');
    try {
      final age = DateTime.now().difference(file.lastModifiedSync());
      if (age < _keep) return await file.readAsBytes();
    } on FileSystemException {
      // Not there yet.
    }
    final template = await (_template ??= _findTemplate());
    final Uint8List bytes;
    try {
      bytes = await _get(
        Uri.parse(
          template
              .replaceFirst('{z}', '${id.z}')
              .replaceFirst('{x}', '${id.x}')
              .replaceFirst('{y}', '${id.y}'),
        ),
        emptyWhenMissing: true,
      );
    } on Object {
      // The address changes with every new version of the map.
      _template = null;
      rethrow;
    }
    try {
      await _cache.create(recursive: true);
      await file.writeAsBytes(bytes);
    } on FileSystemException {
      // A full disk only means loading again next time.
    }
    return bytes;
  }

  Future<String> _findTemplate() async {
    try {
      final json = jsonDecode(utf8.decode(await _get(_index)));
      if (json case {'tiles': [final String url, ...]}
          when Uri.parse(url).host == _index.host && url.startsWith('https:')) {
        return url;
      }
      throw const FormatException('map index');
    } on Object {
      _template = null;
      rethrow;
    }
  }

  Future<Uint8List> _get(Uri uri, {bool emptyWhenMissing = false}) async {
    final client = HttpClient()
      ..connectionTimeout = _patience
      ..userAgent = 'eisn. (github.com/davidek-dev/eisn)';
    try {
      return await () async {
        final response = await (await client.getUrl(uri)).close();
        if (emptyWhenMissing &&
            (response.statusCode == HttpStatus.notFound ||
                response.statusCode == HttpStatus.noContent)) {
          return Uint8List(0);
        }
        if (response.statusCode != HttpStatus.ok) {
          throw HttpException('map: ${response.statusCode}');
        }
        final bytes = BytesBuilder(copy: false);
        await for (final part in response) {
          bytes.add(part);
          if (bytes.length > _most) throw const HttpException('map: too big');
        }
        return bytes.takeBytes();
      }().timeout(_patience);
    } finally {
      client.close(force: true);
    }
  }
}
