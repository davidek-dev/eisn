import 'dart:convert';
import 'dart:typed_data';

/// The kinds of geometry in a vector tile.
enum TileShape { point, line, area }

/// One thing on a map tile. Coordinates are x, y pairs in tile units: 0 to
/// 1 across the tile, y pointing south, a little beyond at the edges.
final class TileFeature {
  const TileFeature(this.shape, this.parts, this.tags);

  final TileShape shape;
  final List<Float32List> parts;
  final Map<String, Object> tags;
}

/// Reads the layers [wanted] of a Mapbox vector tile (version 2). Only what
/// the city needs: no groups, no unknown geometry. Throws a
/// [FormatException] when the data is not a tile.
Map<String, List<TileFeature>> readVectorTile(
  Uint8List bytes,
  Set<String> wanted,
) {
  final layers = <String, List<TileFeature>>{};
  final tile = _Reader(bytes, 0, bytes.length);
  while (tile.more) {
    final (field, wire) = tile.key();
    if (field == 3 && wire == 2) {
      _readLayer(tile.message(), wanted, layers);
    } else {
      tile.skip(wire);
    }
  }
  return layers;
}

void _readLayer(
  _Reader r,
  Set<String> wanted,
  Map<String, List<TileFeature>> out,
) {
  String? name;
  var extent = 4096;
  final keys = <String>[];
  final values = <Object>[];
  final features = <_Reader>[];
  while (r.more) {
    final (field, wire) = r.key();
    switch (field) {
      case 1 when wire == 2:
        name = r.text();
        if (!wanted.contains(name)) return;
      case 2 when wire == 2:
        features.add(r.message());
      case 3 when wire == 2:
        keys.add(r.text());
      case 4 when wire == 2:
        values.add(_readValue(r.message()));
      case 5 when wire == 0:
        extent = r.varint();
      default:
        r.skip(wire);
    }
  }
  if (name == null || extent <= 0) return;
  final list = out.putIfAbsent(name, () => []);
  for (final f in features) {
    final feature = _readFeature(f, keys, values, extent);
    if (feature != null) list.add(feature);
  }
}

Object _readValue(_Reader r) {
  Object value = '';
  while (r.more) {
    final (field, wire) = r.key();
    value = switch ((field, wire)) {
      (1, 2) => r.text(),
      (2, 5) => r.float32(),
      (3, 1) => r.float64(),
      (4 || 5, 0) => r.varint(),
      (6, 0) => _zigzag(r.varint()),
      (7, 0) => r.varint() != 0,
      _ => throw const FormatException('tile value'),
    };
  }
  return value;
}

TileFeature? _readFeature(
  _Reader r,
  List<String> keys,
  List<Object> values,
  int extent,
) {
  var type = 0;
  final tags = <String, Object>{};
  var parts = const <Float32List>[];
  while (r.more) {
    final (field, wire) = r.key();
    switch (field) {
      case 2 when wire == 2:
        final m = r.message();
        while (m.more) {
          final key = m.varint();
          final value = m.varint();
          if (key < keys.length && value < values.length) {
            tags[keys[key]] = values[value];
          }
        }
      case 3 when wire == 0:
        type = r.varint();
      case 4 when wire == 2:
        parts = _readGeometry(r.message(), extent);
      default:
        r.skip(wire);
    }
  }
  if (type < 1 || type > 3) return null;
  return TileFeature(TileShape.values[type - 1], parts, tags);
}

List<Float32List> _readGeometry(_Reader r, int extent) {
  final parts = <Float32List>[];
  var line = <double>[];
  var x = 0, y = 0;
  void end() {
    if (line.isNotEmpty) parts.add(Float32List.fromList(line));
    line = [];
  }

  while (r.more) {
    final command = r.varint();
    final count = command >> 3;
    switch (command & 7) {
      case 1 || 2:
        for (var i = 0; i < count; i++) {
          if (command & 7 == 1) end();
          x += _zigzag(r.varint());
          y += _zigzag(r.varint());
          line
            ..add(x / extent)
            ..add(y / extent);
        }
      case 7:
        break; // Closing a ring adds no point.
      default:
        throw const FormatException('tile geometry');
    }
  }
  end();
  return parts;
}

int _zigzag(int n) => (n >> 1) ^ -(n & 1);

/// Reads protocol buffer fields from a part of [_bytes].
final class _Reader {
  _Reader(this._bytes, this._at, this._end);

  final Uint8List _bytes;
  int _at;
  final int _end;

  bool get more => _at < _end;

  int varint() {
    var result = 0;
    for (var shift = 0; shift < 64; shift += 7) {
      if (_at >= _end) throw const FormatException('tile ends early');
      final byte = _bytes[_at++];
      result |= (byte & 0x7f) << shift;
      if (byte < 0x80) return result;
    }
    throw const FormatException('tile number');
  }

  (int, int) key() {
    final k = varint();
    return (k >> 3, k & 7);
  }

  int _take(int length) {
    final from = _at;
    if (length < 0 || from + length > _end) {
      throw const FormatException('tile ends early');
    }
    _at += length;
    return from;
  }

  _Reader message() {
    final length = varint();
    final from = _take(length);
    return _Reader(_bytes, from, from + length);
  }

  String text() {
    final length = varint();
    final from = _take(length);
    return utf8.decode(
      Uint8List.sublistView(_bytes, from, from + length),
      allowMalformed: true,
    );
  }

  double float32() => ByteData.sublistView(
    _bytes,
  ).getFloat32(_take(4), Endian.little);

  double float64() => ByteData.sublistView(
    _bytes,
  ).getFloat64(_take(8), Endian.little);

  void skip(int wire) {
    switch (wire) {
      case 0:
        varint();
      case 1:
        _take(8);
      case 2:
        message();
      case 5:
        _take(4);
      default:
        throw const FormatException('tile field');
    }
  }
}
