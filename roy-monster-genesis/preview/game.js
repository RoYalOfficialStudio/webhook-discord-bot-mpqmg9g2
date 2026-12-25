// Handyvorschau: führt den übersetzten Luau-Serverkern lokal aus und zeichnet ihn.
import modules from "./build/modules.js";
import { loadModules, toLua, toJs } from "./runtime.js";
import { THREE, buildModel, buildStatic, makeSky, telegraphMesh, halo } from "./render.js";

const $ = (s) => document.querySelector(s);
const req = loadModules(modules);
const lua = (id) => req(id).h;
const Config = toJs(req("shared/Config")), Catalog = toJs(req("shared/Catalog"));
const Layout = lua("shared/ArenaLayout"), Creatures = lua("shared/Creatures"), Scenes = lua("shared/Scenes"), Anim = lua("shared/Anim"), Rules = lua("shared/FormRules"), CatFn = lua("shared/Catalog");
const LAY = toJs(req("shared/ArenaLayout")), LOB = toJs(Scenes.get("lobby")), MOOD = toJs(Scenes.get("mood"));
const cost = (l) => Rules.get("upgradeCost")(l);
const recipeName = (id) => CatFn.get("recipeName")(id)[0];

// ---------- Server ----------
const Shop=toJs(req("shared/Shop"));
const KEY = "roy-mg-preview-v1";
let memory = {};
try { memory = JSON.parse(localStorage.getItem(KEY) || "{}"); } catch { memory = {}; }
if (memory.me) delete memory.me.lock; // alte Sitzung dieses Geräts
let clock = Date.now() / 1000;
const inbox = [];
const deps = {
  backend: { update: (key, fn) => {
    const v = fn(memory[key] === undefined ? undefined : toLua(memory[key]))[0];
    if (v === undefined) return [];
    memory[key] = toJs(v);
    if (memory[key].data) for (const k of ["forms", "knownRecipes", "equippedBodyByForm"]) if (Array.isArray(memory[key].data[k])) memory[key].data[k] = {};
    try { localStorage.setItem(KEY, JSON.stringify(memory)); } catch { /* ohne Speicher weiterspielen */ }
    return [v];
  } },
  clock: () => [clock], wait: () => [], spawn: (f) => { f(); return []; }, serverId: "handy" + Math.floor(clock), storageMode: "Preview",
  send: (_, m) => { inbox.push(toJs(m)); return []; },
  placePlayer: (_, slot, x, z) => { inbox.push({ k: "place", slot, x, z }); return []; },
  openArena: () => [], closeArena: () => [], setGate: () => [],
};
const dl = toLua({}); for (const [k, v] of Object.entries(deps)) dl.h.set(k, k === "backend" ? toLua({ update: v.update }) : v);
const GS = lua("server/GameService"), service = GS.get("new")(dl)[0];
const call = (name, ...a) => GS.get(name)(service, ...a);
const send = (m) => call("handle", 1, toLua(m));
const buy = (m) => send({ ...m, token: view.token });

// ---------- Welt ----------
const canvas = document.createElement("canvas"); document.body.prepend(canvas);
const R = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: "high-performance" });
R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap;
const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(58, 1, 0.3, 1600);
const sun = new THREE.DirectionalLight(0xffffff, 2.6), hemi = new THREE.HemisphereLight(0xffffff, 0x6a5868, 2.7);
sun.castShadow = true; sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -34, right: 34, top: 34, bottom: -34, near: 1, far: 140 }); sun.shadow.bias = -0.002; sun.shadow.normalBias = 0.05;
const sky = makeSky(); scene.add(sun, sun.target, hemi, sky); scene.fog = new THREE.Fog(0, 1, 2);
const spec = (f, ...a) => toJs(Creatures.get(f)(...a.map(toLua))[0]);
let ratio = Math.min(devicePixelRatio || 1, 1.75);
function resize() { R.setPixelRatio(ratio); R.setSize(innerWidth, innerHeight, false); cam.aspect = innerWidth / innerHeight; cam.fov = innerWidth < innerHeight ? 72 : 56; cam.updateProjectionMatrix(); }
addEventListener("resize", resize); resize();
const poseSpecs = new WeakMap();
function pose(m, s) {
  let ls = poseSpecs.get(m);
  if (!ls) poseSpecs.set(m, ls = { spec: toLua({ kind: m.spec.kind, egg: m.spec.egg, boss: m.spec.boss }), out: toLua({}) });
  Anim.get("pose")(ls.spec, toLua(s), ls.out); m.apply(toJs(ls.out));
}
const places = {};
function mood(id) {
  const m = MOOD[id]; sky.material.uniforms.top.value.set("#" + m.skyTop); sky.material.uniforms.low.value.set("#" + m.skyLow);
  scene.fog.color.set("#" + m.fog); scene.fog.near = m.fogStart; scene.fog.far = m.fogEnd; sun.color.set("#" + m.sun);
  hemi.color.set("#" + m.ambient).lerp(new THREE.Color(1, 1, 1), 0.62);
}
let place = "";
function show(id) {
  for(const [k,obj] of Object.entries(places)) if(k!=="lobby" && k!==id){
    obj.removeFromParent();obj.traverse(c=>{if(c.isMesh){c.geometry.dispose();for(const m of [c.material].flat())m.dispose()}});delete places[k];
  }
  if (!places[id]) {
    places[id] = buildStatic(toJs(id === "lobby" ? Scenes.get("buildLobby")()[0] : Scenes.get("buildArena")(id)[0]));
    if (id === "lobby") {
      places.lobby.userData.bosses = Object.entries(LOB.eggs).map(([egg, o]) => {
        const m = buildModel(spec("beast", { egg, boss: true })); m.root.scale.setScalar(o.boss); m.root.position.set(o.x, o.y - o.boss * 2.6, o.z - o.w * 0.05); m.root.rotation.y = Math.PI; places.lobby.add(m.root); return m;
      });
    }
    scene.add(places[id]);
  }
  for (const [k, g] of Object.entries(places)) g.visible = k === id;
  place = id; mood(id);
}
const hero = buildModel(spec("hero")); scene.add(hero.root);
const me = { x: 0, z: 30, yaw: 0, move: 0, dodge: null, swing: 1 };
const look = { yaw: 0, pitch: 0.2, dist: 19 };
let mate = null, mateKey = "", mateState = { x: 3, z: 32, yaw: 0, bite: 1, tx: 0, tz: 0, move: 0 };

