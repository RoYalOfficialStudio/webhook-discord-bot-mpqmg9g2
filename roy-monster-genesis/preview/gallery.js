// Kontrollblatt für Modelle und Szenen (nur Entwicklung)
import modules from "./build/modules.js";
import { loadModules, toLua, toJs } from "./runtime.js";
import { THREE, buildModel, buildStatic, makeSky } from "./render.js";
const req = loadModules(modules), C = req("shared/Creatures").h, S = req("shared/Scenes").h, A = req("shared/Anim").h;
const spec = (f, ...a) => toJs(C.get(f)(...a.map(toLua))[0]);
const R = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); R.setSize(innerWidth, innerHeight); document.body.append(R.domElement);
const mode = new URLSearchParams(location.search).get("m") || "beasts";
const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(50, innerWidth / innerHeight, 0.1, 1500);
const sun = new THREE.DirectionalLight(0xffe0b8, 2.8); sun.position.set(-20, 40, mode==='lobby'||mode==='beasts'||mode==='boss' ? 30 : -30); scene.add(sun, new THREE.HemisphereLight(0xb8aee0, 0x4a3a48, 2.4));
const pose = (m, s) => { const ls = toLua(s), out = toLua({}); A.get("pose")(toLua({ kind: m.spec.kind, egg: m.spec.egg, boss: m.spec.boss }), ls, out); m.apply(toJs(out)); };
if (mode === "beasts") {
  scene.background = new THREE.Color("#6d6280");
  let i = 0;
  for (const egg of ["glut", "frost", "shadow"]) for (const [body, heart] of [["wings", "vital"], ["wings", "storm"], ["armor", "vital"], ["armor", "storm"]]) {
    const m = buildModel(spec("beast", { egg, body, heart })); m.root.position.set((i % 4) * 7.4 - 11, 0, Math.floor(i / 4) * 8 - 8); m.root.rotation.y = Math.PI + (i % 4 === 1 || i % 4 === 3 ? 2.5 : 0.6); pose(m, { t: 1.2 }); scene.add(m.root); i++;
  }
  cam.position.set(0, 17, 26); cam.lookAt(0, 0, 0);
} else if (mode === "boss") {
  scene.background = new THREE.Color("#4d4460");
  ["glut", "frost", "shadow"].forEach((egg, i) => {
    const m = buildModel(spec("beast", { egg, boss: true })); m.root.scale.setScalar(2.6); m.root.position.set(i * 17 - 17, 0, -6); m.root.rotation.y = Math.PI + 0.35; pose(m, { t: 1, act: "windup", p: 0.7 }); scene.add(m.root);
    const n = buildModel(spec("minion", egg)); n.root.position.set(i * 17 - 20, 0, 6); n.root.rotation.y = Math.PI; pose(n, { t: 1 }); scene.add(n.root);
    const c = buildModel(spec("crystal", egg)); c.root.position.set(i * 17 - 13, 0, 5); pose(c, { t: 1 }); scene.add(c.root);
    const h = buildModel(spec("hatchEgg", egg)); h.root.position.set(i * 17 - 16.5, 0, 10); pose(h, { t: 1, open: i * 0.38 }); scene.add(h.root);
  });
  const h = buildModel(spec("hero")); h.root.position.set(4, 0, 10); h.root.rotation.y = 2.6; pose(h, { t: 1, move: 1 }); scene.add(h.root);
  cam.position.set(0, 12, 30); cam.lookAt(0, 4, 0);
} else {
  const mood = toJs(S.get("mood"))[mode], sky = makeSky(); sky.material.uniforms.top.value.set("#" + mood.skyTop); sky.material.uniforms.low.value.set("#" + mood.skyLow); scene.add(sky);
  scene.fog = new THREE.Fog("#" + mood.fog, mood.fogStart, mood.fogEnd); sun.color.set("#" + mood.sun);
  scene.add(buildStatic(toJs(mode === "lobby" ? S.get("buildLobby")()[0] : S.get("buildArena")(mode)[0])));
  const view = (new URLSearchParams(location.search).get("v") || "0,13,48,0,9,-10").split(",").map(Number);
  cam.position.set(...view.slice(0, 3)); cam.lookAt(...view.slice(3));
  if (mode === "lobby") for (const [egg, o] of Object.entries(toJs(S.get("lobby")).eggs)) { const m = buildModel(spec("beast", { egg, boss: true })); m.root.scale.setScalar(o.boss); m.root.position.set(o.x, o.y - o.boss * 2.6, o.z - o.w * 0.05); m.root.rotation.y = Math.PI; pose(m, { t: 1 }); scene.add(m.root); }
}
R.render(scene, cam); document.title = "ok " + R.info.render.calls + " calls " + R.info.render.triangles;
