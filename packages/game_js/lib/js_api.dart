import 'dart:convert';
import 'dart:js_interop';

import 'reliquary_rules.dart';

/// `globalThis.ReliquaryRules` after `dart compile js`.
@JSExport()
class ReliquaryRulesModule {
  String get version => reliquaryRulesVersion;

  JSObject create(String optionsJson) {
    return createJSInteropWrapper(
      ReliquaryRulesBinding(ReliquaryRules.fromJson(optionsJson)),
    );
  }
}

/// One sortie engine. Methods the HUD calls by name.
///
/// State-changing calls return the snapshot as a JSON string, except
/// [tick] (whether the timer fired) and [save] (the wallet document).
@JSExport()
class ReliquaryRulesBinding {
  ReliquaryRulesBinding(this._rules);

  final ReliquaryRules _rules;

  String get version => reliquaryRulesVersion;

  String startSortie(String mode, bool hardcore, [String? optionsJson]) {
    final options = optionsJson == null || optionsJson.isEmpty
        ? const <String, Object?>{}
        : decodeObject(optionsJson);
    final timerEnabled = options['timerEnabled'];
    final runId = options['runId'];
    _rules.startSortie(
      mode: mode,
      hardcore: hardcore,
      vaultLength: optionalInt(options, 'vaultLength'),
      cachedOverdue: optionalInt(options, 'cachedOverdue'),
      chamberSize: optionalInt(options, 'chamberSize'),
      questionSeconds: optionalInt(options, 'questionSeconds'),
      answerSeconds: optionalInt(options, 'answerSeconds'),
      timerEnabled: timerEnabled is bool ? timerEnabled : null,
      runId: runId is String ? runId : null,
      lorePool: options.containsKey('pool') ? parsePool(options['pool']) : null,
    );
    return _rules.snapshotJson();
  }

  String onQuestionShown() {
    _rules.onQuestionShown();
    return _rules.snapshotJson();
  }

  String onAnswerShown() {
    _rules.onAnswerShown();
    return _rules.snapshotJson();
  }

  /// Anki ease 1 Again, 2 Hard, 3 Good, 4 Easy.
  String onRate(num ease) {
    _rules.onRate(ease.toInt());
    return _rules.snapshotJson();
  }

  String onUndo() {
    _rules.onUndo();
    return _rules.snapshotJson();
  }

  String onTimeout() {
    _rules.onTimeout();
    return _rules.snapshotJson();
  }

  String onPause() {
    _rules.onPause();
    return _rules.snapshotJson();
  }

  String onResume() {
    _rules.onResume();
    return _rules.snapshotJson();
  }

  /// True when this tick reaches the phase limit. Does not apply the timeout.
  bool tick(num milliseconds) => _rules.tick(milliseconds.toInt());

  String finalizeVault() {
    _rules.finalizeVault();
    return _rules.snapshotJson();
  }

  String snapshot() => _rules.snapshotJson();

  String save() => _rules.save();

  String load(String json) {
    _rules.load(json);
    return _rules.snapshotJson();
  }

  /// One scripted event. Returns the snapshot JSON. Used by the golden tests.
  String apply(String eventJson) => jsonEncode(_rules.applyJson(eventJson));
}