// ---------- Zustand ----------
let view = null, run = null, snap = null, ents = new Map(), tele = new Map(), tapTarget = 0, result = null, hatch = null, selected = { egg: "glut", depth: 1 }, holos = [], menu = "", blocked = null, shake = 0, T = 0;
const num = (n) => Math.round(n).toLocaleString("de-DE");
let toastAt = 0;
const toast = (t) => { $("#toast").textContent = t; $("#toast").classList.add("on"); toastAt = T + 3; };
const floaters = [];
function pop(text, x, y, z, cls = "") {
  let f = floaters.find((q) => q.life <= 0);
  if (!f) { if (floaters.length >= 14) return; f = { el: document.createElement("div") }; document.body.append(f.el); floaters.push(f); }
  Object.assign(f, { life: 0.9, x: x + (Math.random() - 0.5) * 1.5, y, z }); f.el.className = "num " + cls; f.el.textContent = text; f.el.hidden = false;
}
// Funkenpool ohne laufende Neuerstellung
const sparks = { n: 90, i: 0, v: [], mesh: null };
sparks.mesh = new THREE.InstancedMesh(new THREE.TetrahedronGeometry(0.32), new THREE.MeshBasicMaterial({ color: 0xffffff }), sparks.n); sparks.mesh.frustumCulled = false; scene.add(sparks.mesh);
{ const z = new THREE.Matrix4().makeScale(0, 0, 0), c = new THREE.Color(1, 1, 1); for (let i = 0; i < sparks.n; i++) { sparks.mesh.setMatrixAt(i, z); sparks.mesh.setColorAt(i, c); sparks.v.push({ life: 0 }); } }
function burst(x, y, z, color, n = 8, speed = 9) {
  if (view?.profile.settings.reduced) n = Math.ceil(n / 3);
  const c = new THREE.Color(color);
  for (let k = 0; k < n; k++) { const i = sparks.i++ % sparks.n, a = Math.random() * 6.28, u = Math.random(); sparks.v[i] = { life: 0.5 + Math.random() * 0.3, x, y, z, vx: Math.cos(a) * speed * u, vy: speed * (0.4 + Math.random() * 0.7), vz: Math.sin(a) * speed * u }; sparks.mesh.setColorAt(i, c); }
  sparks.mesh.instanceColor.needsUpdate = true;
}
const slash = new THREE.Mesh(new THREE.RingGeometry(3.2, 5.4, 20, 1, 0.5, 2.1), new THREE.MeshBasicMaterial({ color: 0xffe2a0, transparent: true, side: THREE.DoubleSide, depthWrite: false })); slash.rotation.order = "YXZ"; scene.add(slash);
const marker = new THREE.Mesh(new THREE.RingGeometry(0.86, 1, 28).rotateX(-Math.PI / 2), new THREE.MeshBasicMaterial({ color: 0xfff3df, transparent: true, opacity: 0.9, depthWrite: false })); marker.visible = false; scene.add(marker);

// ---------- Nachrichten ----------
const yawOf = (dx, dz) => Math.atan2(-dx, -dz);
function clearRun() {
  for (const e of ents.values()) e.model.dispose(); ents.clear();
  for (const t of tele.values()) t.dispose(); tele.clear();
  for (const h of holos) h.dispose(); holos = []; run = null; snap = null; tapTarget = 0; me.dodge = null;
}
const list = (v) => (Array.isArray(v) ? v : []); // leere Luau-Tabellen kommen als {} an
function receive(m) {
  if (m.k === "snap") { m.e = list(m.e); m.s.entities = list(m.s.entities); } else if (m.k === "result") m.unlocks = list(m.unlocks);
  switch (m.k) {
    case "profile": view = m; blocked = null; document.body.classList.toggle("big", m.profile.settings.bigText); R.shadowMap.enabled = !m.profile.settings.reduced; sun.castShadow = !m.profile.settings.reduced; updateMate(); if (menu) openMenu(menu, menuArg); break;
    case "loadFailed": blocked = m; panel(`<div class="card slim"><h2>Profil geschützt</h2><p>${m.text}</p><button data-do="retry">Erneut versuchen</button></div>`); break;
    case "notice": toast(m.text); break;
    case "run": clearRun(); closePanel(); result = null; endHatch(); run = m; show(m.egg); look.yaw = Math.PI; look.pitch = 0.45; spawnHolos(); fade(); toast(`${Catalog.eggs[m.egg].place} • Tiefe ${m.depth}`); break;
    case "place": me.x = m.x; me.z = m.z; if (m.slot === 0) { clearRun(); show("lobby"); me.x = 14; me.z = 13; me.yaw = -0.7; look.yaw = -0.6; look.pitch = 0.3; fade(); } mateState.x = me.x + 3; mateState.z = me.z + 2; break;
    case "result": result = m; closePanel(); if (m.win) startHatch(m); else if (!m.aborted) showResult(); else toast("Durchlauf beendet. Nichts verloren."); break;
    case "snap": applySnap(m); break;
  }
}
function spawnHolos() {
  const alt = LAY.byEgg[run.egg].altars;
  ["wings", "armor"].forEach((body, i) => { const h = buildModel(spec("beast", { egg: run.egg, body }), { hologram: "#" + Catalog.eggs[run.egg].color }); h.root.position.set(alt[i][0], 2.6, alt[i][1]); h.root.scale.setScalar(0.95); scene.add(h.root); holos.push(h); });
}
function applySnap(m) {
  snap = m.s;
  const seen = new Set();
  for (const s of snap.entities) {
    seen.add(s.id);
    let e = ents.get(s.id);
    if (!e) {
      const sp = s.kind === "boss" ? spec("beast", { egg: run.egg, boss: true }) : s.kind === "crystal" ? spec("crystal", run.egg) : spec("minion", run.egg);
      const model = buildModel(sp); if (s.kind === "boss") model.root.scale.setScalar(2.7);
      e = { model, x: s.x, z: s.z, yaw: yawOf(s.dx ?? 0, s.dz ?? 1), hit: 0, act: "idle", p: 0, born: T, kind: s.kind, move: 0 }; scene.add(model.root); ents.set(s.id, e);
    }
    if (e.act !== s.act || Math.abs(e.p - s.p) > 0.25) { e.act = s.act; e.p = s.p ?? 0; }
    e.s = s;
  }
  for (const [id, e] of ents) if (!seen.has(id)) { burst(e.x, e.kind === "boss" ? 6 : 2.5, e.z, "#" + Catalog.eggs[run.egg].color, e.kind === "boss" ? 40 : 14, e.kind === "boss" ? 18 : 11); e.model.dispose(); ents.delete(id); }
  for (const ev of m.e) {
    const e = ents.get(ev.id);
    if (ev.k === "telegraph") { const t = telegraphMesh(ev); t.t = 0; t.warn = ev.warn; scene.add(t.g); tele.set(ev.id, t); }
    else if (ev.k === "strike" || ev.k === "cancel") { const t = tele.get(ev.id); if (t) { if (ev.k === "strike") { const b = t.g.position; burst(b.x, 0.5, b.z, 0xffa04a, 6, 8); } t.dispose(); tele.delete(ev.id); } }
    else if (ev.k === "clear" || ev.k === "phase") { if (ev.k === "clear" || ev.sub === "final" || ev.phase === "altar") { for (const t of tele.values()) t.dispose(); tele.clear(); } }
    else if (ev.k === "hit") { if (e) { e.hit = 1; if (ev.n > 0) pop(num(ev.n), e.x, e.kind === "boss" ? 9 : 4.6, e.z, ev.crit ? "crit" : ""); burst(e.x, e.kind === "boss" ? 4 : 2, e.z, ev.by === "player" ? 0xfff0c0 : "#" + Catalog.eggs[run.egg].color, 5, 7); } }
    else if (ev.k === "hurt") { pop("−" + ev.n, me.x, 6, me.z, "me"); $("#hurt").style.opacity = 0.8; if (view.profile.settings.shake) shake = 0.5; }
    else if (ev.k === "heal") pop("+" + ev.n, me.x, 6, me.z, "heal");
    else if (ev.k === "evade") pop("Ausgewichen!", me.x, 6, me.z, "heal");
    else if (ev.k === "blink" && e) { burst(e.x, 2, e.z, 0xc58bff, 8); e.x = ev.x; e.z = ev.z; }
    else if (ev.k === "companion" && e) { mateState.bite = 0; mateState.tx = e.x; mateState.tz = e.z; }
    else if (ev.k === "crystal") toast(ev.n === 2 ? "Beide Kristalle zerstört: Sturmherz gesichert!" : "1 von 2 Kristallen zerstört");
    else if (ev.k === "bossMove" && ents.size) for (const q of ents.values()) if (q.kind === "boss") q.bossMove = ev.move;
  }
  if (snap.phase !== "altar") { for (const h of holos) h.dispose(); holos = []; }
  runPanels();
}
let panelKind = "";
function runPanels() {
  let want = "";
  if (snap.phase === "altar" && me.z > LAY.byEgg[run.egg].altars[0][1] - 13) want = "body"; else if (snap.sub === "decision") want = "crystal";
  const echo=snap.crystals===1 && snap.body==="wings" && run.depth>=2;
  if (menu || want === panelKind) return;
  panelKind = want;
  if (want === "body") panel(`<div class="card slim"><h3 style="margin-bottom:8px;font-size:20px">Welches Körperteil soll dein Begleiter bekommen?</h3><div class="two">${["wings", "armor"].map((b) => `<button class="pick ${b === "armor" ? "alt" : ""}" data-body="${b}"><img src="${thumb({ egg: run.egg, body: b })}" alt="">${Catalog.bodies[b].name}<small>${Catalog.bodies[b].effect}</small></button>`).join("")}</div></div>`, true);
  else if (want === "crystal") panel(`<div class="card slim"><h3 style="font-size:21px;margin-bottom:6px">${echo?"Echoherz behalten oder Sturmherz erkämpfen?":"Beide Kristalle zerstören für ein Sturmherz"}</h3><p>Zerstört: ${snap.crystals} von 2. Echoherz ab Tiefe 2 mit Flügeln und genau 1 Kristall.</p><div class="two"><button data-path="hunt">${echo?"Sturmherz jagen":"Kristalle jagen"}</button><button class="alt" data-path="continue">${echo?"Echoherz behalten":"Kampf fortsetzen"}</button></div></div>`, true);
  else closePanel();
}
function goal() {
  if (!run || !snap) return "";
  const alive = snap.entities.filter((e) => e.kind === "minion").length, E = Catalog.eggs[run.egg];
  if (snap.phase === "wave1") return `Welle 1: Besiege ${alive} ${alive === 1 ? E.minion : E.minions}${view.profile.winsByEgg.glut === 0 ? ". Roten Flächen ausweichen!" : ""}`;
  if (snap.phase === "altar") return "Geh durch das Tor und wähle Flügel oder Panzer";
  if (snap.phase === "wave2") return `Welle 2: Besiege ${alive} ${alive === 1 ? E.minion : E.minions}`;
  if (snap.sub === "approach") return `Betritt den Kern. ${E.boss} wartet`;
  if (snap.sub === "decision") return "Triff deine Wahl";
  if (snap.sub === "hunt") return `Zerstöre die Kristalle: ${snap.crystals} von 2`;
  if (snap.sub === "final") return snap.crystals === 2 ? "Letztes Drittel! Sturmherz gesichert" : snap.crystals===1 && snap.body==="wings" && run.depth>=2 ? "Letztes Drittel! Echoherz" : "Letztes Drittel! Vitalherz";
  return `Besiege ${E.bossGoal}. Kristalle: ${snap.crystals} von 2`;
}

