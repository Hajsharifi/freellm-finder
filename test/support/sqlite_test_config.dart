import 'dart:ffi';
import 'dart:io';

import 'package:sqlite3/open.dart';

/// Makes the system SQLite library discoverable in plain `flutter test` runs.
///
/// Flutter apps get SQLite from `sqlite3_flutter_libs`, but unit tests on Linux
/// load the system library directly. Some distributions only ship the versioned
/// `libsqlite3.so.0` without the `libsqlite3.so` development symlink, so point
/// the loader at the versioned file when it is present.
void configureSqliteForTests() {
  if (!Platform.isLinux) return;
  try {
    final library = DynamicLibrary.open('libsqlite3.so.0');
    open.overrideFor(OperatingSystem.linux, () => library);
  } catch (_) {
    // Fall back to the default loader.
  }
}
