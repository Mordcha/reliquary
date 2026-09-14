import 'dart:io';

import 'package:flutter/material.dart';
import 'package:reliquary_anki_bridge/anki_bridge.dart';
import 'package:reliquary_game/game.dart';
import 'package:reliquary_save/save.dart';

import 'archive/archive_screen.dart';
import 'lore/load_catalog.dart';
import 'map/map_screen.dart';
import 'outpost/outpost_screen.dart';
import 'review/review_controller.dart';
import 'review/review_shell.dart';
import 'theme/colors.dart';
import 'vault/save_lore_sink.dart';
import 'vault/vault_controller.dart';

void main() {
  // Default launch is FakeAnki. LiveAnkiReviewBridge only when
  // RELIQUARY_ANKI=live and ANKI_THROW_DECK is set. Missing deck exits 2.
  late final ReliquaryAnkiLaunch launch;
  try {
    launch = ReliquaryAnkiLaunch.fromEnvironment();
  } on MissingThrowawayDeck catch (e) {
    stderr.writeln('Reliquary live Anki: FAIL');
    stderr.writeln(e);
    exit(2);
  }
  runApp(
    ReliquaryApp(
      save: SaveStore(path: defaultSidecarPath()),
      seedDemoLore: true,
      bridge: launch.openBridge(),
      deckName: launch.deckName,
      lockDeckName: launch.live,
    ),
  );
}

enum ReliquarySurface { sortie, outpost, archive, map }

class ReliquaryApp extends StatefulWidget {
  const ReliquaryApp({
    super.key,
    this.bridge,
    this.controller,
    this.save,
    this.catalog,
    this.autoTick = true,
    this.deckName = reliquarySmokeDeckName,
    this.seedDemoLore = true,
    this.lockDeckName = false,
  });

  final AnkiReviewBridge? bridge;
  final ReviewController? controller;
  final SaveStore? save;
  final LoreCatalog? catalog;
  final bool autoTick;
  final String deckName;
  final bool seedDemoLore;

  /// When true (live path), ignore sidecar lastDeck — always [deckName]
  /// from ANKI_THROW_DECK.
  final bool lockDeckName;

  @override
  State<ReliquaryApp> createState() => _ReliquaryAppState();
}

class _ReliquaryAppState extends State<ReliquaryApp> {
  ReviewController? _owned;
  SaveStore? _ownedSave;
  VaultController? _vault;
  LoreCatalog _catalog = LoreCatalog(const []);
  ReliquarySurface _surface = ReliquarySurface.sortie;
  ReliquarySurface _returnTo = ReliquarySurface.sortie;
  Future<void>? _boot;

  ReviewController get controller => widget.controller ?? _owned!;

  SaveStore? get save => widget.save ?? _ownedSave;

  VaultController? get vault => _vault;

  @override
  void initState() {
    super.initState();
    _boot = _bootApp();
  }

  Future<void> _bootApp() async {
    _catalog = widget.catalog ?? await loadBatch01Catalog();
    final store = widget.save ?? SaveStore(path: ':memory:');
    if (widget.save == null) {
      _ownedSave = store;
    }
    if (!store.isOpen) {
      await store.open();
    }
    if (widget.seedDemoLore) {
      store.seedDemoLoreIfEmpty();
    }
    final vault = VaultController(store: store, catalog: _catalog);
    await vault.load();
    _vault = vault;

    if (widget.controller == null) {
      final settings = vault.settings;
      final bridge = widget.bridge ?? FakeAnkiBridge.sample();
      final deck = widget.lockDeckName || settings.lastDeck.isEmpty
          ? widget.deckName
          : settings.lastDeck;
      _owned = ReviewController(
        bridge: bridge,
        deckName: deck,
        save: store,
        lorePool: _catalog.candidates,
        session: SortieSession(
          mode: parseSortieMode(settings.lastMode),
          vaultLength: VaultLength.fromCards(settings.lastVaultLength),
          hardcore: settings.hardcore,
          cachedOverdue: bridge.cachedOverdueEstimate,
          loreSink: SaveLoreSink(
            store,
            onChange: () {
              vault.load();
            },
          ),
        ),
        shield: settings.dailyShieldCharges,
      );
      _owned!.applySettings(settings);
    } else if (widget.controller!.save == null && store.isOpen) {
      // Injected controller (widget tests) keeps its own session.
    }

    if (!controller.started) {
      await controller.start();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _owned?.dispose();
    _vault?.dispose();
    _ownedSave?.close();
    super.dispose();
  }

  void _open(ReliquarySurface next) {
    setState(() {
      _returnTo = _surface;
      _surface = next;
    });
    _vault?.load();
  }

  void _back() {
    setState(() {
      _surface = _returnTo;
      _returnTo = ReliquarySurface.sortie;
    });
    final v = _vault;
    if (v != null) {
      controller.applySettings(v.settings);
    }
  }

  Future<void> _startSortie(SortieLaunch launch) async {
    final v = _vault;
    v?.rememberLaunch(launch);
    final overdue = launch.mode == SortieMode.siege
        ? (launch.cachedOverdue > 0
              ? launch.cachedOverdue
              : controller.cachedOverdueEstimate)
        : launch.cachedOverdue;
    controller.beginSortie(
      SortieLaunch(
        mode: launch.mode,
        vaultLength: launch.vaultLength,
        hardcore: launch.hardcore,
        cachedOverdue: overdue,
      ),
    );
    if (v != null) {
      controller.applySettings(v.settings);
    }
    await controller.start();
    if (!mounted) return;
    setState(() {
      _surface = ReliquarySurface.sortie;
      _returnTo = ReliquarySurface.sortie;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reliquary',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ReliquaryColors.voidBlack,
        colorScheme: const ColorScheme.dark(
          primary: ReliquaryColors.vaultGold,
          surface: ReliquaryColors.charcoal,
          error: ReliquaryColors.danger,
        ),
      ),
      home: FutureBuilder<void>(
        future: _boot,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done || _vault == null) {
            return const Scaffold(
              body: Center(
                child: Text(
                  'Sealing the vault…',
                  style: TextStyle(color: ReliquaryColors.goldDim),
                ),
              ),
            );
          }
          final v = _vault!;
          switch (_surface) {
            case ReliquarySurface.outpost:
              return OutpostScreen(
                key: const Key('outpost-screen'),
                vault: v,
                onBack: _back,
                onOpenArchive: () => _open(ReliquarySurface.archive),
              );
            case ReliquarySurface.archive:
              return ArchiveScreen(
                key: const Key('archive-screen'),
                vault: v,
                onBack: _back,
              );
            case ReliquarySurface.map:
              return MapScreen(
                key: const Key('map-screen'),
                cachedOverdue: controller.cachedOverdueEstimate,
                initialMode: parseSortieMode(v.settings.lastMode),
                initialVaultLength: VaultLength.fromCards(
                  v.settings.lastVaultLength,
                ),
                hardcore: v.settings.hardcore,
                onBack: _back,
                onHardcoreChanged: v.setHardcore,
                onStart: _startSortie,
              );
            case ReliquarySurface.sortie:
              return ReviewShell(
                controller: controller,
                autoTick: widget.autoTick,
                onOpenOutpost: () => _open(ReliquarySurface.outpost),
                onOpenArchive: () => _open(ReliquarySurface.archive),
                onOpenMap: () => _open(ReliquarySurface.map),
              );
          }
        },
      ),
    );
  }
}