// ---------- Schlüpfen ----------
function startHatch(m) {
  endHatch();
  const n = LOB.nest, egg = buildModel(spec("hatchEgg", m.egg)); egg.root.position.set(n[0], n[1], n[2]); egg.root.scale.setScalar(1.15); scene.add(egg.root);
  const f = Catalog.forms[m.formId], baby = buildModel(spec("beast", { egg: f.egg, body: f.body, heart: f.heart })); baby.root.position.set(n[0], n[1], n[2]); baby.root.scale.setScalar(0.01); baby.root.rotation.y = Math.PI + 0.75; scene.add(baby.root);
  const glow = halo("#" + Catalog.eggs[m.egg].color, 1, 0.9); glow.position.set(n[0], n[1] + 3, n[2]); scene.add(glow);
  hatch = { egg, baby, glow, t: 0, shown: false }; $("#skip").hidden = false; me.x = 13; me.z = 11;
}
function endHatch() { if (!hatch) return; hatch.egg.dispose(); hatch.baby.dispose(); hatch.glow.removeFromParent(); hatch = null; $("#skip").hidden = true; }
function stepHatch(dt) {
  if (!hatch) return;
  hatch.t += dt; const o = Math.min(hatch.t / 2.6, 1);
  hatch.egg.root.visible = o < 1; pose(hatch.egg, { t: T, open: o });
  const k = Math.max(0, Math.min(1, (hatch.t - 1.6) / 0.8)), back = 1 + 1.6 * Math.pow(k - 1, 3) + 0.6 * Math.pow(k - 1, 2);
  hatch.baby.root.scale.setScalar(Math.max(0.01, back * 1.25)); pose(hatch.baby, { t: T, act: hatch.t < 3.2 ? "bite" : "idle", p: Math.max(0, Math.min(1, (hatch.t - 2.4) / 0.8)) });
  hatch.glow.scale.setScalar(6 + Math.max(0, 1 - Math.abs(hatch.t - 1.7) * 1.4) * 26); hatch.glow.material.opacity = Math.max(0.15, 1 - Math.abs(hatch.t - 1.7) * 0.7);
  if (hatch.t > 1.55 && !hatch.burst) { hatch.burst = true; burst(LOB.nest[0], 4, LOB.nest[2], "#" + Catalog.eggs[result.egg].color, 40, 16); }
  if (hatch.t > 3.3 && !hatch.shown) showResult();
}
function showResult() {
  if (hatch) hatch.shown = true; $("#skip").hidden = true;
  const m = result, E = Catalog.eggs[m.egg], p = view.profile;
  if (!m.win) return panel(`<div class="card slim"><h2>Fast geschafft</h2><p>Du hast nichts verloren. Das ${E.name} steht dir weiter offen.</p><p class="sub">Tipp: Sobald eine rote Fläche erscheint, lauf heraus oder nutze „Ausweichen“.</p><div class="two"><button data-again>Noch einmal</button><button class="alt" data-close>Zur Insel</button></div></div>`);
  const f = Catalog.forms[m.formId], own = p.forms[m.formId], [s, g] = cost(own.level), max = own.level >= Config.economy.maxLevel;
  const saved = { saved: `<span class="good">Fund gespeichert ✓</span>`, pending: `<span class="bad">Speichern ausstehend …</span>`, lost: `<span class="bad">Nicht gespeichert</span>` }[view.save];
  panel(`<div class="card slim"><div class="detail" style="grid-template-columns:${innerWidth < 420 ? "1fr" : "130px minmax(0,1fr)"}"><img style="width:130px;height:130px" src="${thumb({ form: m.formId })}" alt=""><div><h2>${f.name}</h2><p>${m.isNew ? "Neue Form entdeckt!" : `Doppelter Fund: +${m.shards} Splitter`}</p><p class="sub">${Catalog.bodies[f.body].name}: ${Catalog.bodies[f.body].effect}<br>${Catalog.hearts[f.heart].name}: ${Catalog.hearts[f.heart].effect}</p></div></div>
  <p style="margin-top:8px">+${num(m.gold)} Gold • +${m.cores} ${E.core}${m.cores > 1 ? "e" : ""} • ${m.seconds} s Kampf</p>
  <p class="sub">${max ? "Höchststufe erreicht" : `Nächste Stufe: ${Math.min(own.shards, s)} von ${s} Splittern, ${num(Math.min(p.gold, g))} von ${g} Gold`}</p><div class="meter"><i style="width:${max ? 100 : Math.min(100, own.shards / s * 100)}%"></i></div>
  ${m.unlocks.length ? `<p class="good">${m.unlocks.join(" • ")}</p>` : ""}<p class="sub">${saved}</p>
  <div class="two">${p.equippedFormId === m.formId ? `<button class="alt" data-close>Zur Insel</button>` : `<button data-equip="${m.formId}">Ausrüsten</button>`}<button class="${p.equippedFormId === m.formId ? "" : "alt"}" data-again>Noch ein Ei</button></div></div>`);
}

