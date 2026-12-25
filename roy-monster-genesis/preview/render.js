// Zeichnet die gemeinsamen Bauteildaten mit three.js.
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";

const D = Math.PI / 180;
const base = {};
base.Block = new THREE.BoxGeometry(1, 1, 1).toNonIndexed();
base.Ball = new THREE.IcosahedronGeometry(0.5, 2);
{ const p = base.Ball.attributes.position, n = base.Ball.attributes.normal; for (let i = 0; i < p.count; i++) { const v = new THREE.Vector3().fromBufferAttribute(p, i).normalize(); n.setXYZ(i, v.x, v.y, v.z); } }
base.Cyl = new THREE.CylinderGeometry(0.5, 0.5, 1, 14).toNonIndexed();
{
  const v = [[-0.5, -0.5, -0.5], [0.5, -0.5, -0.5], [0.5, -0.5, 0.5], [-0.5, -0.5, 0.5], [0.5, 0.5, 0.5], [-0.5, 0.5, 0.5]];
  const f = [[0, 1, 2], [0, 2, 3], [3, 2, 4], [3, 4, 5], [0, 5, 4], [0, 4, 1], [1, 4, 2], [0, 3, 5]];
  const g = new THREE.BufferGeometry();
  g.setAttribute("position", new THREE.Float32BufferAttribute(f.flat().flatMap((i) => v[i]), 3));
  g.computeVertexNormals();
  g.setAttribute("uv", new THREE.Float32BufferAttribute(new Array(f.length * 6).fill(0), 2));
  base.Wedge = g;
}
const m4 = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), col = new THREE.Color();
const rough = { Grass: 0.1, Slate: 0.09, Basalt: 0.08, Wood: 0.08, Ice: 0.05, Snow: 0.03, Fabric: 0.07 };
let salt = 1;
const rand = () => ((salt = (salt * 16807) % 2147483647) / 2147483647);

function bake(p) {
  const g = base[p.s].clone();
  g.deleteAttribute("uv");
  q.setFromEuler(e.set(p.rx * D, p.ry * D, p.rz * D, "YXZ"));
  m4.compose(new THREE.Vector3(p.x, p.y, p.z), q, new THREE.Vector3(p.sx, p.sy, p.sz));
  g.applyMatrix4(m4);
  col.set("#" + p.c);
  const n = g.attributes.position.count, c = new Float32Array(n * 3), j = rough[p.m] || 0;
  for (let i = 0; i < n; i += 3) {
    const k = 1 + (rand() - 0.5) * 2 * j;
    for (let t = 0; t < 3; t++) { c[(i + t) * 3] = col.r * k; c[(i + t) * 3 + 1] = col.g * k; c[(i + t) * 3 + 2] = col.b * k; }
  }
  g.setAttribute("color", new THREE.BufferAttribute(c, 3));
  return g;
}
const bucketOf = (p) => (p.gate ? "gate" + p.gate : p.tip ? "tip" : p.m === "Neon" ? "neon" : p.t > 0 || p.m === "Glass" ? "glass" : p.m === "Metal" ? "metal" : "lit");
const make = {
  lit: () => new THREE.MeshLambertMaterial({ vertexColors: true }),
  metal: () => new THREE.MeshPhongMaterial({ vertexColors: true, shininess: 70, specular: 0x8a7a55 }),
  neon: () => new THREE.MeshBasicMaterial({ vertexColors: true }),
  tip: () => new THREE.MeshBasicMaterial({ vertexColors: true }),
  glass: () => new THREE.MeshPhongMaterial({ vertexColors: true, transparent: true, opacity: 0.78, shininess: 90, specular: 0xffffff, side: THREE.DoubleSide }),
  gate1: () => new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, opacity: 0.7 }),
  gate2: () => new THREE.MeshBasicMaterial({ vertexColors: true, transparent: true, opacity: 0.7 }),
};
const shared = Object.fromEntries(Object.keys(make).map((k) => [k, make[k]()]));

