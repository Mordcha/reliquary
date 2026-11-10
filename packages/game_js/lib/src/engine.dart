import 'dart:convert';

import 'package:reliquary_game/game.dart';

import 'json_util.dart';
import 'rng.dart';
import 'vault_json.dart';

/// HUD-facing session. Delegates combat, shards, timer, and lore to
/// [SortieSession]. This class adds an undo stack, a wallet, and JSON.
class ReliquaryRules {
  ReliquaryRules({
    this.seed = 1,
    DateTime? clock,
    List<LoreCandidate>? lorePool,
  }) : _clock = _freeze(clock ?? DateTime.utc(2026, 11, 9)),
       _pool = List<LoreCandidate>.from(lorePool ?? const <LoreCandidate>[]) {
    _rng = ParkMillerRng(seed);
    _sink = _EngineSink(this);
  }

  factory ReliquaryRules.fromJson(String source) {
    final options = decodeObject(source);
    final seed = optionalInt(options, 'seed') ?? 1;
    final clockRaw = options['clock'];
    final clock = clockRaw is String ? DateTime.parse(clockRaw) : null;
    return ReliquaryRules(
      seed: seed,
      clock: clock,
      lorePool: parsePool(options['pool']),
    );
  }

  final int seed;
  final DateTime _clock;
  List<LoreCandidate> _pool;
  late ParkMillerRng _rng;
  late final _EngineSink _sink;

  final List<LoreRecord> discovered = <LoreRecord>[];
  final List<CombatSnapshot> _undo = <CombatSnapshot>[];

  SettingsJson settings = SettingsJson.defaults;
  int walletShards = 0;
  SortieSession? _session;
  Map<String, Object?>? _lastEvent;
  String? _saveDocument;

  /// Restart the sortie. Wallet and discovered lore stay.
  ///
  /// The lore RNG restarts from [seed], so the same seed replays the same drops.
  void startSortie({
    required String mode,
    bool hardcore = false,
    int? vaultLength,
    int? cachedOverdue,
    int? chamberSize,
    int? questionSeconds,
    int? answerSeconds,
    bool? timerEnabled,
    String? runId,
    List<LoreCandidate>? lorePool,
  }) {
    final parsedMode = parseModeStrict(mode);
    final parsedVault = parseVaultStrict(vaultLength ?? 50);
    var next = settings;
    if (questionSeconds != null) {
      next = next.copyWith(questionSeconds: questionSeconds);
    }
    if (answerSeconds != null) {
      next = next.copyWith(answerSeconds: answerSeconds);
    }
    settings = next.copyWith(
      hardcore: hardcore,
      lastMode: parsedMode.name,
      lastVaultLength: parsedVault.cards,
    );
    if (lorePool != null) {
      _pool = List<LoreCandidate>.from(lorePool);
    }
    _undo.clear();
    _rng = ParkMillerRng(seed);
    _session = SortieSession(
      mode: parsedMode,
      hardcore: hardcore,
      chamberSize: chamberSize,
      vaultLength: parsedVault,
      cachedOverdue: cachedOverdue ?? 0,
      loreRng: LoreDropRng(nextDouble: () => _rng.nextDouble()),
      loreSink: _sink,
      runId: runId ?? 'run',
      clock: () => _clock,
    );
    final session = _session!;
    session.timer.questionLimit = Duration(seconds: settings.questionSeconds);
    session.timer.answerLimit = Duration(seconds: settings.answerSeconds);
    session.timer.enabled = timerEnabled ?? true;
    _setEvent(op: 'start');
  }

  void onQuestionShown() {
    _require().beginCard();
    _setEvent(op: 'question');
  }

  void onAnswerShown() {
    _require().revealAnswer(fromTimeout: false);
    _setEvent(op: 'answer');
  }

  /// Anki ease 1–4, or the names again/hard/good/easy.
  ///
  /// Pushes an undo snapshot first, matching the review controller.
  void onRate(Object? easeRaw) {
    final session = _require();
    final ease = parseEase(easeRaw);
    _undo.add(session.snapshot());
    final owned = <String>{for (final row in discovered) row.id};
    final pool = <LoreCandidate>[
      for (final candidate in _pool)
        if (!owned.contains(candidate.id)) candidate,
    ];
    final outcome = session.rate(ease, lorePool: pool);
    walletShards += outcome.shardsGained;
    _setEvent(
      op: 'rate',
      ease: ease.name,
      ankiEase: ease.ankiEase,
      shardsGained: outcome.shardsGained,
      chamberCleared: outcome.chamberCleared,
      siegeChipped: outcome.siegeChipped,
      vaultComplete: outcome.vaultComplete,
      lore: outcome.lore,
    );
  }