// ---------- Menüs ----------
let menuArg = null;
const P = $("#panel");
function panel(html, clear) { P.innerHTML = html; P.className = "on" + (clear ? " clear" : ""); if (P.firstElementChild) P.firstElementChild.scrollTop = 0; stopInput(); }
function closePanel() { P.className = ""; P.innerHTML = ""; menu = ""; panelKind = ""; }
const head = (t, back) => `<div class="head"><h2>${t}</h2><button class="x alt" ${back ? `data-open="${back}"` : "data-close"}>${back ? "Zurück" : "Schließen"}</button></div>`;
const thumbs = {}, tScene = new THREE.Scene(), tCam = new THREE.PerspectiveCamera(32, 1, 0.1, 100), tTarget = new THREE.WebGLRenderTarget(256, 256, { samples: 4 });
{ const a = new THREE.DirectionalLight(0xfff0d8, 3); a.position.set(3, 6, 6); tScene.add(a, new THREE.HemisphereLight(0xffffff, 0x8a7a90, 2.6)); }
function thumb(o) {
  const key = JSON.stringify(o);
  if (thumbs[key]) return thumbs[key]; if(Object.keys(thumbs).length>48) delete thumbs[Object.keys(thumbs)[0]];
  const f = o.form && Catalog.forms[o.form], m = buildModel(spec("beast", f ? { egg: f.egg, heart: f.heart, paint:o.paint, body: o.recipe ? o.recipe.split(":")[1] : f.body, style: o.recipe ? o.recipe.split(":")[0] : f.egg } : { egg: o.egg, body: o.body, boss: o.boss }), o.dark ? { silhouette: "#6b5468" } : {});
  pose(m, { t: 0.9 }); m.root.rotation.y = Math.PI + 0.7; tScene.add(m.root); tCam.position.set(0, 4.2, 11.5); tCam.lookAt(0, 2.05, 0);
  const old = R.getRenderTarget(), buf = new Uint8Array(256 * 256 * 4); R.setRenderTarget(tTarget); R.setClearColor(0, 0); R.clear(); R.render(tScene, tCam); R.readRenderTargetPixels(tTarget, 0, 0, 256, 256, buf); R.setRenderTarget(old); m.dispose();
  const c = document.createElement("canvas"); c.width = c.height = 256; const x = c.getContext("2d"), im = x.createImageData(256, 256);
  const enc = (v) => Math.round(255 * Math.pow(v / 255, 1 / 2.2));
  for (let y = 0; y < 256; y++) for (let i = 0; i < 256; i++) { const a = ((255 - y) * 256 + i) * 4, b = (y * 256 + i) * 4; im.data[b] = enc(buf[a]); im.data[b + 1] = enc(buf[a + 1]); im.data[b + 2] = enc(buf[a + 2]); im.data[b + 3] = buf[a + 3]; }
  x.putImageData(im, 0, 0); return (thumbs[key] = c.toDataURL());
}
let page=0, furthestSeen=-1;
const pageMax=Math.ceil(Catalog.eggOrder.length/3)-1;
function openMenu(id, arg) {
  const furthest=Catalog.eggOrder.findLastIndex((e)=>view.eggs[e].open); if(furthest!==furthestSeen){furthestSeen=furthest;page=Math.floor(furthest/3);}
  const eggs=Catalog.eggOrder.slice(page*3,page*3+3);
  const pager=`<div class="pager">${[-5,-1,0,1,5].map(i=>i===0?`<b>Eier ${page*3+1} – ${page*3+eggs.length} / 100</b>`:`<button class="alt" data-turn="${i}" ${page+i<0||page+i>pageMax?"disabled":""}>${i===1?"›":i===-1?"‹":i>0?"+5":"−5"}</button>`).join("")}</div>`;
  const p = view.profile, scroll = menu === id && P.firstElementChild ? P.firstElementChild.scrollTop : 0;
  let html = ""; $("#toast").classList.remove("on");
  if (id === "eggs") html = `<div class="card">${head("Wähle ein Ei")}${pager}<div class="eggs">${eggs.map((egg) => {
    const E = Catalog.eggs[egg], v = view.eggs[egg]; if (selected.egg !== egg) selected[egg] ??= v.maxDepth; const d = Math.min(selected[egg] ?? v.maxDepth, v.maxDepth);
    const gold = Rules.get("goldReward")(egg, d)[0], cores = Rules.get("coreReward")(d)[0];
    return `<div class="egg" style="background:#${E.dark}"><img src="${thumb({ egg, boss: true })}" alt=""><h3>${E.name}</h3><div>${E.place}<br>Boss: ${E.boss}</div>${v.open ? `<div class="step"><button class="alt" data-depth="${egg}:${d - 1}" ${d <= 1 ? "disabled" : ""} aria-label="Tiefe verringern">−</button><span>Tiefe ${d}<br><small>offen bis ${v.maxDepth}</small></span><button class="alt" data-depth="${egg}:${d + 1}" ${d >= v.maxDepth ? "disabled" : ""} aria-label="Tiefe erhöhen">+</button></div><div>${num(gold)} Gold • ${cores} ${cores > 1 ? "Kerne" : "Kern"}</div><button data-start="${egg}:${d}">Betreten</button>` : `<div>🔒 ${v.why}</div>`}</div>`;
  }).join("")}</div></div>`;
  else if (id === "forms") html = `<div class="card">${head(`Sammlung ${Object.keys(p.forms).length} von 500`)}${pager}<div class="grid">${Catalog.formOrder.slice(page*15,page*15+15).map((f) => {
    const F = Catalog.forms[f], own = p.forms[f];
    return own ? `<button class="form ${p.equippedFormId === f ? "sel" : ""}" data-form="${f}"><img src="${thumb({ form: f, recipe: p.equippedBodyByForm[f] })}" alt="">${F.name}<small>Stufe ${own.level} • ${own.shards} Splitter${p.equippedFormId === f ? "<br>Ausgerüstet" : ""}</small></button>` : `<div class="form"><img src="${thumb({ form: f, dark: true })}" alt="">Unentdeckt<small>${F.hint}</small></div>`;
  }).join("")}</div></div>`;
  else if (id === "form") {
    const F = Catalog.forms[arg], own = p.forms[arg], rec = p.equippedBodyByForm[arg] || "", body = rec ? rec.split(":")[1] : F.body, [s, g] = cost(own.level), max = own.level >= Config.economy.maxLevel;
    const known = Object.keys(p.knownRecipes);
    html = `<div class="card">${head(F.name, "forms")}<div class="detail"><img src="${thumb({ form: arg, recipe: rec || undefined })}" alt=""><div><p><b>${Catalog.bodies[body].name}</b>: ${Catalog.bodies[body].effect}<br><b>${Catalog.hearts[F.heart].name}</b>: ${Catalog.hearts[F.heart].effect}</p>
    <p>Stufe ${own.level} • Schaden ${5 + 2 * (own.level - 1)}${max ? "" : ` → ${5 + 2 * own.level}`}</p>${max ? `<p class="sub">Höchststufe. Überschüssige Splitter: ${own.shards}</p>` : `<p class="sub">${own.shards} von ${s} Splittern • ${num(p.gold)} von ${g} Gold</p><div class="meter"><i style="width:${Math.min(100, own.shards / s * 100)}%"></i></div>`}
    <div class="row"><button data-equip="${arg}" ${p.equippedFormId === arg ? "disabled" : ""}>${p.equippedFormId === arg ? "Ausgerüstet" : "Ausrüsten"}</button>${max ? `<button class="alt" data-buy="Convert:${arg}" ${own.shards < 5 ? "disabled" : ""}>5 Splitter → 50 Gold</button>` : `<button class="alt" data-buy="Upgrade:${arg}" ${own.shards < s || p.gold < g ? "disabled" : ""}>Verbessern (${g} Gold)</button>`}</div>
    ${known.length ? `<p style="margin-top:14px">Körper wechseln (kostenlos)</p><div class="row"><button class="${rec ? "alt" : ""}" data-set="${arg}|">Original</button>${known.map((r) => `<button class="${rec === r ? "" : "alt"}" data-set="${arg}|${r}">${recipeName(r)}</button>`).join("")}</div>` : ""}</div></div></div>`;
  } else if (id === "forge") html = `<div class="card">${head("Schmiede")}${view.forgeOpen?pager:""}${!view.forgeOpen ? `<p>Hier schmiedest du Körperteile um, zum Beispiel einen Glutwächter mit Frostflügeln.</p><p><b>Öffnet nach deinem ersten Sieg im Frost-Ei.</b></p>` : `<p>Ein Rezept kostet 3 Kerne und 200 Gold und bleibt für immer. Du hast ${num(p.gold)} Gold.</p><div class="grid" style="grid-template-columns:repeat(auto-fill,minmax(200px,1fr))">${eggs.flatMap((egg) => ["wings", "armor"].map((b) => {
    const r = egg + ":" + b, own = p.knownRecipes[r], found = Object.keys(p.forms).some((f) => Catalog.forms[f].egg === egg && Catalog.forms[f].body === b), E = Catalog.eggs[egg];
    return `<div class="form"><img src="${thumb({ egg, body: b, dark: !found })}" alt="">${recipeName(r)}<small>${Catalog.bodies[b].effect}</small><small>${own ? "Geschmiedet. In der Sammlung anlegen." : found ? `${Math.min(p.coresByEgg[egg], 3)} von 3 ${E.core}en` : `Entdecke zuerst eine ${E.short}-Form mit ${Catalog.bodies[b].name}`}</small>${own || !found ? "" : `<button style="margin-top:6px" data-buy="Forge:${r}" ${p.coresByEgg[egg] < 3 || p.gold < 200 ? "disabled" : ""}>Schmieden</button>`}</div>`;
  })).join("")}</div>`}</div>`;
  else if (id === "shop") {
    const id0=p.equippedFormId||"glut_a", found=Object.keys(p.forms).length;
    html=`<div class="card"><div class="shopintro">${head("Begleiterfarben")}<p>Nur Optik · Alle Eier und Kräfte sind erspielbar.</p><p class="sub">Handy-Demo · keine echten Käufe</p></div><div class="paintgrid">${Shop.order.map(key=>{
      const a=Shop.items[key], paid=a.passId!=null, can=!paid&&found>=a.need;
      return `<div class="paint"><img alt="" src="${thumb({form:id0,recipe:p.equippedBodyByForm[id0],paint:key})}"><h3>${a.name}</h3><div>${paid?"Einmaliger Pass":a.need?"Ab "+a.need+" Formen":"Kostenlos"}</div><button data-paint="${key}" ${!can||view.paint===key?"disabled":""}>${paid?"Nur Vorschau":!can?"Gesperrt":view.paint===key?"Angelegt":"Anlegen"}</button></div>`;
    }).join("")}</div></div>`;
  }
  else if (id === "settings") html = `<div class="card slim">${head("Optionen")}${[["shake", "Kamerawackeln"], ["reduced", "Reduzierte Effekte"], ["bigText", "Große Schrift"]].map(([k, n]) => `<div class="head"><span>${n}</span><button class="${p.settings[k] ? "" : "alt"}" data-setting="${k}">${p.settings[k] ? "An" : "Aus"}</button></div>`).join("")}<div class="head"><span>FPS anzeigen</span><button class="${fpsOn ? "" : "alt"}" data-do="fps">${fpsOn ? "An" : "Aus"}</button></div><div class="head"><span>Spielstand der Vorschau löschen</span><button class="alt" data-do="wipe">${arg === "sure" ? "Wirklich löschen" : "Löschen"}</button></div></div>`;
  panel(html); menu = id; menuArg = arg; if (P.firstElementChild) P.firstElementChild.scrollTop = scroll;
}
const start = (egg, depth) => { selected = { ...selected, egg, depth, [egg]: depth }; send({ k: "StartRun", egg, depth }); };
let fpsOn = false;
document.addEventListener("click", (ev) => {
  const b = ev.target.closest("button"); if (!b || b.disabled) return;
  const d = b.dataset;
  if(d.turn){page=Math.max(0,Math.min(pageMax,page+Number(d.turn)));openMenu(menu);P.firstElementChild.scrollTop=0;}
  else if(d.paint) send({k:"Paint",key:d.paint});
  else if (d.open) openMenu(d.open); else if ("close" in d) { closePanel(); endHatch(); }
  else if (d.form) openMenu("form", d.form); else if (d.start) { const [e, n] = d.start.split(":"); start(e, +n); }
  else if (d.depth) { const [e, n] = d.depth.split(":"); selected[e] = +n; openMenu("eggs"); }
  else if (d.equip) { buy({ k: "Equip", form: d.equip }); flush(); if (result && !menu) { toast(Catalog.forms[d.equip].name + " begleitet dich jetzt"); showResult(); } }
  else if (d.buy) { const i = d.buy.indexOf(":"), k = d.buy.slice(0, i), v = d.buy.slice(i + 1); buy(k === "Forge" ? { k, recipe: v } : { k, form: v }); }
  else if (d.set) { const [f, r] = d.set.split("|"); buy({ k: "SetBody", form: f, recipe: r }); }
  else if (d.setting) send({ k: "Setting", key: d.setting, value: !view.profile.settings[d.setting] });
  else if (d.body) send({ k: "ChooseBody", body: d.body }); else if (d.path) send({ k: "ChooseCrystalPath", path: d.path });
  else if ("again" in d) { const r = result; start(r.egg, r.win ? Math.min(r.depth, view.eggs[r.egg].maxDepth) : r.depth); }
  else if (d.do === "retry") send({ k: "RetryLoad" }); else if (d.do === "fps") { fpsOn = !fpsOn; $("#fps").style.display = fpsOn ? "block" : "none"; openMenu("settings"); }
  else if (d.do === "wipe") { if (menuArg !== "sure") return openMenu("settings", "sure"); memory = {}; try { localStorage.removeItem(KEY); } catch {} location.reload(); }
  else if (b.id === "enter") { const e = nearEgg() ?? selected.egg; start(e, Math.min(selected[e] ?? view.eggs[e].maxDepth, view.eggs[e].maxDepth)); }
  else if (b.id === "abort") send({ k: "Abort" }); else if (b.id === "skip") { hatch.t = 9; stepHatch(0); }
});
const nearEgg = () => Catalog.portals.find((e) => { const o = LOB.eggs[e]; return Math.hypot(me.x - o.x, me.z - o.z) < o.w * 0.62 + 9; });

