// The Morcego icon: the USB radio stick is the bat. He hangs by his plug, wrapped in his wings, and the
// orange light is what he hears. Few, large, smooth shapes: if a detail does not read at 64 px, leave it out.
import bpy from 'bpy'
import { Geo, clamp, empty, hex, lerp, material, modifier, rad, table, unit, v3 } from './kit.js'
const D = bpy.data, C = bpy.context
const { add, sub, mul } = v3
const drop = (...names) => { for (const n of names) { const ob = D.objects.get(n); if (ob) D.objects.remove(ob) } }

// Everything he feels is in his eyes, ears and light.
// hi, low: lid heights in eye radii (1 is wide open, for hi; -1 for low), hi being the lower lid as we see him.
// slant tips the lid we see on top, - for a frown. squint pushes a cheek up into the eye.
// waves: how many signal waves are lit; they are drawn for the panel only, `pose({waves: true})`.
const CALM = { open: 1, hi: 1, low: -1, slant: 0, squint: 0, pupil: 0.6, gaze: [0, 0], ears: [0, 0], light: 1, waves: 1 }
export const MOODS = {
  asleep: { ...CALM, open: 0, shut: true, ears: [6, 6], light: 0, waves: 0 },
  awake: CALM,
  curious: { ...CALM, hi: 1, pupil: 0.6, gaze: [0.3, 0.16], ears: [-14, 26], waves: 0 },
  delighted: { ...CALM, hi: 0.46, squint: 0.6, pupil: 0.6, gaze: [0.02, -0.3], ears: [-14, -14], waves: 2 },
  grumpy: { ...CALM, low: -0.34, slant: -0.5, pupil: 0.46, gaze: [0, 0.22], ears: [34, 34], light: 0.45, waves: 0 },
  startled: { ...CALM, hi: 1, pupil: 0.24, ears: [-20, -20], light: 0, waves: 0 },
}

export const PALETTES = {
  purple: { wing: 0x7c49cf, deep: 0x37197f, inner: 0x9a68e6, innerDeep: 0x3d2093, ear: 0x9c6ae8, earDeep: 0x3f2290, body: 0x212129, sky: 0x46a6fb },
  orange: { wing: 0x3a3945, deep: 0x24232c, inner: 0xff7a3d, innerDeep: 0xb8441a, ear: 0xff8a52, earDeep: 0xb04a20, body: 0x24242c, sky: 0x86c6fa },
}

/// Tints a material along one of its object's axes: [axis, from, to, colour at from].
function fade(mat, [axis, from, to, color], base) {
  const nt = mat.node_tree, bsdf = Array.from(nt.nodes).find(n => n.type === 'BSDF_PRINCIPLED')
  const co = nt.nodes.new('ShaderNodeTexCoord'), xyz = nt.nodes.new('ShaderNodeSeparateXYZ'), range = nt.nodes.new('ShaderNodeMapRange'), ramp = nt.nodes.new('ShaderNodeValToRGB')
  nt.links.new(co.outputs.get('Object'), xyz.inputs[0])
  let value = xyz.outputs[axis]
  if (axis === 0) { const abs = nt.nodes.new('ShaderNodeMath'); abs.operation = 'ABSOLUTE'; nt.links.new(value, abs.inputs[0]); value = abs.outputs[0] }
  nt.links.new(value, range.inputs.get('Value'))
  range.inputs.get('From Min').default_value = from; range.inputs.get('From Max').default_value = to
  ramp.color_ramp.elements[0].color = hex(color); ramp.color_ramp.elements[1].color = hex(base)
  nt.links.new(range.outputs[0], ramp.inputs[0])
  nt.links.new(ramp.outputs[0], bsdf.inputs.get('Base Color'))
  return mat
}

