// Clear violet radio. Apply after usb.pose(), camera() and room().
import { Geo, hex, material, modifier } from './kit.js'

// Let light reach the circuit board through the moulding without relying on caustics.
function resin(name, tint, transmission, rough, shadow) {
  const mat = material(name, tint, {
    Roughness: rough, IOR: 1.46, 'Transmission Weight': transmission,
    'Coat Weight': 0.38, 'Coat Roughness': 0.14,
  })
  const nt = mat.node_tree
  const bsdf = Array.from(nt.nodes).find(n => n.type === 'BSDF_PRINCIPLED')
  const out = Array.from(nt.nodes).find(n => n.type === 'OUTPUT_MATERIAL')
  const path = nt.nodes.new('ShaderNodeLightPath'), mix = nt.nodes.new('ShaderNodeMixShader')
  const clear = nt.nodes.new('ShaderNodeBsdfTransparent')
  clear.inputs[0].default_value = hex(shadow)
  nt.links.new(path.outputs.get('Is Shadow Ray'), mix.inputs[0])
  nt.links.new(bsdf.outputs[0], mix.inputs[1])
  nt.links.new(clear.outputs[0], mix.inputs[2])
  nt.links.new(mix.outputs[0], out.inputs[0])
}

function receiver() {
  const mats = [
    material('G solder mask', 0x302053, { Roughness: 0.34 }),
    material('G ceramic', 0x171328, { Roughness: 0.47 }),
    material('G tin', 0xb7a7c6, { Metallic: 0.64, Roughness: 0.32 }),
    material('G enamel wire', 0xf58a43, { Metallic: 0.55, Roughness: 0.28 }),
    material('G etched copper', 0xbb7656, { Metallic: 0.38, Roughness: 0.44 }),
  ]
  const parts = new Geo(), wires = new Geo()
  // Extrude towards the viewer from the board plane.
  function box(x, z, w, h, depth, m, y = -0.28) {
    const ids = []
    for (const v of [y, y - depth]) for (const [i, j] of [[-1,-1],[1,-1],[1,1],[-1,1]])
      ids.push(parts.vert([x + i * w / 2, v, z + j * h / 2]))
    for (const face of [[3,2,1,0],[4,5,6,7],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]])
      parts.face(face.map(i => ids[i]), m)
  }
  const outline = [[-1.06, 1.94]]
  for (let i = 0; i <= 32; i++) {
    const a = i * Math.PI / 32
    outline.push([-1.06 * Math.cos(a), -1.76 - 0.6 * Math.sin(a)])
  }
  outline.push([1.06, 1.94])
  const back = outline.map(([x,z]) => parts.vert([x,-0.16,z]))
  const front = outline.map(([x,z]) => parts.vert([x,-0.28,z]))
  parts.face([...back].reverse())
  parts.face(front)
  for (let i = 0; i < front.length; i++) {
    const j = (i+1) % front.length
    parts.face([back[i],back[j],front[j],front[i]])
  }
  box(0, 0.86, 0.46, 0.62, 0.22, 1)
  wires.tube(Array.from({ length: 217 }, (_, i) => {
    const a = i * Math.PI / 18
    return [0.27 * Math.cos(a), -0.42 + 0.14 * Math.sin(a), 0.61 + i * 0.0023]
  }), 0.035, { seg: 10, m: 3 })
  box(0, -0.22, 0.68, 0.66, 0.14, 1)
  for (const s of [-1, 1]) {
    for (let i = 0; i < 6; i++) box(s * 0.412, 0.035 - i * 0.1, 0.14, 0.045, 0.06, 2)
    for (let i = 0; i < 3; i++) {
      const x = 0.47 + 0.095 * i
      wires.tube([[x,1.81],[x,1.34],[x+0.25,1.09],[x+0.25,0.49],[x,0.24],[x,0.035-i*0.1],[0.44,0.035-i*0.1]]
        .map(([u,z]) => [s*u,-0.287,z]), 0.017, { seg: 8, m: 4 })
      box(s * 0.84, -0.21 - 0.22*i, 0.21, 0.115, 0.09, 1)
      for (const end of [-1, 1]) box(s * 0.84 + end*0.128, -0.21 - 0.22*i, 0.046, 0.115, 0.09, 2)
    }
    for (const [x,z] of [[0.87,1.64],[0.61,-2.07]]) {
      const c = [s*x,-0.31,z]
      wires.cap(c, 0.102, [0,-1,0], 90, { scale: [1,0.5,1], m: 2 })
      wires.tube([[-0.055,0.055],[0.055,-0.055]].map(([x,h]) => [c[0]+x,-0.357,z+h]), 0.014, { m: 1 })
    }
  }
  const pcb = parts.make('G receiver', mats)
  modifier(pcb, 'Moulded edges', 'BEVEL', { width: 0.012, segments: 3, harden_normals: true })
  modifier(pcb, 'Flat faces', 'WEIGHTED_NORMAL', {})
  wires.make('G windings', mats)
}

export function style(awake) {
  material('U sky', 0xa9c0ed, { Roughness: 0.9 })
  resin('U body', 0x9746ca, 0.86, 0.125, 0xe0cbff)
  resin('U ear', 0xe4bbff, 0.93, 0.15, 0xefe1ff)
  resin('U rib', 0x8d35d5, 0.75, 0.11, 0xd0adff)
  if (awake) resin('U inner', 0xe3baff, 0.94, 0.17, 0xf5e3ff)
  else resin('U wing', 0xb16be9, 0.84, 0.17, 0xe2cfff)
  receiver()
}