// ---------- Eingabe ----------
const input = { x: 0, y: 0, stick: null, cam: null, atk: false, keys: new Set() };
function stopInput() { input.x = input.y = 0; input.stick = null; input.atk = false; }
const canPlay = () => !P.classList.contains("on") || P.classList.contains("clear");
canvas.addEventListener("pointerdown", (e) => {
  if (!canPlay() || hatch) return;
  try { canvas.setPointerCapture(e.pointerId); } catch {}
  if (e.pointerType !== "mouse" && e.clientX < innerWidth * 0.45 && !input.stick) input.stick = { id: e.pointerId, x: e.clientX, y: e.clientY };
  else if (!input.cam) input.cam = { id: e.pointerId, x: e.clientX, y: e.clientY, sx: e.clientX, sy: e.clientY, t: performance.now() };
  if (e.pointerType === "mouse" && run) { tapAt(e.clientX, e.clientY); attack(); }
});
canvas.addEventListener("pointermove", (e) => {
  if (input.stick?.id === e.pointerId) { const dx = e.clientX - input.stick.x, dy = e.clientY - input.stick.y, l = Math.hypot(dx, dy), k = Math.min(1, l / 50); input.x = l > 7 ? dx / l * k : 0; input.y = l > 7 ? dy / l * k : 0; }
  else if (input.cam?.id === e.pointerId) { look.yaw -= (e.clientX - input.cam.x) * 0.006; look.pitch = Math.max(0.12, Math.min(1.1, look.pitch + (e.clientY - input.cam.y) * 0.004)); input.cam.x = e.clientX; input.cam.y = e.clientY; }
});
const up = (e) => {
  if (input.stick?.id === e.pointerId) { input.stick = null; input.x = input.y = 0; }
  if (input.cam?.id === e.pointerId) { const c = input.cam; input.cam = null; if (e.pointerType !== "mouse" && Math.hypot(e.clientX - c.sx, e.clientY - c.sy) < 12 && performance.now() - c.t < 350) tapAt(e.clientX, e.clientY); }
};
canvas.addEventListener("pointerup", up); canvas.addEventListener("pointercancel", up);
const v3 = new THREE.Vector3();
const project = (x, y, z) => { v3.set(x, y, z).project(cam); return [(v3.x + 1) / 2 * innerWidth, (1 - v3.y) / 2 * innerHeight, v3.z]; };
function tapAt(x, y) {
  if (!run) return;
  let best = 0, bd = 90;
  for (const [id, e] of ents) { const p = project(e.x, e.kind === "boss" ? 5 : 2.5, e.z), d = Math.hypot(p[0] - x, p[1] - y); if (p[2] < 1 && d < bd) { bd = d; best = id; } }
  if (!best) return;
  tapTarget = best; const e = ents.get(best);
  if (e.kind === "crystal" && Math.hypot(e.x - me.x, e.z - me.z) - 1.8 > Config.player.attackRange) toast("Kristall anvisiert. Geh näher heran und greif an.");
}
$("#atk").addEventListener("pointerdown", (e) => { e.preventDefault(); input.atk = true; attack(); });
for (const t of ["pointerup", "pointercancel", "pointerleave"]) $("#atk").addEventListener(t, () => (input.atk = false));
$("#dodge").addEventListener("pointerdown", (e) => { e.preventDefault(); dodge(); });
$("#atk").addEventListener("keydown", (e) => e.key === "Enter" && attack()); $("#dodge").addEventListener("keydown", (e) => e.key === "Enter" && dodge());
addEventListener("keydown", (e) => { input.keys.add(e.code); if (e.code === "KeyQ") dodge(); if (e.code === "Space" && run) { e.preventDefault(); attack(); } if (e.code === "Escape" && menu) closePanel(); });
addEventListener("keyup", (e) => input.keys.delete(e.code)); addEventListener("blur", () => { input.keys.clear(); stopInput(); }); addEventListener("contextmenu", (e) => e.preventDefault());