function materials(p, light) {
  const satin = { Roughness: 0.62, 'Sheen Weight': 0.15, 'Sheen Roughness': 0.4 }
  return {
    body: material('U body', p.body, { Roughness: 0.4 }, { scale: [55, 55, 55], strength: 0.1, detail: 2, object: true }),
    wing: fade(material('U wing', p.wing, satin), [2, 2.2, -0.9, p.deep], p.wing), rib: material('U rib', p.wing, satin),
    inner: fade(material('U inner', p.inner, { Roughness: 0.65 }), [0, 1.2, 3.6, p.innerDeep], p.inner),
    ear: fade(material('U ear', p.ear, { Roughness: 0.65 }), [2, 0.25, 1.35, p.earDeep], p.ear),
    groove: material('U groove', 0x121217, { Roughness: 0.6 }), gold: material('U gold', 0xb07f34, { Metallic: 1, Roughness: 0.3 }),
    waveOff: material('U wave off', 0x5b5a69, { Roughness: 0.5 }), waveOn: material('U wave on', 0xff5a0a, { Roughness: 0.3, 'Emission Color': hex(0xff4d00), 'Emission Strength': 0.8 }),
    metal: material('U metal', 0xd4d5da, { Metallic: 1, Roughness: 0.34 }, { scale: [1.2, 90, 1], strength: 0.06, detail: 2 }),
    hole: material('U hole', 0x1d1a1c, { Roughness: 0.7 }),
    white: material('U white', 0xfaf7f0, { Roughness: 0.25, 'Coat Weight': 0.6 }), dark: material('U dark', 0x101016, { Roughness: 0.55 }),
    glint: material('U glint', 0xffffff, { 'Emission Color': [1, 1, 1, 1], 'Emission Strength': 1 }),
    line: material('U line', 0xf4f1ea, { Roughness: 0.4 }),
    ring: material('U ring', 0x15151a, { Roughness: 0.3 }),
    led: material('U light', light ? 0xff5208 : 0x2a1a16, { Roughness: 0.2, 'Coat Weight': 1, 'Emission Color': hex(0xff4d00), 'Emission Strength': light * 0.95 }),
  }
}

/// A slab with soft corners: rows of [t, z, half width, half depth, squareness].
function slab(rows, at = [0, 0]) {
  const row = table(rows)
  return (u, v) => {
    const [z, w, d, n] = row(v), a = u * Math.PI * 2, c = Math.cos(a), s = Math.sin(a), k = 2 / n
    return [at[0] + Math.sign(c) * Math.abs(c) ** k * w, at[1] + Math.sign(s) * Math.abs(s) ** k * d, z]
  }
}

const TALL = 0.8
// The stick: square shoulders under the plug, and a round head at the bottom.
const STICK = [[0, 2.62, 0.02, 0.02, 5], [0.03, 2.62, 1.12, 0.6, 5], [0.07, 2.5, 1.27, 0.72, 5], [0.3, 1.3, 1.36, 0.8, 4.6], [0.55, -0.2, 1.56, 0.92, 3.6], [0.72, -1.2, 1.7, 1.02, 2.8], [0.86, -2.0, 1.56, 0.98, 2.4], [0.92, -2.36, 1.2, 0.8, 2.2], [0.96, -2.58, 0.82, 0.58, 2.1], [0.985, -2.68, 0.42, 0.32, 2], [1, -2.7, 0.02, 0.02, 2]]
for (const row of STICK) if (row[1] > 0) row[1] *= TALL
const across = table(STICK.slice(1).map(([, z, w, d, n]) => [-z, w, d, n]))
const front = (x, z) => { const [w, d, n] = across(-z); return -d * Math.max(0, 1 - Math.min(1, Math.abs(x) / w) ** n) ** (1 / n) }

function plug(M) {
  const w = 0.95, d = 0.44, DOWN = 2.62 * (1 - TALL)
  new Geo().grid(128, 40, slab([[0, 2.4 - DOWN, w, d, 9], [0.7, 3.98 - DOWN, w, d, 9], [0.8, 4.08 - DOWN, w - 0.02, d - 0.02, 9], [0.86, 4.12 - DOWN, w - 0.07, d - 0.07, 9], [1, 4.12 - DOWN, 0.02, 0.02, 9]]), { closed: true, flip: true }).make('Plug', [M.metal])
  const holes = new Geo(), rims = new Geo()
  for (const s of [-1, 1]) {
    const at = (u, k = 1) => { const a = u * Math.PI * 2, c = Math.cos(a), e = Math.sin(a); return [s * 0.42 + Math.sign(c) * Math.abs(c) ** 0.25 * 0.19 * k, -d - 0.004, 3.36 - DOWN + Math.sign(e) * Math.abs(e) ** 0.25 * 0.16 * k] }
    holes.grid(48, 6, (u, v) => at(u, Math.max(1e-3, v)), { closed: true, flip: true })
    rims.tube(Array.from({ length: 64 }, (_, i) => at(i / 64)), 0.022, { closed: true, seg: 8 })
  }
  // Gold contacts behind the windows, and a collar where the shell meets the stick.
  const gold = new Geo()
  for (const s of [-1, 1]) gold.grid(1, 1, (u, v) => [s * 0.42 + (u - 0.5) * 0.15, -d - 0.012, 3.24 - DOWN + v * 0.2], { flip: true })
  gold.make('Contacts', [M.gold])
  new Geo().grid(128, 8, slab([[0, 2.55 - DOWN, w + 0.02, d + 0.02, 7], [0.3, 2.58 - DOWN, w + 0.1, d + 0.09, 6], [0.8, 2.68 - DOWN, w + 0.1, d + 0.09, 6], [1, 2.72 - DOWN, w + 0.01, d + 0.01, 7]]), { closed: true, flip: true }).make('Collar', [M.groove])
  holes.make('Holes', [M.hole])
  rims.make('Hole rims', [M.metal])
}