const haloTex = (() => {
  const c = document.createElement("canvas"); c.width = c.height = 64;
  const x = c.getContext("2d"), g = x.createRadialGradient(32, 32, 0, 32, 32, 32);
  g.addColorStop(0, "rgba(255,255,255,.85)"); g.addColorStop(0.35, "rgba(255,255,255,.28)"); g.addColorStop(1, "rgba(255,255,255,0)");
  x.fillStyle = g; x.fillRect(0, 0, 64, 64);
  return new THREE.CanvasTexture(c);
})();
export function halo(color, size, opacity = 0.6) {
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: haloTex, color, transparent: true, opacity, blending: THREE.AdditiveBlending, depthWrite: false, fog: false }));
  s.scale.setScalar(size);
  return s;
}
function meshes(parts, mats) {
  const by = {};
  for (const p of parts) (by[bucketOf(p)] ||= []).push(bake(p));
  return Object.entries(by).map(([k, gs]) => {
    const m = new THREE.Mesh(mergeGeometries(gs), mats[k]);
    m.userData.bucket = k;
    m.castShadow = k === "lit" || k === "metal";
    m.receiveShadow = m.castShadow;
    return m;
  });
}
// Blendet verdeckende Dinge weich aus
function fader(mats) {
  let now = 1;
  return (want, dt) => { if (now === want) return; now += Math.sign(want - now) * Math.min(Math.abs(want - now), dt * 4); for (const m of Object.values(mats)) { m.userData.o ??= m.opacity; m.userData.t ??= m.transparent; m.opacity = m.userData.o * now; if (m.transparent !== (m.userData.t || now < 1)) { m.transparent = m.userData.t || now < 1; m.needsUpdate = true; } } };
}
// Unbewegliche Szene: wenige Zeichenaufrufe
export function buildStatic(spec) {
  salt = 99;
  const g = new THREE.Group(), pillars = [];
  for (const m of meshes(spec.parts.filter((p) => !p.pillar), shared)) g.add(m);
  for (const p of spec.parts) if (p.pillar) (pillars[p.pillar - 1] ||= []).push(p);
  g.userData.pillars = pillars.map((parts) => { const mats = Object.fromEntries(Object.keys(make).map((k) => [k, make[k]()])); for (const m of meshes(parts, mats)) g.add(m); return fader(mats); });
  for (const p of spec.parts) if (p.light) { const h = halo("#" + p.c, p.light * 7 + Math.max(p.sx, p.sy) * 0.8, 0.5); h.position.set(p.x, p.y, p.z + (p.light > 1 ? p.sz : 0)); g.add(h); }
  g.userData.gates = [1, 2].map((i) => g.children.find((c) => c.userData.bucket === "gate" + i));
  return g;
}
// Bewegliches Modell: eine Gruppe je Gelenk
export function buildModel(spec, o = {}) {
  salt = 7;
  const root = new THREE.Group(), joints = {}, mats = {};
  for (const k of ["lit", "metal", "neon", "tip", "glass"]) mats[k] = o.silhouette ? new THREE.MeshBasicMaterial({ color: o.silhouette }) : o.hologram ? new THREE.MeshBasicMaterial({ color: o.hologram, transparent: true, opacity: 0.42, blending: THREE.AdditiveBlending, depthWrite: false }) : make[k]();
  joints.root = { base: root, pose: root };
  for (const name of spec.order) {
    const j = spec.joints[name], b = new THREE.Group(), p = new THREE.Group();
    b.position.set(j.x, j.y, j.z); b.rotation.set(j.rx * D, j.ry * D, j.rz * D, "YXZ"); p.rotation.order = "YXZ";
    b.add(p); (joints[j.parent] ?? joints.root).pose.add(b);
    joints[name] = { base: b, pose: p };
  }
  const per = {};
  for (const p of spec.parts) (per[p.j] ||= []).push(p);
  const halos = [];
  for (const [j, parts] of Object.entries(per)) {
    for (const m of meshes(parts, mats)) joints[j].pose.add(m);
    const g = parts.filter((p) => p.glow);
    if (g.length && !o.silhouette && !o.hologram) {
      const h = halo("#" + g[0].c, Math.max(...g.map((p) => Math.max(p.sx, p.sy))) * 2.6, 0.5);
      h.position.set(g[0].x, g[0].y, g[0].z); h.userData.tip = !!g[0].tip; h.userData.size = h.scale.x;
      joints[j].pose.add(h); halos.push(h);
    }
  }
  return {
    root, spec, mats, halos, fade: fader(mats),
    apply(out) {
      for (const [name, v] of Object.entries(out)) {
        const j = joints[name];
        if (!j || typeof v !== "object") continue;
        j.pose.rotation.set(v.rx * D, v.ry * D, v.rz * D); j.pose.position.set(v.x, v.y, v.z);
      }
      for (const h of halos) { const k = h.userData.tip ? 0.6 + (out.tipGlow || 0) * 1.1 : 0.8 + (out.glow || 0) * 0.45; h.scale.setScalar(h.userData.size * k); }
      if (out.coreScale !== undefined && joints.core) { joints.core.base.visible = out.coreScale > 0.02; joints.core.base.scale.setScalar(Math.max(out.coreScale, 0.01)); }
    },
    flash(k) { for (const n of ["lit", "metal", "glass"]) mats[n].emissive?.setRGB(k, k * 0.85, k * 0.7); },
    dispose() { root.traverse((c) => { if (c.isMesh) c.geometry.dispose(); }); for (const m of Object.values(mats)) m.dispose(); root.removeFromParent(); },
  };
}
export function makeSky() {
  const mat = new THREE.ShaderMaterial({
    side: THREE.BackSide, depthWrite: false, fog: false,
    uniforms: { top: { value: new THREE.Color() }, low: { value: new THREE.Color() }, stars: { value: 1 } },
    vertexShader: "varying vec3 d;void main(){d=normalize(position);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}",
    fragmentShader: "varying vec3 d;uniform vec3 top,low;uniform float stars;float h(vec3 p){return fract(sin(dot(floor(p),vec3(12.9,78.2,37.7)))*43758.5);}void main(){vec3 n=normalize(d);float k=smoothstep(-.25,.62,n.y);vec3 c=mix(low,top,k);vec3 g=n*150.;float s=step(.9975,h(g))*(1.-smoothstep(.15,.45,length(fract(g)-.5)));c+=s*stars*smoothstep(.45,.9,k);gl_FragColor=vec4(c,1.);\n#include <colorspace_fragment>\n}",
  });
  return new THREE.Mesh(new THREE.SphereGeometry(700, 24, 16), mat);
}
// Umriss einer Warnfläche in Bodenkoordinaten
export function telegraphMesh(t) {
  const outline = [], hole = [];
  const arc = (list, r, a0, a1, n) => { for (let i = 0; i <= n; i++) { const a = a0 + (a1 - a0) * i / n; list.push([Math.cos(a) * r, Math.sin(a) * r]); } };
  const dir = Math.atan2(t.dz ?? 0, t.dx ?? 1), half = (t.half ?? 0) * D;
  if (t.shape === "circle") arc(outline, t.r, 0, Math.PI * 2, 36);
  else if (t.shape === "cone") { outline.push([0, 0]); arc(outline, t.r, dir - half, dir + half, 18); }
  else if (t.shape === "line") for (const [u, v] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const l = u < 0 ? 0 : t.len; outline.push([t.dx * l - t.dz * v * t.half, t.dz * l + t.dx * v * t.half]); }
  else { arc(outline, t.r, dir + half, dir + Math.PI * 2 - half, 44); arc(outline, t.inner, dir + Math.PI * 2 - half, dir + half, 32); }
  const shape = new THREE.Shape(outline.map(([x, z]) => new THREE.Vector2(x, -z)));
  const geo = new THREE.ShapeGeometry(shape); geo.rotateX(-Math.PI / 2);
  const g = new THREE.Group();
  const mk = (op) => new THREE.Mesh(geo, new THREE.MeshBasicMaterial({ color: 0xff3b1f, transparent: true, opacity: op, depthWrite: false, side: THREE.DoubleSide }));
  const back = mk(0.26), fill = mk(0.42); fill.position.y = 0.03;
  // Heller Rand als schmales Band
  const pos = [], idx = [];
  outline.forEach(([x, z], i) => { const [a, b] = outline[(i + 1) % outline.length], dx = a - x, dz = b - z, l = Math.hypot(dx, dz) || 1, w = 0.16; const nx = -dz / l * w, nz = dx / l * w; const k = pos.length / 3; pos.push(x + nx, 0.06, z + nz, x - nx, 0.06, z - nz, a + nx, 0.06, b + nz, a - nx, 0.06, b - nz); idx.push(k, k + 1, k + 2, k + 1, k + 3, k + 2); });
  const eg = new THREE.BufferGeometry(); eg.setAttribute("position", new THREE.Float32BufferAttribute(pos, 3)); eg.setIndex(idx);
  const edge = new THREE.Mesh(eg, new THREE.MeshBasicMaterial({ color: 0xfff0c8, side: THREE.DoubleSide, transparent: true, depthWrite: false }));
  g.add(back, fill, edge); g.position.set(t.x, 0.28, t.z); g.renderOrder = 3;
  return { g, set(p) { if (t.shape === "ring") fill.material.opacity = p * 0.6; else fill.scale.setScalar(Math.max(0.02, p)); edge.material.opacity = 0.55 + 0.45 * Math.abs(Math.sin(p * 14)); }, dispose() { geo.dispose(); eg.dispose(); for (const c of g.children) c.material.dispose(); g.removeFromParent(); } };
}
export { THREE };
