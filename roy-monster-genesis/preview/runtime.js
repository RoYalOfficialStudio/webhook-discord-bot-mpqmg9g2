// Kleine Luau-Laufzeit für die übersetzten Module.
export class Table {
  constructor(a, h) { this.a = a; this.h = h; this.meta = null; }
}
const R = {
  t: (v) => v !== undefined && v !== null && v !== false,
  and: (a, b) => (R.t(a) ? b() : a),
  or: (a, b) => (R.t(a) ? a : b()),
  mod: (a, b) => a - Math.floor(a / b) * b,
  str(v) {
    if (typeof v === "string") return v;
    if (typeof v === "number") return Number.isNaN(v) ? "nan" : String(v);
    if (v === undefined || v === null) throw new Error("attempt to concatenate nil");
    return String(v);
  },
  table(a, h) {
    while (a.length && a[a.length - 1] === undefined) a.pop();
    const m = new Map();
    for (const [k, v] of h) if (v !== undefined) m.set(k, v);
    return new Table(a, m);
  },
  get(t, k) {
    if (t instanceof Table) {
      if (typeof k === "number") { const v = t.a[k - 1]; return v !== undefined ? v : t.h.get(k); }
      const v = t.h.get(k);
      if (v !== undefined || t.meta === null) return v;
      return R.get(t.meta.h.get("__index"), k);
    }
    if (typeof t === "string") return G.string[k];
    if (t === undefined || t === null) throw new Error("attempt to index nil with " + String(k));
    return t[k];
  },
  set(t, k, v) {
    if (!(t instanceof Table)) throw new Error("attempt to index " + typeof t + " with " + String(k));
    if (typeof k === "number" && k >= 1 && k <= t.a.length + 1 && k === Math.floor(k)) {
      if (v === undefined) {
        if (k === t.a.length) { t.a.pop(); while (t.a.length && t.a[t.a.length - 1] === undefined) t.a.pop(); }
        else if (k <= t.a.length) t.a[k - 1] = undefined;
      } else t.a[k - 1] = v;
    } else if (v === undefined) t.h.delete(k);
    else t.h.set(k, v);
  },
  len: (t) => (typeof t === "string" ? new TextEncoder().encode(t).length : t.a.length),
  call(f, ...a) { if (typeof f !== "function") throw new Error("attempt to call a " + (f === undefined ? "nil" : typeof f)); return f(...a) ?? []; },
  method(o, name, ...a) {
    if (o instanceof Table || typeof o === "string") {
      const f = R.get(o, name);
      if (typeof f !== "function") throw new Error("missing method " + name);
      return f(o, ...a) ?? [];
    }
    return o[name](o, ...a) ?? [];
  },
  *iter(f, s, c) {
    if (f instanceof Table) { yield* R.pairs(f); return; }
    if (f && f[Symbol.iterator]) { yield* f; return; }
    for (;;) { const r = f(s, c); if (r[0] === undefined) return; c = r[0]; yield r; }
  },
  *pairs(t) {
    for (let i = 0; i < t.a.length; i++) if (t.a[i] !== undefined) yield [i + 1, t.a[i]];
    for (const [k, v] of [...t.h]) if (t.h.has(k)) yield [k, v];
  },
};
function* ipairs(t) { for (let i = 0; i < t.a.length && t.a[i] !== undefined; i++) yield [i + 1, t.a[i]]; }
function format(f, ...a) {
  let i = 0;
  return f.replace(/%(%|[-0 +#]*(\d*)(?:\.(\d+))?([dfsx]))/g, (m, all, w, p, c) => {
    if (all === "%") return "%";
    const v = a[i++];
    if (c === "f") return v.toFixed(p === undefined ? 6 : +p);
    let s = c === "d" ? String(Math.trunc(v)) : c === "x" ? v.toString(16) : R.tostring(v);
    if (w) s = s.padStart(+w, all[0] === "0" ? "0" : " ");
    return s;
  });
}
R.tostring = (v) => (v === undefined || v === null ? "nil" : typeof v === "number" ? R.str(v) : String(v));
const lib = (o) => o;
export const G = {
  math: lib({
    floor: (x) => [Math.floor(x)], ceil: (x) => [Math.ceil(x)], abs: (x) => [Math.abs(x)], sqrt: (x) => [Math.sqrt(x)], sin: (x) => [Math.sin(x)], cos: (x) => [Math.cos(x)],
    atan2: (y, x) => [Math.atan2(y, x)], min: (...a) => [Math.min(...a)], max: (...a) => [Math.max(...a)], rad: (x) => [x * Math.PI / 180], deg: (x) => [x * 180 / Math.PI], pi: Math.PI, huge: Infinity,
    clamp: (x, a, b) => [Math.min(Math.max(x, a), b)], exp: (x) => [Math.exp(x)], sign: (x) => [Math.sign(x)],
  }),
  string: lib({ format: (...a) => [format(...a)], split: (s, d) => [R.table(s.split(d), [])], sub: (s, a, b = -1) => [s.slice(a > 0 ? a - 1 : a, b < 0 ? s.length + b + 1 : b)], upper: (s) => [s.toUpperCase()], lower: (s) => [s.toLowerCase()] }),
  table: lib({
    insert(t, p, v) { if (v === undefined) t.a.push(p); else t.a.splice(p - 1, 0, v); return []; },
    remove(t, p) { return p === undefined ? [t.a.pop()] : t.a.splice(p - 1, 1); },
    concat: (t, s = "") => [t.a.map(R.str).join(s)],
    clear(t) { t.a.length = 0; t.h.clear(); return []; },
    sort(t, f) { t.a.sort(f ? (x, y) => (R.t(f(x, y)[0]) ? -1 : R.t(f(y, x)[0]) ? 1 : 0) : undefined); return []; },
  }),
  ipairs: (t) => [ipairs(t)], pairs: (t) => [R.pairs(t)],
  next: (t) => { for (const e of R.pairs(t)) return e; return []; },
  type: (v) => [v === undefined || v === null ? "nil" : v instanceof Table ? "table" : typeof v],
  tostring: (v) => [R.tostring(v)], tonumber: (v) => [v === undefined ? undefined : Number(v)],
  setmetatable(t, m) { t.meta = m; return [t]; },
  pcall(f, ...a) { try { return [true, ...(f(...a) ?? [])]; } catch (e) { return [false, String(e.message)]; } },
  error(e) { throw new Error(String(e)); },
  assert(v, m) { if (!R.t(v)) throw new Error(m ?? "assertion failed!"); return [v]; },
};
// Umwandlung zwischen JS-Werten und Luau-Tabellen
export function toLua(v) {
  if (Array.isArray(v)) return new Table(v.map(toLua), new Map());
  if (v && typeof v === "object" && !(v instanceof Table)) return new Table([], new Map(Object.entries(v).filter(([, x]) => x !== undefined && x !== null).map(([k, x]) => [k, toLua(x)])));
  return v === null ? undefined : v;
}
export function toJs(v) {
  if (!(v instanceof Table)) return v;
  if (v.h.size === 0 && v.a.length) return v.a.map(toJs);
  const o = {};
  for (const [k, x] of R.pairs(v)) o[k] = toJs(x);
  return o;
}
// Modulbaum mit denselben require-Ausdrücken wie in Roblox: script.Parent.X und Shared.X
export function loadModules(sources) {
  const cache = {};
  const folder = (dir) => new Proxy({ WaitForChild: (_, n) => [folder("shared")] }, { get: (o, k) => (k in o ? o[k] : typeof k === "string" ? { module: sources[dir + "/" + k] ? dir + "/" + k : (() => { throw new Error("Modul fehlt: " + dir + "/" + k); })() } : undefined) });
  const req = (ref) => {
    const id = ref.module;
    if (!cache[id]) {
      const env = Object.create(G);
      env.require = (r) => [req(r)];
      env.script = { Parent: folder(id.split("/")[0]) };
      env.game = { GetService: () => [{ WaitForChild: () => [folder("shared")] }] };
      cache[id] = sources[id](env, R)[0];
    }
    return cache[id];
  };
  return (id) => req({ module: id });
}
export { R };
