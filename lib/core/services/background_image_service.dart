import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

/// 통화 화면 배경 사진을 고르고 앱 안에 보관한다.
///
/// 갤러리에서 고른 파일의 경로는 임시라 앱을 다시 켜면 사라질 수 있다.
/// 그래서 앱 문서 폴더로 복사해 두고 그 경로를 저장한다. 파일 이름에 시각을
/// 붙이는 이유: 같은 이름으로 덮어쓰면 이미지 캐시가 옛 사진을 계속 보여준다.
class BackgroundImageService {
  BackgroundImageService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  static const _prefix = 'call_background_';

  /// 사진을 고르게 하고, 보관한 경로를 돌려준다. 고르지 않으면 null.
  Future<String?> pickAndStore() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      // 폰 화면보다 큰 사진은 메모리만 먹는다.
      maxWidth: 1600,
      maxHeight: 3200,
      imageQuality: 90,
    );
    if (picked == null) return null;
    // 웹에는 파일 시스템이 없다 — 고른 사진의 blob 주소를 그대로 쓴다
    // (새로고침하면 사라지고, 그때는 그라데이션으로 돌아간다).
    if (kIsWeb) return picked.path;

    final dir = await getApplicationDocumentsDirectory();
    await _deleteOld(dir);
    final ext = picked.path.contains('.')
        ? picked.path.substring(picked.path.lastIndexOf('.'))
        : '.jpg';
    final target = File(
      '${dir.path}/$_prefix${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await File(picked.path).copy(target.path);
    return target.path;
  }

  /// 보관해 둔 배경 사진을 지운다.
  Future<void> clear() async {
    if (kIsWeb) return;
    await _deleteOld(await getApplicationDocumentsDirectory());
  }

  Future<void> _deleteOld(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final entity in dir.list()) {
      final name = entity.uri.pathSegments.last;
      if (entity is File && name.startsWith(_prefix)) {
        await entity.delete();
      }
    }
  }
}

final backgroundImageServiceProvider = Provider<BackgroundImageService>(
  (ref) => BackgroundImageService(),
);

/// 저장된 경로 → 화면에 그릴 이미지.
ImageProvider imageProviderForPath(String path) =>
    kIsWeb ? NetworkImage(path) : FileImage(File(path));
