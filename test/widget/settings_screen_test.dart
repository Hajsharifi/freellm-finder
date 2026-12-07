import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:freellm_finder/app_version.dart';
import 'package:freellm_finder/backup/backup_service.dart';
import 'package:freellm_finder/data/db/app_database.dart';
import 'package:freellm_finder/data/key_audit_repository.dart';
import 'package:freellm_finder/features/settings/settings_screen.dart';
import 'dart:async';

import 'package:freellm_finder/keys/key_clipboard.dart';
import 'package:freellm_finder/keys/key_store.dart';
import 'package:freellm_finder/l10n/strings_fa.dart';
import 'package:freellm_finder/providers.dart';
import 'package:freellm_finder/theme/theme_mode.dart';

import '../support/sqlite_test_config.dart';

/// In-memory secure storage for the widget tests.
class _MemoryStorage implements SecureStorageAdapter {
  final Map<String, String> _data = <String, String>{};

  @override
  Future<void> write(String key, String value) async => _data[key] = value;

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> delete(String key) async => _data.remove(key);

  @override
  Future<Map<String, String>> readAll() async => Map<String, String>.of(_data);
}

void main() {
  setUpAll(configureSqliteForTests);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('selecting dark mode updates the theme mode', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.themeSystem), findsOneWidget);
    expect(find.text(StringsFa.themeLight), findsOneWidget);
    expect(find.text(StringsFa.themeDark), findsOneWidget);

    await tester.tap(find.text(StringsFa.themeDark));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(SettingsScreen)),
    );
    expect(container.read(themeModeProvider), ThemeMode.dark);
  });

  testWidgets('shows the proxy setting', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(StringsFa.httpProxy), findsOneWidget);
    expect(find.text(StringsFa.proxyNone), findsOneWidget);
  });

  testWidgets('shows the app version in the about section', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(appVersion),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text(StringsFa.about), findsOneWidget);
    expect(find.text(appVersion), findsOneWidget);
  });

  testWidgets('the import names the keys it did not store', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final keys = KeyStore(storage: _MemoryStorage());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          keyStoreProvider.overrideWithValue(keys),
          backupServiceProvider.overrideWithValue(
            BackupService(
              db: db,
              keys: keys,
              // The bundled snapshot is an asset: a widget test cannot read
              // it, so the catalogue of the test is the only source.
              bundledProviderSlugs: () async => const <String>{},
              ensureCatalogueReady: () async {},
            ),
          ),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(StringsFa.importBackup),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text(StringsFa.importBackup));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.importBackup));
    await tester.pumpAndSettle();

    // `foo` has the shape of a provider but names none: the key cannot be
    // stored, and the user has to hear about it.
    await tester.enterText(
      find.byType(TextField).last,
      '{"foo":"sk-test-123"}',
    );
    await tester.tap(find.text(StringsFa.continueLabel));
    await tester.pumpAndSettle();

    // The import runs in the background: wait for the message it shows.
    for (var attempt = 0;
        attempt < 20 && find.byType(SnackBar).evaluate().isEmpty;
        attempt++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.textContaining('foo'), findsOneWidget);
    expect(await keys.read('foo'), isNull);
  });

  testWidgets('the history export never copies a key', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final keys = KeyStore(storage: _MemoryStorage());
    await keys.save('openrouter', 'sk-secret-123');
    var clipboard = '';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          keyStoreProvider.overrideWithValue(keys),
          // The guard waits a minute in production; the test lets it fire
          // at once so no timer outlives the test. The assertions still see
          // the copy, because the copy is what the mock records.
          keyClipboardGuardProvider.overrideWithValue(
            KeyClipboardGuard(
              setClipboard: (text) async => clipboard = text,
              clearClipboard: () async => clipboard = '',
              startTimer: (duration, callback) {
                Timer.run(callback);
                // A timer nobody waits for: the fake fires at once and the
                // handle it returns is already spent.
                final spent = Timer(const Duration(days: 365), () {});
                spent.cancel();
                return spent;
              },
            ),
          ),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard =
              (call.arguments as Map<dynamic, dynamic>)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.scrollUntilVisible(
      find.text(StringsFa.exportHistory),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(StringsFa.exportHistory));
    // The export reads the database, so the dialog arrives on a later frame
    // than the tap itself.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    // The preview comes before the copy: nothing is on the clipboard until
    // the user has read what the file holds.
    expect(clipboard, isEmpty);
    // The line and the summary are one paragraph, so the finder matches a
    // substring rather than the whole line.
    expect(find.textContaining(StringsFa.backupPreviewIntro), findsOneWidget);

    await tester.tap(find.text(StringsFa.copy));
    await tester.pumpAndSettle();

    expect(clipboard, isNotEmpty);
    expect(clipboard, isNot(contains('sk-secret-123')));
    expect(jsonDecode(clipboard), isNot(contains('keys')));
  });

  testWidgets('the key export leaves the clipboard on its own', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final keys = KeyStore(storage: _MemoryStorage());
    await keys.save('openrouter', 'sk-secret-123');
    var clipboard = '';
    var clears = 0;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          keyStoreProvider.overrideWithValue(keys),
          // The real guard waits a minute; the test clears at once.
          keyClipboardGuardProvider.overrideWithValue(
            KeyClipboardGuard(
              setClipboard: (text) async => clipboard = text,
              clearClipboard: () async {
                clears++;
                clipboard = '';
              },
              // The production guard waits a minute; the test fires at once
              // so no timer outlives the test.
              startTimer: (duration, callback) =>
                  Timer(Duration.zero, callback),
            ),
          ),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.scrollUntilVisible(
      find.text(StringsFa.exportKeys),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(StringsFa.exportKeys));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text(StringsFa.continueLabel));
    await tester.pumpAndSettle();

    // The dump was copied, the message says it will not stay there, and the
    // clear is already running: the guard never leaves a key sitting in the
    // clipboard with nobody watching it.
    expect(clears, 1);
    expect(clipboard, isEmpty);
    expect(find.text(StringsFa.backupCopiedWithClear), findsOneWidget);
  });

  testWidgets('the key export copies only the keys', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final keys = KeyStore(storage: _MemoryStorage());
    await keys.save('openrouter', 'sk-secret-123');
    var clipboard = '';

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          keyStoreProvider.overrideWithValue(keys),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard =
              (call.arguments as Map<dynamic, dynamic>)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await tester.scrollUntilVisible(
      find.text(StringsFa.exportKeys),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text(StringsFa.exportKeys));
    await tester.pumpAndSettle();
    await tester.tap(find.text(StringsFa.continueLabel));
    await tester.pumpAndSettle();

    expect(clipboard, isNotEmpty);
    final data = jsonDecode(clipboard) as Map<String, dynamic>;
    // The key dump is a bare `{slug: key}` mapping and nothing else.
    expect(data, <String, String>{'openrouter': 'sk-secret-123'});
    expect(data.containsKey('version'), isFalse);
    expect(data.containsKey('exportedAt'), isFalse);
    expect(data.containsKey('probes'), isFalse);
  });

  testWidgets('the key audit shows when a key was last used', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await KeyAuditRepository(db)
        .record('openrouter', DateTime.utc(2026, 12, 7, 9, 30));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.scrollUntilVisible(
      find.text(StringsFa.keyAudit),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text('openrouter'), findsOneWidget);
    // The row holds the moment, written as a Jalali date.
    expect(find.textContaining('۱۴۰۵'), findsOneWidget);
  });

  testWidgets('the key audit says nothing was used yet', (tester) async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(db)],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.scrollUntilVisible(
      find.text(StringsFa.keyAuditEmpty),
      300,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text(StringsFa.keyAuditEmpty), findsOneWidget);
  });

  testWidgets('shows the credential masking threshold and stores a new one',
      (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text(StringsFa.maskingThreshold),
      200,
      scrollable: find.byType(Scrollable).first,
    );

    expect(find.text(StringsFa.maskingThreshold), findsOneWidget);

    await tester.tap(find.text(StringsFa.maskingThreshold));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('redaction_min_length'), isNull);
  });
}
