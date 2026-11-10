import fs from 'node:fs';
import vm from 'node:vm';

// dart2js writes a classic script that binds ReliquaryRules on globalThis.
export function loadRules(bundlePath) {
  if (!fs.existsSync(bundlePath)) {
    throw new Error(
      `missing ${bundlePath}. Run tool/build_rules_js.sh before the Node tests.`,
    );
  }
  const code = fs.readFileSync(bundlePath, 'utf8');
  const sandbox = {
    console,
    queueMicrotask,
    setTimeout,
    clearTimeout,
    setInterval,
    clearInterval,
    TextDecoder,
    TextEncoder,
    URL,
    performance,
  };
  sandbox.globalThis = sandbox;
  sandbox.self = sandbox;
  sandbox.global = sandbox;
  sandbox.window = sandbox;
  vm.createContext(sandbox);
  vm.runInContext(code, sandbox, { filename: bundlePath });
  const api = sandbox.ReliquaryRules;
  if (!api || typeof api.create !== 'function') {
    throw new Error('ReliquaryRules.create is missing from the bundle');
  }
  return api;
}
