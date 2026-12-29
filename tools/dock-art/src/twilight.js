import { hex, material } from './kit.js'

function gradient(mat, source, stops, axis = 1) {
  const nt = mat.node_tree
  const xyz = nt.nodes.new('ShaderNodeSeparateXYZ')
  const coord = nt.nodes.new('ShaderNodeTexCoord')
  nt.links.new(coord.outputs.get(source), xyz.inputs[0])
  const ramp = nt.nodes.new('ShaderNodeValToRGB')
  nt.links.new(xyz.outputs[axis], ramp.inputs[0])
  const els = ramp.color_ramp.elements
  els[0].color = hex(stops[0][1])
  els[1].color = hex(stops[stops.length - 1][1])
  for (const [t, color] of stops.slice(1, -1)) els.new(t).color = hex(color)
  ramp.color_ramp.interpolation = 'EASE'
  return ramp.outputs[0]
}

// V runs from shoulder to tip on both meshes. Follow its weave with a
// directional reflection; shift the dye towards lilac at grazing angles.
function silk(name, stops, roughness) {
  const mat = material(name, stops[0][1], {
    Roughness: roughness, Metallic: 0.52, Anisotropic: 0.7,
    'Specular Tint': hex(0xe5cfff), 'Sheen Weight': 0.22,
    'Sheen Roughness': 0.36, 'Sheen Tint': hex(0xb594ff),
  })
  const nt = mat.node_tree, bsdf = nt.nodes.get('Principled BSDF')
  const angle = nt.nodes.new('ShaderNodeLayerWeight')
  const mix = nt.nodes.new('ShaderNodeMixRGB')
  angle.inputs.get('Blend').default_value = 0.25
  nt.links.new(angle.outputs.get('Facing'), mix.inputs[0])
  let dye = gradient(mat, 'UV', stops)
  if (name === 'U wing') {
    // The folded hem runs along U = 0. A lighter warp catches its turn.
    const warp = gradient(mat, 'UV', [
      [0, 0x342254], [0.065, 0xb28bea], [0.17, 0x170929], [0.30, 0x7954a6], [0.5, 0x211142], [1, 0],
    ], 0)
    const blend = nt.nodes.new('ShaderNodeMixRGB')
    blend.blend_type = 'ADD'
    blend.inputs[0].default_value = 0.26
    nt.links.new(dye, blend.inputs[1])
    nt.links.new(warp, blend.inputs[2])
    dye = blend.outputs[0]
  }
  nt.links.new(dye, mix.inputs[1])
  mix.inputs[2].default_value = hex(0xb590ff)
  nt.links.new(mix.outputs[0], bsdf.inputs.get('Base Color'))
}

export function style(awake) {
  material('U body', 0x25242d, { Metallic: 0.14, Roughness: 0.38 },
    { scale: [55, 55, 55], strength: 0.08, detail: 2, object: true })
  if (awake) silk('U inner', [[0, 0x180b39], [0.55, 0x411d78], [1, 0xc48afa]], 0.32)
  else silk('U wing', [[0, 0x743cc3], [0.55, 0x411c92], [1, 0x291964]], 0.31)
  silk('U ear', [[0, 0x351067], [1, 0xe1a6ff]], 0.44)
  material('U rib', awake ? 0x7746b2 : 0x6437a6, {
    Metallic: 0.52, Roughness: 0.32, 'Specular Tint': hex(0xeac2ff),
    'Sheen Weight': 0.25, 'Sheen Tint': hex(0xca98ff),
  })
  // The wall is 60 units tall, with only the middle nine visible.
  const sky = material('U sky', 0x5266d4, { Roughness: 0.95, 'Specular IOR Level': 0 })
  const color = gradient(sky, 'Generated', [
    [0, 0x29265f], [0.425, 0x29265f], [0.494, 0x6078d7], [0.574, 0x6382ed], [1, 0x6382ed],
  ], 2)
  sky.node_tree.links.new(color, sky.node_tree.nodes.get('Principled BSDF').inputs.get('Base Color'))
}