let attackAt = 0, dodgeAt = 0;
function nearest() {
  let best = null, bd = 1e9;
  const pick = ents.get(tapTarget);
  if (pick && !pick.s.sealed && Math.hypot(pick.x - me.x, pick.z - me.z) < 13) return pick;
  for (const e of ents.values()) { if (e.kind === "crystal" && snap.sub !== "hunt") continue; if (e.kind === "boss" && snap.sub === "hunt") continue; const d = Math.hypot(e.x - me.x, e.z - me.z) - (e.kind === "boss" ? 4 : 1.6); if (d < bd) { bd = d; best = e; } }
  return bd < 14 ? best : null;
}
function attack() {
  if (!run || !snap || !canPlay() || T < attackAt) return;
  attackAt = T + Config.player.attackInterval + 0.01; me.swing = 0;
  const e = nearest(); if (e) me.yaw = yawOf(e.x - me.x, e.z - me.z);
  send({ k: "Attack", target: e ? e.s.id : 0, dx: -Math.sin(me.yaw), dz: -Math.cos(me.yaw) });
}
const gatesNow = () => toLua(snap ? snap.gates : [false, false]);
const slide = (dx, dz) => { const r = Layout.get("move")(run.egg, me.x, me.z, dx, dz, Config.player.radius, gatesNow()); me.x = r[0]; me.z = r[1]; };
function dodge() {
  if (!run || !snap || !canPlay() || T < dodgeAt || me.dodge) return;
  let [dx, dz] = wish(); if (!dx && !dz) { dx = -Math.sin(me.yaw); dz = -Math.cos(me.yaw); }
  const l = Math.hypot(dx, dz); dx /= l; dz /= l; dodgeAt = T + snap.dodgeMax; me.dodge = { dx, dz, t: 0 }; me.yaw = yawOf(dx, dz); send({ k: "Dodge", dx, dz }); burst(me.x, 1, me.z, 0x8fdcff, 6, 6);
}
function wish() {
  let x = input.x, y = input.y; const k = input.keys;
  if (k.has("KeyW") || k.has("ArrowUp")) y -= 1; if (k.has("KeyS") || k.has("ArrowDown")) y += 1; if (k.has("KeyA") || k.has("ArrowLeft")) x -= 1; if (k.has("KeyD") || k.has("ArrowRight")) x += 1;
  const l = Math.hypot(x, y); if (l > 1) { x /= l; y /= l; }
  const s = Math.sin(look.yaw), c = Math.cos(look.yaw); return [x * c + y * s, -x * s + y * c];
}
function lobbyFree(x, z) {
  const L = LOB.eggs, on = Math.hypot(x, z) < 40 || [L.frost, L.shadow].some((e) => Math.hypot(x - e.x, z - e.z) < 12.5) || [-1, 1].some((s) => { const t = Math.max(0, Math.min(1, ((x * s - 33) * 13 + (-21 - z) * 9) / 250)); return Math.hypot(x * s - (33 + 13 * t), z - (-21 - 9 * t)) < 2.4; });
  if (!on || Object.values(L).some((e) => Math.hypot(x - e.x, z - e.z) < e.w * 0.62 + 1.4)) return false;
  return Math.hypot(x - LOB.forge[0] + 1, z - LOB.forge[2] + 2.6) > 4.8 && Math.hypot(x - LOB.nest[0], z - LOB.nest[2]) > 5.6;
}

