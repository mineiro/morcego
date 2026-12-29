import bpy from 'bpy'
import { Geo, hex, material, unit, v3 } from './kit.js'

const D = bpy.data, C = bpy.context
const { add, sub, mul, len, cross } = v3

function felt(name, dark, light, tint) {
  const props = {
    Roughness: 0.91, 'Specular IOR Level': 0.16,
    'Sheen Weight': 0.72, 'Sheen Roughness': 0.39, 'Sheen Tint': hex(tint),
  }
  const mat = material(name, light, props,
    { object: true, scale: [47, 46, 31], strength: 0.41, distance: 0.032, detail: 2 },
    { object: true, scale: [43, 41, 22], dark, detail: 3 })
  if (name !== 'U wing' && name !== 'U inner') return

  // Keep the master's darker shoulder and lighter hem under the heather.
  const nt = mat.node_tree
  const nodes = Array.from(nt.nodes)
  const color = nodes.find(n => n.type === 'VALTORGB').outputs[0]
  const base = nodes.find(n => n.type === 'BSDF_PRINCIPLED').inputs.get('Base Color')
  const xyz = nt.nodes.new('ShaderNodeSeparateXYZ')
  const range = nt.nodes.new('ShaderNodeMapRange')
  const mix = nt.nodes.new('ShaderNodeMixRGB')
  const folded = name === 'U wing'
  nt.links.new(nodes.find(n => n.type === 'TEX_COORD').outputs.get('Object'), xyz.inputs[0])
  let axis = xyz.outputs[folded ? 2 : 0]
  if (!folded) {
    const abs = nt.nodes.new('ShaderNodeMath')
    abs.operation = 'ABSOLUTE'
    nt.links.new(axis, abs.inputs[0])
    axis = abs.outputs[0]
  }
  nt.links.new(axis, range.inputs[0])
  range.inputs.get('From Min').default_value = folded ? 1.9 : 1.3
  range.inputs.get('From Max').default_value = folded ? -1.5 : 3.9
  range.inputs.get('To Min').default_value = 0.38
  range.inputs.get('To Max').default_value = 1.18
  mix.blend_type = 'MULTIPLY'
  mix.inputs[0].default_value = 1
  nt.links.new(color, mix.inputs[1])
  nt.links.new(range.outputs[0], mix.inputs[2])
  nt.links.new(mix.outputs[0], base)
}

function positions(mesh) {
  const p = new Float32Array(mesh.vertices.length * 3)
  mesh.vertices.foreach_get('co', p)
  return i => [p[i*3], p[i*3+1], p[i*3+2]]
}

// Use the front of each ring in usb.js's 16-sided piping. Skip dome caps,
// resampling at constant stitch length even where the ribs taper.
function seam(g, edge, awake) {
  const point = positions(edge.data)
  let start = 4
  for (const count of awake ? [151, 41, 41, 41] : [221]) {
    const path = []
    for (let i = start; i < start + count; i++) {
      let front = point(i*16)
      for (let j = 1; j < 16; j++) {
        const p = point(i*16+j)
        if (p[1] < front[1]) front = p
      }
      path.push(front)
    }
    let next = 0.06, prev = null
    for (let i = 1; i < count; i++) {
      const a = path[i-1], d = sub(path[i], a), span = len(d)
      while (next < span) {
        const p = add(a, mul(d, next/span))
        if (prev) {
          const mid = add(mul(add(prev, p), 0.5), [0, -0.012, 0])
          g.tube([prev, mid, p], 0.011, { seg: 6 })
        }
        next += prev ? 0.057 : 0.083
        prev = prev ? null : p
      }
      next -= span
    }
    start += count + 8
  }
}

// Sparse, tapered lint on the evaluated surface, including the solidified
// wing hems. Denser at grazing angles; let the shader carry the face detail.
function nap(ob, mat, random) {
  const mesh = ob.evaluated_get(C.evaluated_depsgraph_get()).data
  const point = positions(mesh), indices = new Int32Array(mesh.loop_triangles.length * 3)
  mesh.loop_triangles.foreach_get('vertices', indices)
  const pos = []
  for (let i = 0; i < indices.length; i += 3) {
    const a = point(indices[i]), u = sub(point(indices[i+1]), a), v = sub(point(indices[i+2]), a)
    const area = cross(u, v), n = unit(area)
    if (n[1] > 0.28) continue
    const count = Math.floor(len(area) * (240 + 1150 * (1 - Math.abs(n[1])) ** 2) + random())
    for (let k = 0; k < count; k++) {
      let x = random(), y = random()
      if (x+y > 1) { x = 1-x; y = 1-y }
      const p = add(a, add(mul(u, x), mul(v, y)))
      if (ob.name === 'Stick' && p[1] < 0 &&
          (Math.hypot(Math.abs(p[0])-0.67, p[2]+1.5) < 0.57 || Math.hypot(p[0], p[2]+0.56) < 0.23)) continue
      const tangent = unit(cross(n, [random()-0.5, random()-0.5, random()-0.5]))
      const tip = add(p, add(mul(n, 0.009 + random()*0.034), mul(tangent, 0.018 + random()*0.047)))
      const width = mul(unit(cross(sub(tip, p), [0, 1, 0])), 0.0045)
      const root = sub(p, mul(n, 0.003))
      pos.push(...sub(root, width), ...add(root, width), ...tip)
    }
  }
  const name = 'Fuzz ' + ob.name
  let fibers = D.objects.get(name)
  if (!fibers) {
    fibers = D.objects.new(name, D.meshes.new(name))
    C.scene.collection.objects.link(fibers)
  }
  fibers.parent = ob
  bulk.mesh_upload({ object: name, positions: new Float32Array(pos),
    face_vertices: Int32Array.from({length: pos.length/3}, (_, i) => i),
    face_sizes: new Int32Array(pos.length/9).fill(3) })
  fibers.data.materials.clear()
  fibers.data.materials.append(mat)
}

export function style(awake) {
  material('U sky', 0x50a7ef, { Roughness: 0.9 })
  felt('U body', 0x1a1821, 0x39323b, 0xc7a797)
  felt('U ear', 0x732da1, 0xb46bdf, 0xf2b5ff)
  felt(awake ? 'U inner' : 'U wing', 0x4f1e7c, 0x943ec3, 0xf7affe)
  felt('U rib', 0x592184, 0xb45cde, 0xf7affe)
  const charcoal = material('Fuzz charcoal', 0x554953, { Roughness: 1 })
  const violet = material('Fuzz violet', 0xb260d9, { Roughness: 1 })
  const thread = material('Fuzz thread', 0xe4aff9, { Roughness: 0.75 })
  const stitches = new Geo()
  let seed = 731
  const random = () => (seed = seed * 16807 % 2147483647) / 2147483647
  C.view_layer.update()
  nap(D.objects.get('Stick'), charcoal, random)
  for (const side of [' L', ' R']) {
    const edge = D.objects.get('Edge' + side)
    seam(stitches, edge, awake)
    nap(D.objects.get('Ear edge' + side), charcoal, random)
    nap(D.objects.get('Wing' + side), violet, random)
    nap(edge, violet, random)
  }
  stitches.make('Fuzz stitches', [thread])
}