function thick(ob, t) { modifier(ob, 'Thick', 'SOLIDIFY', { thickness: t, offset: 0, material_offset: 0, material_offset_rim: 0 }); return ob }

// Wrapped: [t from the plug to the hem, half width, half depth, where the free edge lies (+ is his own side), height].
const WRAP = table(([[0, 1.36, 0.84, 1.12, 2.42], [0.12, 1.55, 0.98, 0.72, 1.98], [0.28, 1.84, 1.13, 0.08, 1.3], [0.4, 2.0, 1.2, -0.36, 0.76], [0.48, 2.08, 1.22, -0.4, 0.4], [0.57, 2.16, 1.24, -0.12, 0.0], [0.68, 2.22, 1.24, 0.42, -0.5], [0.86, 2.2, 1.18, 1.3, -1.3], [0.95, 2.12, 1.1, 1.72, -1.66], [1, 2.02, 1.02, 1.9, -1.8]]).map(([t, w, d, x, z]) => [t, w * (1 + 0.09 * t), d, x, z > 0 ? z * TALL : z]))
function wrapped(M) {
  for (const side of [-1, 1]) {
    const n = side < 0 ? 'L' : 'R', over = side < 0 ? 0.13 : 0
    const at = (q, t) => {
      const [w, d, x, z] = WRAP(t), from = Math.asin(clamp(x / w, -1, 1)), a = lerp(from, rad(150), q)
      // Two soft folds run from the shoulder to the hem.
      const bones = 0.022 * Math.sin(Math.PI * clamp(t * 0.95 + 0.03)) * [0.24, 0.46].reduce((sum, b) => sum + Math.exp(-(((q - b * (0.5 + 0.5 * t)) / 0.02) ** 2)), 0)
      const fold = 0.06 * Math.sin(Math.PI * clamp(t * 1.15)) * (Math.abs(((q * 2.6 + 0.1) % 1) - 0.5) * 2) ** 2.2
      const R = 1 + fold * clamp(q * 5) + bones, c = Math.cos(a)
      return [side * Math.sin(a) * w * R, -Math.sign(c) * Math.abs(c) ** 0.75 * d * R - over * clamp(1 - q * 1.6), z - 0.18 * Math.sin(Math.PI * clamp(q * 1.2)) * t ** 6]
    }
    thick(new Geo().grid(260, 110, at, { flip: side < 0 }).make('Wing ' + n, [M.wing]), 0.13)
    const edge = []
    for (let i = 0; i <= 120; i++) edge.push(at(0, i / 120))
    for (let i = 1; i <= 100; i++) edge.push(at(i / 100, 1))
    new Geo().tube(edge, 0.07, { seg: 16 }).make('Edge ' + n, [M.rib])
  }
}

// Open: [rib, angle, length] from his shoulders, which are down by his head.
const SPREAD = table([[0, -16, 2.6], [1, 18, 2.9], [2, 50, 2.8], [3, 97, 1.55]])
function spread(M) {
  for (const side of [-1, 1]) {
    const n = side < 0 ? 'L' : 'R', RIBS = 3
    const at = (q, t) => {
      const f = q * RIBS, near = Math.abs((f % 1) - 0.5) * 2, belly = 1 - near * near, arch = Math.sqrt(Math.max(0, 1 - near ** 2))
      const [deg, long] = SPREAD(f), u = t * (1 - 0.17 * arch), a = rad(deg + 8 * Math.sin(u * Math.PI)), w = u * long
      return [side * (1.2 + Math.cos(a) * w), 0.1 + 0.5 * Math.sin(u * Math.PI) + 0.24 * belly * Math.sin(u * Math.PI * 0.8) - 0.85 * u ** 2.4, -0.75 + Math.sin(a) * w]
    }
    thick(new Geo().grid(RIBS * 40, 56, at, { flip: side < 0 }).make('Wing ' + n, [M.inner]), 0.1)
    const edge = new Geo()
    edge.tube(Array.from({ length: RIBS * 50 + 1 }, (_, i) => at(i / (RIBS * 50) * 0.93, 1)), 0.052, { seg: 16 })
    for (let k = 0; k < RIBS; k++) edge.tube(Array.from({ length: 41 }, (_, i) => at(k / RIBS, i / 40)), t => lerp(0.11, 0.048, t), { seg: 16 })
    edge.make('Edge ' + n, [M.rib])
  }
}

