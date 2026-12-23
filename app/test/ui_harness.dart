import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloudfiles/core_models/models.dart';
import 'package:cloudfiles/db/database.dart';
import 'package:cloudfiles/main.dart';
import 'package:cloudfiles/telegram_gateway/local_gateway.dart';
import 'package:cloudfiles/vault/local_metadata_gateway.dart';
import 'package:cloudfiles/vault/recovery_phrase.dart';
import 'package:cloudfiles/vault/secret_store.dart';
import 'package:cloudfiles/vault/vault_service.dart';

class UiApp {
  const UiApp({
    required this.db,
    required this.session,
    required this.service,
    required this.gateway,
  });

  final CloudFilesDatabase db;
  final VaultSession session;
  final VaultService service;
  final LocalGateway gateway;
}

/// Boots the real shell over an in-memory database and a local gateway.
Future<UiApp> startUi(
  WidgetTester tester, {
  HybridClock Function()? clock,
  double width = 600,
  double height = 1600,
  TelegramCredentialStore? telegramCredentialStore,
  List<Override> overrides = const [],
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final root = Directory.systemTemp.createTempSync('cloudfiles-ui-');
  addTearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });
  final store = InMemorySecretStore();
  final key = generateMasterKey(random: Random(11));
  await store.writeMasterKey(key);
  final session = VaultSession.fromMasterKey(key);
  final db = CloudFilesDatabase.memory();
  addTearDown(db.close);
  final gateway = await LocalGateway.open(root);
  final metadata = LocalMetadataGateway(root);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        secretStoreProvider.overrideWithValue(store),
        databaseProvider.overrideWithValue(db),
        vaultSessionProvider.overrideWith((ref) => session),
        telegramCredentialStoreProvider.overrideWithValue(
          telegramCredentialStore ?? InMemoryTelegramCredentialStore(),
        ),
        telegramGatewayProvider.overrideWithValue(gateway),
        metadataGatewayProvider.overrideWithValue(metadata),
        appDirectoryProvider.overrideWithValue(root),
        if (clock != null) deviceClockProvider.overrideWithValue(clock),
        ...overrides,
      ],
      child: const CloudFilesApp(),
    ),
  );
  await tester.pumpAndSettle();
  final container = ProviderScope.containerOf(
    tester.element(find.byType(CloudFilesApp)),
    listen: false,
  );
  return UiApp(
    db: db,
    session: session,
    service: container.read(vaultServiceProvider),
    gateway: gateway,
  );
}

Future<void> stopUi(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(seconds: 1));
}
