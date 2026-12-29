// Shapes and materials for the Morcego icon. One unit is 100 px of the 1254 px sketches.
import bpy from 'bpy'
const D = bpy.data, C = bpy.context

export const lerp = (a, b, t) => a + (b - a) * t
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x))
export const rad = d => d * Math.PI / 180
const add = (a, b) => [a[0] + b[0], a[1] + b[1], a[2] + b[2]]
const sub = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
const mul = (a, s) => [a[0] * s, a[1] * s, a[2] * s]
const dot = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
const len = a => Math.hypot(...a)
export const unit = a => mul(a, 1 / (len(a) || 1))
export const v3 = { add, sub, mul, dot, cross, len }

/// Smooth interpolation through [t, value...] rows.
export function table(rows) {
  return t => {
    t = clamp(t, rows[0][0], rows[rows.length - 1][0])
    let i = 0
    while (i < rows.length - 2 && t > rows[i + 1][0]) i++
    const p0 = rows[Math.max(0, i - 1)], p1 = rows[i], p2 = rows[i + 1], p3 = rows[Math.min(rows.length - 1, i + 2)]
    const h = p2[0] - p1[0], u = (t - p1[0]) / h
    return p1.slice(1).map((_, k) => {
      const m1 = p2 === p0 ? 0 : (p2[k + 1] - p0[k + 1]) / (p2[0] - p0[0]) * h
      const m2 = p3 === p1 ? 0 : (p3[k + 1] - p1[k + 1]) / (p3[0] - p1[0]) * h
      const u2 = u * u, u3 = u2 * u
      return (2 * u3 - 3 * u2 + 1) * p1[k + 1] + (u3 - 2 * u2 + u) * m1 + (3 * u2 - 2 * u3) * p2[k + 1] + (u3 - u2) * m2
    })
  }
}

/// A geometry being collected: positions, faces and one UV per vertex.
export class Geo {
  constructor() { this.p = []; this.f = []; this.uv = []; this.m = [] }
  vert(p, uv = [0, 0]) { this.p.push(p); this.uv.push(uv); return this.p.length - 1 }
  face(ids, m = 0) { this.f.push(ids); this.m.push(m) }
  grid(nu, nv, at, { closed = false, m = 0, flip = false } = {}) {
    const base = this.p.length, cols = closed ? nu : nu + 1
    for (let i = 0; i < cols; i++) for (let j = 0; j <= nv; j++) this.vert(at(i / nu, j / nv), [i / nu, j / nv])
    const id = (i, j) => base + (closed ? i % nu : i) * (nv + 1) + j
    for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) {
      const q = [id(i, j), id(i, j + 1), id(i + 1, j + 1), id(i + 1, j)]
      this.face(flip ? q.reverse() : q, m)
    }
    return this
  }
  /// A round tube along `pts`; `r` is a number or a function of 0..1. Ends are domes.
  tube(pts, r, { seg = 20, closed = false, m = 0 } = {}) {
    const R = typeof r === 'function' ? r : () => r
    let path = pts.map((p, i) => [p, R(i / (pts.length - 1))])
    if (!closed) {
      const dome = (p, q, r0) => {
        const d = unit(sub(p, q)), out = []
        for (const a of [22, 45, 68, 86]) out.push([add(p, mul(d, r0 * Math.sin(rad(a)))), r0 * Math.cos(rad(a))])
        return out
      }
      const a = dome(pts[0], pts[1], path[0][1]).reverse()
      const b = dome(pts[pts.length - 1], pts[pts.length - 2], path[path.length - 1][1])
      path = [...a, ...path, ...b]
    }
    const n = path.length, base = this.p.length
    let normal = null, along = 0
    for (let i = 0; i < n; i++) {
      const prev = path[closed ? (i + n - 1) % n : Math.max(0, i - 1)][0], next = path[closed ? (i + 1) % n : Math.min(n - 1, i + 1)][0]
      const t = unit(sub(next, prev))
      if (!normal) normal = unit(cross(t, Math.abs(t[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0]))
      normal = unit(sub(normal, mul(t, dot(normal, t))))
      const bi = cross(t, normal)
      if (i) along += len(sub(path[i][0], path[i - 1][0]))
      for (let k = 0; k < seg; k++) {
        const a = k / seg * Math.PI * 2
        this.vert(add(path[i][0], add(mul(normal, Math.cos(a) * path[i][1]), mul(bi, Math.sin(a) * path[i][1]))), [along, k / seg])
      }
    }
    for (let i = 0; i < (closed ? n : n - 1); i++) for (let k = 0; k < seg; k++) {
      const j = (i + 1) % n, l = (k + 1) % seg
      this.face([base + i * seg + k, base + i * seg + l, base + j * seg + l, base + j * seg + k], m)
    }
    if (!closed) {
      this.face(Array.from({ length: seg }, (_, k) => base + seg - 1 - k), m)
      this.face(Array.from({ length: seg }, (_, k) => base + (n - 1) * seg + k), m)
    }
    return this
  }
  /// Part of a sphere around `axis`, up to `angle` degrees from it.
  cap(c, r, axis = [0, 0, 1], angle = 180, { m = 0, scale = [1, 1, 1], nu = 40, nv = 24 } = {}) {
    const z = unit(axis), x = unit(cross(z, Math.abs(z[1]) < 0.9 ? [0, 1, 0] : [1, 0, 0])), y = cross(z, x)
    return this.grid(nu, nv, (u, v) => {
      const a = u * Math.PI * 2, b = Math.max(1e-3, v * rad(angle))
      const d = add(add(mul(x, Math.cos(a) * Math.sin(b)), mul(y, Math.sin(a) * Math.sin(b))), mul(z, Math.cos(b)))
      return add(c, [d[0] * r * scale[0], d[1] * r * scale[1], d[2] * r * scale[2]])
    }, { closed: true, m })
  }
  /// Turned on a lathe: rows of [radius, z] around the Z axis, squashed by `sy`.
  lathe(rows, sy = 1, seg = 96, m = 0) {
    return this.grid(seg, rows.length - 1, (u, v) => {
      const [r, z] = rows[Math.round(v * (rows.length - 1))], a = u * Math.PI * 2
      return [Math.cos(a) * r, Math.sin(a) * r * sy, z]
    }, { closed: true, m })
  }
  make(name, mats, parent = null) {
    let ob = D.objects.get(name)
    if (!ob) { ob = D.objects.new(name, D.meshes.new(name)); C.scene.collection.objects.link(ob) }
    const uvs = []
    for (const f of this.f) {
      // Closed grids and tubes wrap: keep the last strip from running backwards across the texture.
      const u = f.map(i => this.uv[i]), hi = [0, 1].map(k => Math.max(...u.map(x => x[k])))
      for (const x of u) uvs.push(...[0, 1].map(k => hi[k] - x[k] > 0.5 && hi[k] <= 1 ? x[k] + 1 : x[k]))
    }
    bulk.mesh_upload({
      object: ob.name, smooth: true, uvs: new Float32Array(uvs),
      positions: new Float32Array(this.p.flat()), face_vertices: new Int32Array(this.f.flat()),
      face_sizes: new Int32Array(this.f.map(f => f.length)),
    })
    ob.data.materials.clear()
    for (const m of mats) ob.data.materials.append(m)
    ob.data.polygons.foreach_set('material_index', new Int32Array(this.m))
    ob.data.update()
    if (parent) ob.parent = parent
    return ob
  }
}