function face(M, m, waves) {
  const r = 0.5, cz = -1.5, white = new Geo(), dark = new Geo(), glint = new Geo(), shut = new Geo()
  for (const side of [-1, 1]) {
    const cx = side * 0.67
    // Eye coordinates: x outwards, h towards the top of his head, which is down for us.
    const put = (x, h, lift) => { const X = cx + side * x * 0.92, Z = cz - h * 1.08; return [X, front(X, Z) - lift, Z] }
    if (m.shut) {
      shut.tube(Array.from({ length: 33 }, (_, i) => { const x = i / 16 - 1; return put(x * r * 0.86, r * (-0.3 + 0.42 * x * x), 0.02) }), t => 0.062 * Math.sin(Math.PI * clamp(t, 0.14, 0.86)) ** 0.5, { seg: 14 })
      continue
    }
    const hi = x => m.hi - m.squint * (1 - x * x), low = x => m.low + m.slant * x
    const disc = (geo, ox, oh, R, lift, dome) => geo.grid(64, 40, (u, v) => {
      const x = Math.sin((u - 0.5) * Math.PI) * R, half = Math.sqrt(Math.max(0, R * R - x * x)), X = ox + x
      const inside = Math.sqrt(Math.max(0, 1 - X * X))
      let top = Math.min(oh + half, hi(X), inside), bottom = Math.max(oh - half, low(X), -inside)
      if (bottom > top) bottom = top = clamp((bottom + top) / 2, -inside, inside)
      const h = lerp(bottom, top, v), rho = Math.min(1, Math.hypot(X, h))
      return put(X * r, h * r, lift + dome * Math.sqrt(1 - rho * rho))
    }, { flip: side < 0 })
    const gx = m.gaze[0] * side * -1 - 0.2, gh = m.gaze[1]
    disc(white, 0, 0, 1, 0.012, 0.1)
    disc(dark, gx, gh, m.pupil, 0.028, 0.1)
    disc(glint, gx - side * 0.18 * (m.pupil / 0.5), gh - 0.2 * (m.pupil / 0.5), 0.17 * (m.pupil / 0.5) ** 0.5, 0.04, 0.1)
  }
  if (m.shut) { shut.make('Closed eyes', [M.line]); drop('Eyes', 'Pupils', 'Glints') }
  else { white.make('Eyes', [M.white]); dark.make('Pupils', [M.dark]); glint.make('Glints', [M.glint]); drop('Closed eyes') }

  const lz = -0.56, y = front(0, lz)
  new Geo().cap([0, y + 0.035, lz], 0.15, [0, -1, 0], 90, { scale: [1, 0.5, 1] }).make('Light', [M.led])
  new Geo().tube(Array.from({ length: 48 }, (_, i) => { const a = i / 48 * Math.PI * 2; return [Math.cos(a) * 0.18, y, lz + Math.sin(a) * 0.18] }), 0.035, { closed: true, seg: 12 }).make('Light ring', [M.ring])

  let glow = D.objects.get('Glow')
  if (!glow) { glow = D.objects.new('Glow', D.lights.new('Glow', 'POINT')); C.scene.collection.objects.link(glow) }
  glow.location = [0, y - 0.24, lz]
  glow.data.color = [1, 0.28, 0.04]; glow.data.energy = 9 * m.light; glow.data.shadow_soft_size = 0.1

  // Two waves on each side of the light: the signal he is getting. And three grips under the plug.
  drop('Wave 1', 'Wave 2', 'Grips')
  if (!m.open) return
  if (waves) for (const k of [1, 2]) {
    const g = new Geo(), R = 0.24 + k * 0.2
    for (const side of [-1, 1]) g.tube(Array.from({ length: 25 }, (_, i) => { const a = rad(lerp(-1, 1, i / 24) * (k === 1 ? 34 : 27)), x = side * Math.cos(a) * R, z = lz + Math.sin(a) * R; return [x, front(x, z) - 0.004, z] }), 0.034, { seg: 12 })
    g.make('Wave ' + k, [m.waves >= k ? M.waveOn : M.waveOff])
  }
  const grips = new Geo()
  for (const z of [1.62, 1.42, 1.22]) grips.tube(Array.from({ length: 25 }, (_, i) => { const x = (i / 12 - 1) * 0.5; return [x, front(x, z) + 0.008, z] }), 0.034, { seg: 12 })
  grips.make('Grips', [M.groove])
}

