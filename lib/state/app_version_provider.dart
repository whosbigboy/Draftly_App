import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

final appVersionProvider = FutureProvider<String>((ref) async {
  try {
    final packageInfo = await PackageInfo.fromPlatform();
    return packageInfo.version;
  } on Object catch (error, stackTrace) {
    developer.log(
      'Could not read app version from package metadata.',
      error: error,
      stackTrace: stackTrace,
    );
    rethrow;
  }
});
