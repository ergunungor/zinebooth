import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zine/core/data/issue_library.dart';
import 'package:zine/core/data/issue_store.dart';

/// Geçici klasörde açılmış, hazır bir kütüphane. Klasör test sonunda silinir.
Future<IssueLibrary> openTestLibrary({
  Duration saveDelay = const Duration(milliseconds: 10),
}) async {
  final temp = await Directory.systemTemp.createTemp('library_test');
  addTearDown(() => temp.delete(recursive: true));
  final library = IssueLibrary(
    openStore: () async => IssueStore(Directory('${temp.path}/issues')),
    saveDelay: saveDelay,
  );
  await library.init();
  return library;
}