function ears(M, m) {
  [-1, 1].forEach((side, i) => {
    const n = side < 0 ? 'L' : 'R', pivot = empty('Ear pivot ' + n), L = 1.75
    pivot.location = [side * 0.96, 0.05, -1.85]
    pivot.rotation_euler = [0, rad(180 - side * (27 + m.ears[i])), 0]
    const w = v => 0.8 * Math.max(0, 1 - v ** 1.9) ** 0.8 * (0.94 + 0.12 * v)
    const ear = (a, v) => [a * w(v) - side * 0.1 * v * v, -0.1 + 0.28 * (1 - a * a) * (1 - 0.5 * v) - 0.06 * v, L * v]
    thick(new Geo().grid(40, 60, (u, v) => ear(u * 2 - 1, 1 - (1 - v) ** 1.6), { flip: true }).make('Ear ' + n, [M.ear], pivot), 0.1)
    const edge = []
    for (let k = 0; k <= 60; k++) edge.push(ear(-1, 1 - (1 - k / 60) ** 1.6))
    for (let k = 59; k >= 0; k--) edge.push(ear(1, 1 - (1 - k / 60) ** 1.6))
    new Geo().tube(edge, 0.12, { seg: 18 }).make('Ear edge ' + n, [M.body], pivot)
    new Geo().grid(40, 40, (u, v) => { const p = ear((u * 2 - 1) * 1.02, 1 - (1 - v) ** 1.6); return [p[0], p[1] + 0.09, p[2]] }).make('Ear back ' + n, [M.body], pivot)
  })
}

export function pose({ mood = 'awake', palette = 'purple', waves = false } = {}) {
  const m = { ...CALM, ...(typeof mood === 'string' ? MOODS[mood] : mood) }, M = materials(PALETTES[palette], m.light)
  plug(M)
  new Geo().grid(144, 120, slab(STICK), { closed: true }).make('Stick', [M.body])
  if (m.open) { drop('Bones L', 'Bones R'); spread(M) } else wrapped(M)
  face(M, m, waves); ears(M, m)
}

export function camera() {
  const cam = C.scene.camera, below = rad(2), dist = 24, z = 0.0
  cam.location = [0, -Math.cos(below) * dist, z - Math.sin(below) * dist]
  cam.rotation_euler = [Math.PI / 2 + below, 0, 0]
  cam.data.lens = 36 * dist / 8.75
}

export function room({ wall = true, palette = 'purple' } = {}) {
  const put = (name, loc, size, power, color) => {
    let ob = D.objects.get(name)
    if (!ob) { ob = D.objects.new(name, D.lights.new(name, 'AREA')); C.scene.collection.objects.link(ob) }
    const d = mul(loc, -1)
    ob.location = loc
    ob.data.shape = 'RECTANGLE'; ob.data.size = size[0]; ob.data.size_y = size[1]
    ob.data.energy = power; ob.data.color = color
    ob.rotation_euler = [Math.atan2(Math.hypot(d[0], d[1]), -d[2]), 0, Math.atan2(d[1], d[0]) - Math.PI / 2]
  }
  put('Key', [-6, -11, 11], [8, 7], 2900, [1, 0.98, 0.95])
  put('Fill', [7, -14, -5], [10, 9], 330, [0.9, 0.94, 1])
  put('Rim L', [-11, -1, 3], [2, 9], 320, [1, 1, 1])
  put('Rim R', [11, -1, 1], [2, 9], 320, [0.9, 0.95, 1])
  const bg = C.scene.world.node_tree.nodes.get('Background')
  bg.inputs[0].default_value = [0.8, 0.88, 1, 1]
  bg.inputs[1].default_value = 0.5
  new Geo().grid(1, 1, (u, v) => [u * 60 - 30, 1.25, v * 60 - 30], { flip: true }).make('Wall', [material('U sky', PALETTES[palette].sky, { Roughness: 0.9 })]).hide_render = !wall
}