  /// Rolls combat back one rating. Empty stack is a no-op (`applied: false`).
  ///
  /// [CombatSnapshot] restores the timer phase and does not restore elapsed.
  /// A lore grant from the undone rating is revoked.
  void onUndo() {
    final session = _require();
    if (_undo.isEmpty) {
      _setEvent(op: 'undo', applied: false);
      return;
    }
    final snap = _undo.removeLast();
    final shardDelta = session.shards - snap.shards;
    session.restore(snap);
    walletShards -= shardDelta;
    _setEvent(op: 'undo', applied: true);
  }

  /// HP loss and, in hardcore, the auto-Again flag. Does not rate the card.
  void onTimeout() {
    final outcome = _require().onTimeout();
    _setEvent(
      op: 'timeout',
      answerShown: outcome.answerShown,
      hardcoreAutoAgain: outcome.hardcoreAutoAgain,
    );
  }

  void onPause() {
    _require().timer.pause();
    _setEvent(op: 'pause');
  }

  void onResume() {
    _require().timer.resume();
    _setEvent(op: 'resume');
  }

  /// Advance the review timer by [milliseconds]. True when this tick hits the limit.
  ///
  /// Does not apply the timeout. The HUD calls [onTimeout] when this returns true.
  bool tick(int milliseconds) {
    final fired = _require().timer.tick(Duration(milliseconds: milliseconds));
    _setEvent(op: 'tick', timerFired: fired);
    return fired;
  }

  void finalizeVault() {
    _require().finalizeVaultIfNeeded();
    _setEvent(op: 'finalize');
  }

  Map<String, Object?> apply(Map<String, Object?> event) {
    final op = event['op'];
    if (op is! String) {
      throw ArgumentError('event.op must be a string');
    }
    switch (op) {
      case 'start':
        final mode = event['mode'];
        if (mode is! String) {
          throw ArgumentError('start.mode must be a string');
        }
        final hardcore = event['hardcore'];
        final timerEnabled = event['timerEnabled'];
        final runId = event['runId'];
        startSortie(
          mode: mode,
          hardcore: hardcore is bool ? hardcore : false,
          vaultLength: optionalInt(event, 'vaultLength'),
          cachedOverdue: optionalInt(event, 'cachedOverdue'),
          chamberSize: optionalInt(event, 'chamberSize'),
          questionSeconds: optionalInt(event, 'questionSeconds'),
          answerSeconds: optionalInt(event, 'answerSeconds'),
          timerEnabled: timerEnabled is bool ? timerEnabled : null,
          runId: runId is String ? runId : null,
          lorePool: event.containsKey('pool') ? parsePool(event['pool']) : null,
        );
      case 'question':
        onQuestionShown();
      case 'answer':
        onAnswerShown();
      case 'rate':
        onRate(event['ease']);
      case 'undo':
        onUndo();
      case 'timeout':
        onTimeout();
      case 'pause':
        onPause();
      case 'resume':
        onResume();
      case 'tick':
        final ms = optionalInt(event, 'ms');
        if (ms == null) throw ArgumentError('tick.ms must be a number');
        tick(ms);
      case 'finalize':
        finalizeVault();
      case 'save':
        save();
        _setEvent(op: 'save');
      case 'load':
        final encoded = event['json'];
        if (encoded is! String) {
          throw ArgumentError('load.json must be a string');
        }
        load(encoded);
      default:
        throw ArgumentError('unknown op "$op"');
    }
    return snapshot();
  }

  Map<String, Object?> applyJson(String eventJson) {
    return apply(decodeObject(eventJson));
  }

  String save() {
    final encoded = VaultDocument(
      walletShards: walletShards,
      lore: List<LoreRecord>.from(discovered),
      settings: settings,
    ).encode();
    _saveDocument = encoded;
    return encoded;
  }

  /// Replaces wallet, lore, and settings. Does not rewind live HP, combo, or
  /// run shards. Timer limits and hardcore are applied to the open sortie.
  void load(String source) {
    final document = VaultDocument.decode(source);
    walletShards = document.walletShards;
    discovered
      ..clear()
      ..addAll(document.lore);
    settings = document.settings;
    final session = _session;
    if (session != null) {
      session.hardcore = settings.hardcore;
      session.timer.questionLimit = Duration(seconds: settings.questionSeconds);
      session.timer.answerLimit = Duration(seconds: settings.answerSeconds);
    }
    _setEvent(op: 'load');
  }

