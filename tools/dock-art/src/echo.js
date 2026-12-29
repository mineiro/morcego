// Echo: mirrored equalizer wings, with the last short bar turned out at the tip.
import bpy from 'bpy'
import { Geo, hex, material, rad } from './kit.js'

// Sweep a rounded bevel around an oblong face. The two long rails share
// normals with the semicircular ends; each wing is one mesh of closed solids.
function bar(g, side, x, y, z, length, width, angle) {
  const radius = width / 2, straight = length / 2 - radius
  const depth = radius * 0.92, bevel = radius * 0.38
  const c = Math.cos(rad(angle)), s = Math.sin(rad(angle))
  let prev
  for (const end of [-1, 1]) for (let j = 0; j <= 8; j++) {
    const a = (end < 0 ? 8 - j : j) * Math.PI / 16
    const r = radius - bevel * (1 - Math.cos(a))
    const d = end * (depth - bevel * (1 - Math.sin(a)))
    const ring = []
    for (const half of [0, 1]) for (let k = 0; k <= 20; k++) {
      const t = (half + k / 20) * Math.PI
      const u = r * Math.cos(t), v = r * Math.sin(t) + (half ? -straight : straight)
      ring.push(g.vert([side * (x + u * c - v * s), y + d, z + u * s + v * c]))
    }
    const face = ids => g.face(side < 0 ? ids.reverse() : ids)
    if (!prev) face(ring.slice())
    else for (let i = 0; i < ring.length; i++) {
      const next = (i + 1) % ring.length
      face([prev[i], ring[i], ring[next], prev[next]])
    }
    prev = ring
    if (end === 1 && j === 8) face(ring.slice().reverse())
  }
}

function violet(awake) {
  const m = material('Echo violet', 0x7134c8, {
    Roughness: 0.36, 'Coat Weight': 0.18, 'Emission Strength': awake ? 0.31 : 0.095,
  })
  const nt = m.node_tree, bsdf = nt.nodes.get('Principled BSDF')
  const co = nt.nodes.new('ShaderNodeTexCoord'), xyz = nt.nodes.new('ShaderNodeSeparateXYZ')
  const ramp = nt.nodes.new('ShaderNodeValToRGB')
  const stops = ramp.color_ramp.elements
  stops[0].color = hex(awake ? 0x2c086b : 0x28184c)
  stops[1].color = hex(awake ? 0xa86eff : 0x8761c4)
  stops.new(0.42).color = hex(awake ? 0x5722ac : 0x482685)
  nt.links.new(co.outputs.get('Generated'), xyz.inputs[0])
  nt.links.new(xyz.outputs.get('Z'), ramp.inputs[0])
  for (const socket of ['Base Color', 'Emission Color']) nt.links.new(ramp.outputs[0], bsdf.inputs.get(socket))
  return m
}

export function style(awake) {
  material('U sky', 0x101119, { Roughness: 0.96, 'Specular IOR Level': 0.025 })
  material('U body', 0x30303a, { Roughness: 0.48 },
    { scale: [55, 55, 55], strength: 0.1, detail: 2, object: true })
  const purple = violet(awake)
  for (const side of [-1, 1]) {
    const suffix = side < 0 ? ' L' : ' R', g = new Geo()
    const lengths = awake ? [4.04, 3.72, 3.05, 2.38, 1.7, 1.04] : [3.75, 3.46, 2.94, 2.38, 1.72, 1.08]
    lengths.forEach((length, i) => {
      if (awake) bar(g, side, 1.58 + i * 0.365, 0.05 + i * 0.04, -i * 0.038, length, 0.286, 0)
      else bar(g, side, 1.54 + i * 0.263, 0.2 + i * 0.106, -0.58 - i * 0.07, length, 0.214, 10)
    })
    if (awake) bar(g, side, 3.79, 0.28, -0.42, 0.59, 0.225, 26)
    else bar(g, side, 3.2, 0.85, -1.16, 0.56, 0.19, 30)
    const wing = g.make('Wing' + suffix, [purple])
    wing.modifiers.clear()
    const edge = bpy.data.objects.get('Edge' + suffix)
    if (edge) bpy.data.objects.remove(edge, { do_unlink: true })
  }
}
