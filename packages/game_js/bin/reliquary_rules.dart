import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:reliquary_game_js/js_api.dart';

void main() {
  globalContext['ReliquaryRules'] = createJSInteropWrapper(
    ReliquaryRulesModule(),
  );
}