  Map<String, Object?> snapshot() {
    final session = _require();
    final lastEvent = _lastEvent;
    if (lastEvent == null) {
      throw StateError('startSortie before reading a snapshot');
    }
    final timer = session.timer;
    final table = session.loreTable;
    final grade = session.vaultGrade?.letter;
    return <String, Object?>{
      'hp': session.hp,
      'maxHp': session.config.maxHp,
      'combo': session.combo,
      'peakCombo': session.peakCombo,
      'chamberPeakCombo': session.chamberPeakCombo,
      'shards': session.shards,
      'walletShards': walletShards,
      'wiped': session.wiped,
      'lootRarityDropped': session.lootRarityDropped,
      'hardcore': session.hardcore,
      'mode': session.mode.name,
      'modeTitle': sortieModeTitle(session.mode),
      'phase': timer.phase.name,
      'questionSeconds': timer.questionLimit.inSeconds,
      'answerSeconds': timer.answerLimit.inSeconds,
      'timerRemainingMs': timer.remaining.inMilliseconds,
      'timerElapsedMs': timer.elapsed.inMilliseconds,
      'timerLimitMs': timer.limitForPhase.inMilliseconds,
      'timerPaused': timer.paused,
      'timerEnabled': timer.enabled,
      'timedOutThisCard': timer.timedOutThisCard,
      'timerSeconds': _timerSeconds(timer),
      'chamberRemaining': session.chamberRemaining,
      'chamberSize': session.chamberSize,
      'bossHp': session.bossHp,
      'bossMaxHp': session.bossMaxHp,
      'enemyHpRemaining': session.enemyHpRemaining,
      'enemyHpMax': session.enemyHpMax,
      'grade': grade,
      'vaultComplete': session.vaultComplete,
      'vaultTargetMet':
          session.mode == SortieMode.deepVault &&
          session.vaultLength.cards > 0 &&
          session.ratedThisRun >= session.vaultLength.cards,
      'vaultLength': session.vaultLength.cards,
      'cachedOverdue': session.cachedOverdue,
      'lastLoreId': session.lastLoreId,
      'dropsThisSession': session.dropsThisSession,
      'pityMisses': session.pityMisses,
      'loreSessionCap': table.sessionCap(session.peakCombo),
      'loreQualityWeight': table.qualityWeight(session.peakCombo),
      'pendingHardcoreAutoAgain': session.pendingHardcoreAutoAgain,
      'ratedThisRun': session.ratedThisRun,
      'goodPlusEasy': session.goodPlusEasy,
      'timeoutCount': session.timeoutCount,
      'lifetimeSuccessfulRatings': session.lifetimeSuccessfulRatings,
      'firstSiegeChip': session.firstSiegeChip,
      'firstDeepVaultAOrS': session.firstDeepVaultAOrS,
      'dueRatingsSinceRefresh': session.dueCache.ratingsSinceRefresh,
      'runId': session.runId,
      'discoveredLore': [for (final row in discovered) row.toJson()],
      'saveDocument': _saveDocument,
      'lastEvent': lastEvent,
    };
  }

  String snapshotJson() => jsonEncode(snapshot());

  void _setEvent({
    required String op,
    String? ease,
    int? ankiEase,
    int? shardsGained,
    bool? answerShown,
    bool? hardcoreAutoAgain,
    bool? chamberCleared,
    bool? siegeChipped,
    bool? vaultComplete,
    LoreDropResult? lore,
    bool? timerFired,
    bool? applied,
  }) {
    if (op != 'save') _saveDocument = null;
    final session = _require();
    _lastEvent = <String, Object?>{
      'op': op,
      'ease': ease,
      'ankiEase': ankiEase,
      'shardsGained': shardsGained,
      'hp': session.hp,
      'wiped': session.wiped,
      'answerShown': answerShown,
      'hardcoreAutoAgain': hardcoreAutoAgain,
      'chamberCleared': chamberCleared,
      'siegeChipped': siegeChipped,
      'vaultComplete': vaultComplete,
      'grade': session.vaultGrade?.letter,
      'lore': _loreJson(lore),
      'timerFired': timerFired,
      'applied': applied,
    };
  }

  SortieSession _require() {
    final session = _session;
    if (session == null) {
      throw StateError('startSortie before this call');
    }
    return session;
  }
}

Map<String, Object?>? _loreJson(LoreDropResult? lore) {
  if (lore == null) return null;
  return <String, Object?>{
    'hit': lore.hit,
    'id': lore.id,
    'p': lore.p,
    'qualityWeight': lore.qualityWeight,
  };
}

int _timerSeconds(ReviewTimer timer) {
  final ms = timer.remaining.inMilliseconds;
  if (ms <= 0) return 0;
  return (ms / 1000).ceil();
}

DateTime _freeze(DateTime ts) {
  final utc = ts.toUtc();
  return DateTime.utc(
    utc.year,
    utc.month,
    utc.day,
    utc.hour,
    utc.minute,
    utc.second,
    utc.millisecond,
  );
}

class _EngineSink implements LoreDropSink {
  _EngineSink(this.host);

  final ReliquaryRules host;

  @override
  void onLoreDropped(LoreDropGrant grant) {
    host.discovered.add(
      LoreRecord(
        id: grant.id,
        ts: _freeze(grant.ts).toIso8601String(),
        sourceRun: grant.sourceRun,
        streakAtDrop: grant.streakAtDrop,
      ),
    );
  }

  @override
  void onLoreRevoked(String id) {
    for (var i = host.discovered.length - 1; i >= 0; i--) {
      if (host.discovered[i].id == id) {
        host.discovered.removeAt(i);
        return;
      }
    }
  }
}