// ---------- Darstellung ----------
let fadeAt = -9; const fade = () => { fadeAt = T; $("#fade").style.transition = "none"; $("#fade").style.opacity = 1; };
const turn = (a, b, k) => a + (((b - a + Math.PI * 3) % (Math.PI * 2) + Math.PI * 2) % (Math.PI * 2) - Math.PI) * Math.min(1, k);
function updateMate() {
  const p = view.profile, id = p.equippedFormId, rec = p.equippedBodyByForm[id] || "", key = id + "|" + rec+"|"+view.paint;
  if (key === mateKey) return; mateKey = key; mate?.dispose(); mate = null;
  if (!id) return; const f = Catalog.forms[id]; mate = buildModel(spec("beast", { egg: f.egg, heart: f.heart, paint:view.paint, body: rec ? rec.split(":")[1] : f.body, style: rec ? rec.split(":")[0] : f.egg })); mate.root.scale.setScalar(0.95); scene.add(mate.root);
}
function stepMe(dt) {
  const [wx, wz] = canPlay() && !hatch && snap?.sub !== "decision" ? wish() : [0, 0], w = Math.hypot(wx, wz), sp = Config.player.walkSpeed;
  if (me.dodge) {
    const step = Math.min(dt, 0.2 - me.dodge.t); me.dodge.t += dt; const d = Config.player.dodgeDistance * step / 0.2;
    if (run && d > 0) slide(me.dodge.dx * d, me.dodge.dz * d); if (me.dodge.t >= 0.2) me.dodge = null;
  } else if (w > 0.05) {
    const dx = wx * sp * dt, dz = wz * sp * dt;
    if (run) slide(dx, dz); else if (lobbyFree(me.x + dx, me.z + dz)) { me.x += dx; me.z += dz; } else if (lobbyFree(me.x + dx, me.z)) me.x += dx; else if (lobbyFree(me.x, me.z + dz)) me.z += dz;
    if (me.swing >= 0.7) me.yaw = turn(me.yaw, yawOf(wx, wz), dt * 14);
  }
  me.move += ((w > 0.05 ? Math.min(1, w) : 0) - me.move) * Math.min(1, dt * 12); me.swing = Math.min(1, me.swing + dt / 0.32);
  if (run) call("setPosition", 1, me.x, me.z); if (input.atk) attack();
  hero.root.position.set(me.x, 0.1, me.z); hero.root.rotation.y = me.yaw; hero.root.visible = !hatch;
  pose(hero, { t: T, move: me.move, act: me.dodge ? "dodge" : me.swing < 1 ? "swing" : "idle", p: me.dodge ? me.dodge.t / 0.2 : me.swing });
  slash.visible = me.swing < 0.75 && !!run; if (slash.visible) { slash.position.set(me.x, 2.6, me.z); slash.rotation.set(-Math.PI / 2 + 0.12, me.yaw + 0.6 - me.swing * 1.4, 0); slash.material.opacity = 0.7 * (1 - me.swing / 0.75); }
}
function stepMate(dt) {
  if (!mate) return; const s = mateState; mate.root.visible = !hatch;
  s.bite = Math.min(1, s.bite + dt / 0.5); const biting = s.bite < 1, tx = biting ? s.tx + (me.x - s.tx) * 0.25 : me.x + Math.cos(me.yaw) * 3.4 + Math.sin(me.yaw) * 2.2, tz = biting ? s.tz + (me.z - s.tz) * 0.25 : me.z - Math.sin(me.yaw) * 3.4 + Math.cos(me.yaw) * 2.2;
  const dx = tx - s.x, dz = tz - s.z, d = Math.hypot(dx, dz), k = Math.min(1, dt * (biting ? 9 : 4.5)); s.x += dx * k; s.z += dz * k;
  s.move += ((d > 0.7 ? 1 : 0) - s.move) * Math.min(1, dt * 8); s.yaw = turn(s.yaw, d > 0.7 ? yawOf(dx, dz) : me.yaw, dt * 8);
  mate.root.position.set(s.x, 0.1 + (biting ? Math.sin(s.bite * Math.PI) * 1.4 : 0), s.z); mate.root.rotation.y = s.yaw; pose(mate, { t: T, move: s.move, act: biting ? "bite" : "idle", p: s.bite });
}
function stepEnts(dt) {
  for (const e of ents.values()) {
    const s = e.s, ox = e.x, oz = e.z, k = Math.min(1, dt * (e.kind === "boss" && e.act === "strike" ? 9 : 12)); e.x += (s.x - e.x) * k; e.z += (s.z - e.z) * k;
    const v = Math.hypot(e.x - ox, e.z - oz) / Math.max(dt, 0.001); e.move += (Math.min(1, v / 5) - e.move) * Math.min(1, dt * 8); if (s.d > 0) e.p = Math.min(1, e.p + dt / s.d); e.hit = Math.max(0, e.hit - dt * 5);
    if (s.dx !== undefined) e.yaw = turn(e.yaw, yawOf(s.dx, s.dz), dt * 9);
    const big = e.kind === "boss" ? 2.7 : e.kind === "crystal" ? 0.92 : 1, grow = Math.min(1, (T - e.born) * 2.2); e.model.root.scale.setScalar(big * grow); e.model.root.position.set(e.x, 0.1, e.z); if (e.kind !== "crystal") e.model.root.rotation.y = e.yaw;
    const guard = e.kind === "boss" && (snap.sub === "hunt" || snap.sub === "decision");
    e.model.flash(guard ? 0.25 + 0.15 * Math.sin(T * 6) : e.hit * 0.75); if (e.kind === "crystal") { e.model.mats.neon.color.setScalar(s.sealed ? 0.25 : 1); }
    pose(e.model, { t: T + s.id * 0.7, move: e.move, act: e.act, p: e.p, hit: e.hit, bossMove: e.bossMove });
  }
  for (const t of tele.values()) { t.t += dt; t.set(Math.min(1, t.t / t.warn)); }
  const target = run && snap ? nearest() : null; marker.visible = !!target; if (target) { marker.position.set(target.x, 0.3, target.z); marker.scale.setScalar(target.kind === "boss" ? 5 : 2.4); }
  for (const h of holos) { h.root.rotation.y = T * 0.9; pose(h, { t: T }); }
  for (const i of [0, 1]) { const g = run && places[run.egg].userData.gates[i]; if (g) { g.visible = !(snap?.gates[i]); } }
}
function stepFx(dt) {
  const m = new THREE.Matrix4();
  for (let i = 0; i < sparks.n; i++) { const p = sparks.v[i]; if (p.life <= 0) continue; p.life -= dt; p.vy -= 26 * dt; p.x += p.vx * dt; p.y = Math.max(0.2, p.y + p.vy * dt); p.z += p.vz * dt; const s = Math.max(0, p.life * 1.8); m.makeScale(s, s, s).setPosition(p.x, p.y, p.z); sparks.mesh.setMatrixAt(i, m); }
  sparks.mesh.instanceMatrix.needsUpdate = true;
  for (const f of floaters) { if (f.life <= 0) continue; f.life -= dt; if (f.life <= 0) { f.el.hidden = true; continue; } const p = project(f.x, f.y + (0.9 - f.life) * 3, f.z); f.el.style.transform = `translate(${p[0]}px,${p[1]}px) translate(-50%,-50%)`; f.el.style.opacity = Math.min(1, f.life * 3); }
}
const camNow = new THREE.Vector3(0, 12, 48), camLook = new THREE.Vector3();
function stepCam(dt) {
  let px, py, pz, lx, ly, lz;
  if (hatch) { const a = 0.75 + Math.sin(hatch.t * 0.4) * 0.12; [lx, ly, lz] = [LOB.nest[0], 3.4, LOB.nest[2]]; const d = innerWidth < innerHeight ? 17 : 12; px = lx - Math.sin(a) * d * 0.9; py = 6.5; pz = lz + Math.cos(a) * d; if (hatch.shown && innerWidth > innerHeight) ly += 0; }
  else {
    let d = innerWidth < innerHeight ? 23 : look.dist; const c = Math.cos(look.pitch), sx = Math.sin(look.yaw) * c, sz = Math.cos(look.yaw) * c;
    if (run) {
      const blocks = (x, z, r) => { const ax = x - me.x, az = z - me.z, l = Math.hypot(sx, sz), u = (ax * sx + az * sz) / (l * l); return u > 0 && u < d + r && Math.hypot(ax - sx * u, az - sz * u) < r + 1.4; };
      LAY.byEgg[run.egg].pillars.forEach((p, i) => places[run.egg].userData.pillars[i](blocks(p[0], p[1], p[2]) ? 0.16 : 1, dt));
      let boss = null; for (const e of ents.values()) if (e.kind === "boss") { boss = e; e.model.fade(blocks(e.x, e.z, 4) ? 0.25 : 1, dt); }
      // Sanftes Nachführen nur mit Ziel und nur ohne eigene Kamerabewegung
      if (input.cam) look.freeAt = T + 1.6;
      if (boss && snap && snap.sub !== "approach" && T > (look.freeAt ?? 0) && Math.hypot(boss.x - me.x, boss.z - me.z) > 5) look.yaw = turn(look.yaw, yawOf(boss.x - me.x, boss.z - me.z), dt * 0.9);
    }
    lx = me.x; ly = 3.6; lz = me.z; px = lx + sx * d; py = ly + Math.sin(look.pitch) * d; pz = lz + sz * d;
    if (!run) ly += 4.2;
  }
  const k = fadeAt === T || T < 0.2 ? 1 : 1 - Math.exp(-dt * 11); camNow.x += (px - camNow.x) * k; camNow.y += (py - camNow.y) * k; camNow.z += (pz - camNow.z) * k; camLook.lerp(v3.set(lx, ly, lz), k);
  shake = Math.max(0, shake - dt * 1.6); cam.position.copy(camNow); if (shake) { cam.position.x += Math.sin(T * 70) * shake * 0.8; cam.position.y += Math.cos(T * 83) * shake * 0.6; } cam.lookAt(camLook);
  sky.position.copy(cam.position); const f = hatch ? LOB.nest[2] : me.z, fx = hatch ? LOB.nest[0] : me.x; sun.target.position.set(fx, 0, f); sun.position.set(fx - 24, 46, f + (run ? -26 : 34));
}
const set = (el, t) => { if (el.textContent !== t) el.textContent = t; };
function hud() {
  const inRun = !!(run && snap), panelOn = P.classList.contains("on");
  $("#hp").hidden = !inRun; $("#act").hidden = !inRun || panelOn; $("#abort").hidden = !inRun || (panelOn && innerWidth < 621); $("#lobby").hidden = inRun || panelOn || !!hatch || !view;
  if (view) set($("#gold"), num(view.profile.gold) + " Gold"); set($("#goal"), hatch || (menu && !run) ? "" : goal());
  set($("#mode"), run || (panelOn && !hatch) ? "" : "Handyvorschau • Fortschritt nur auf diesem Gerät");
  const st = $("#stick"); if (input.stick) { st.className = "ui"; st.style.cssText = `display:block;left:${input.stick.x}px;top:${input.stick.y}px`; st.firstChild.style.transform = `translate(${input.x * 40}px,${input.y * 40}px)`; } else { st.className = "ui" + (inRun && !panelOn ? " idle" : ""); st.style.cssText = ""; st.firstChild.style.transform = ""; }
  if (inRun) {
    $("#hp i").style.transform = `scaleX(${snap.hp / snap.maxHp})`; set($("#hp span"), `♥ ${snap.hp} / ${snap.maxHp}`); $("#dodge i").style.transform = `scaleY(${Math.max(0, Math.min(1, (dodgeAt - T) / snap.dodgeMax))})`;
    const b = snap.entities.find((e) => e.kind === "boss"); $("#boss").hidden = !b || snap.sub === "approach"; if (b) { set($("#boss div"), Catalog.eggs[run.egg].boss); $("#boss i").style.transform = `scaleX(${b.hp / b.maxHp})`; set($("#boss span"), `${num(b.hp)} / ${num(b.maxHp)}`); set($("#boss small"), snap.sub === "hunt" ? "🛡 Geschützt, bis die Kristalle fallen" : snap.sub === "fight" ? "Weiße Marke: Kristallwahl bei 35 %" : ""); }
  } else {
    $("#boss").hidden = true;
    if (view && !hatch) { const first = !Object.keys(view.profile.forms).length, n = nearEgg(), e = n ?? selected.egg, v = view.eggs[e]; const d = Math.min(selected[e] ?? v.maxDepth, v.maxDepth); set($("#hint"), first ? "Betritt das Glut-Ei und hol deinen ersten Drachen." : !v.open ? v.why : !view.profile.equippedFormId ? "Rüste in der Sammlung deinen Begleiter aus." : ""); set($("#enter"), v.open ? `${Catalog.eggs[e].name} betreten${v.maxDepth > 1 ? " • Tiefe " + d : ""}` : `${Catalog.eggs[e].name} gesperrt`); $("#enter").disabled = !v.open; }
  }
  const h = $("#hurt"); if (+h.style.opacity > 0) h.style.opacity = Math.max(0, h.style.opacity - 0.04);
  if (toastAt && T > toastAt) { $("#toast").classList.remove("on"); toastAt = 0; } if (T - fadeAt > 0.06 && $("#fade").style.opacity !== "0") { $("#fade").style.transition = ""; $("#fade").style.opacity = 0; }
}
const flush = () => { while (inbox.length) receive(inbox.shift()); };
let last = 0, acc = 0, slow = 0, frames = 0, fpsT = 0;
function advance(dt) {
  T += dt; clock += dt; acc = Math.min(acc + dt, 0.3); stepMe(dt);
  while (acc >= Config.server.tick) { acc -= Config.server.tick; call("step", Config.server.tick); }
  flush(); stepMate(dt); stepEnts(dt); stepHatch(dt); stepFx(dt); stepCam(dt); hud();
  if (place === "lobby") places.lobby.userData.bosses.forEach((m, i) => pose(m, { t: T + i * 2 }));
}
function frame(now) {
  requestAnimationFrame(frame); const raw = (now - last) / 1000 || 0.016; last = now; if (window.__manual) return;
  advance(Math.min(raw, 0.1)); R.render(scene, cam);
  frames++; fpsT += raw; if (fpsT >= 1) { const f = frames / fpsT; if (fpsOn) $("#fps").textContent = `${f.toFixed(0)} FPS • ${R.info.render.calls} Aufrufe`; slow = f < 34 ? slow + 1 : 0; if (slow >= 3 && ratio > 0.8) { ratio = Math.max(0.8, ratio - 0.25); slow = 0; resize(); } frames = fpsT = 0; }
}
show("lobby"); call("addPlayer", 1, "me"); flush();
addEventListener("pagehide", () => call("removePlayer", 1));
window.__roy = { service, me, look, ents: () => ents, snap: () => snap, view: () => view, run: () => run, send, buy, flush, advance, render: () => R.render(scene, cam), info: R.info, req, mods: { ArenaLayout: "shared/ArenaLayout", RunSim: "server/RunSim", Config: "shared/Config" }, toLua, hatch: () => hatch, tele: () => tele, start };
requestAnimationFrame(frame);