export function modifier(ob, name, type, props) {
  const m = ob.modifiers.get(name) ?? ob.modifiers.new(name, type)
  for (const [k, v] of Object.entries(props)) m[k] = v
  return m
}

export function empty(name) {
  let ob = D.objects.get(name)
  if (!ob) { ob = D.objects.new(name, null); C.scene.collection.objects.link(ob) }
  return ob
}

/// A colour as hex, to linear RGBA.
export function hex(h) {
  const c = [16, 8, 0].map(s => ((h >> s) & 255) / 255).map(x => x <= 0.04045 ? x / 12.92 : ((x + 0.055) / 1.055) ** 2.4)
  return [...c, 1]
}

/// Principled material. `bump` is {scale: [x, y, z], strength, detail} on UVs, or on the object if `object` is set.
export function material(name, color, props = {}, bump = null, tint = null) {
  let mat = D.materials.get(name)
  if (!mat) mat = D.materials.new(name)
  mat.use_nodes = true
  const nt = mat.node_tree
  nt.nodes.clear()
  const out = nt.nodes.new('ShaderNodeOutputMaterial'), bsdf = nt.nodes.new('ShaderNodeBsdfPrincipled')
  nt.links.new(bsdf.outputs.get('BSDF'), out.inputs.get('Surface'))
  bsdf.inputs.get('Base Color').default_value = hex(color)
  for (const [k, v] of Object.entries(props)) bsdf.inputs.get(k).default_value = v
  const noise = ({ scale, detail = 3, object = false }) => {
    const co = nt.nodes.new('ShaderNodeTexCoord'), map = nt.nodes.new('ShaderNodeMapping'), n = nt.nodes.new('ShaderNodeTexNoise')
    nt.links.new(co.outputs.get(object ? 'Object' : 'UV'), map.inputs.get('Vector'))
    map.inputs.get('Scale').default_value = scale
    n.inputs.get('Scale').default_value = 1
    n.inputs.get('Detail').default_value = detail
    nt.links.new(map.outputs.get('Vector'), n.inputs.get('Vector'))
    return n
  }
  if (tint) {
    const n = noise(tint), ramp = nt.nodes.new('ShaderNodeValToRGB'), els = ramp.color_ramp.elements
    els[0].position = 0.36; els[0].color = hex(tint.dark)
    els[1].position = 0.64; els[1].color = hex(color)
    nt.links.new(n.outputs.get('Fac') ?? n.outputs[0], ramp.inputs[0])
    nt.links.new(ramp.outputs.get('Color'), bsdf.inputs.get('Base Color'))
  }
  if (bump) {
    const n = noise(bump), b = nt.nodes.new('ShaderNodeBump')
    b.inputs.get('Strength').default_value = bump.strength
    b.inputs.get('Distance').default_value = bump.distance ?? 0.02
    nt.links.new(n.outputs.get('Fac') ?? n.outputs[0], b.inputs.get('Height'))
    nt.links.new(b.outputs.get('Normal'), bsdf.inputs.get('Normal'))
  }
  return mat
}
