import 'dart:io';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Hands a finished picture to other apps.
abstract interface class PictureShare {
  Future<void> share(Uint8List png);
}

/// Uses the share sheet of the phone. The picture lies in the cache folder
/// and is replaced by the next one. It carries no place and no time.
class DevicePictureShare implements PictureShare {
  const DevicePictureShare();

  @override
  Future<void> share(Uint8List png) async {
    final file = File('${Directory.systemTemp.path}/eisn-run.png');
    await file.writeAsBytes(png);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(file.path, mimeType: 'image/png')]),
    );
  }
}
