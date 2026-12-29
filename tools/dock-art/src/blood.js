// Cut the ruby facets from the grids built by usb.pose, keeping its ribs and hems.
import bpy from 'bpy'
import { Geo, hex, material } from './kit.js'

function cut(name, awake, gems) {
  const mesh = bpy.data.objects.get('Wing ' + name).data
  const xyz = new Float32Array(mesh.vertices.length * 3)
  mesh.vertices.foreach_get('co', xyz)
  const geo = new Geo(), stride = awake ? 57 : 111
  function sample(u, v, lift = 0) {
    const i = 3 * (stride * u + v)
    return geo.vert([xyz[i], xyz[i + 1] - lift, xyz[i + 2]], [u / (awake ? 120 : 260), v / (stride - 1)])
  }
  function facet(a, b, c, tone) {
    geo.face(name === 'R' ? [a, b, c] : [c, b, a], tone)
  }
  if (awake) {
    // A kite in each bay, with long cuts from the shoulder out to each cusp.
    const root = sample(0, 0)
    const ribs = [0, 40, 80, 120].map(u => [root, ...[16, 28, 38, 46, 52, 56].map(v => sample(u, v))])
    for (let k = 0; k < 3; k++) {
      const a = ribs[k], b = ribs[k + 1]
      const heart = sample(k * 40 + 20, 31, 0.17)
      const table = sample(k * 40 + 18, 49, 0.12)
      for (let j = 0; j < 6; j++) {
        const mid = j < 4 ? heart : table
        facet(a[j], a[j + 1], mid, [0, 1, 1, 2, 3, 4][j])
        facet(mid, b[j + 1], b[j], [2, 3, 3, 4, 1, 2][j])
      }
      facet(a[4], table, heart, 1)
      facet(heart, table, b[4], 2)
      let last = a[6]
      for (const u of [1, 4, 10, 20, 30, 36, 39, 40]) {
        const next = u === 40 ? b[6] : sample(k * 40 + u, 56)
        facet(table, last, next, u <= 10 ? 2 : u <= 30 ? 4 : 3)
        last = next
      }
    }
  } else {
    // Stagger the pavilion cuts across the wrap. Follow the overlap closely.
    const rows = [0, 15, 29, 40, 48, 54, 64, 79, 94, 104, 110]
    const cols = [0, 16, 43, 70, 98, 122, 143, 161, 179, 200, 230, 260]
    const grid = rows.map((v, j) => cols.map((u, i) => {
      const inside = i && i < cols.length - 1 && j && j < rows.length - 1
      return sample(u, v + (inside ? (i % 2 ? 3 : -2) : 0), inside && i < 6 && (i + j) % 2 ? 0.038 : 0)
    }))
    for (let j = 0; j < rows.length - 1; j++) for (let i = 0; i < cols.length - 1; i++) {
      const a = grid[j][i], b = grid[j + 1][i], c = grid[j + 1][i + 1], d = grid[j][i + 1]
      const tone = (i * 3 + j * 7 + i * j) % 5
      if (i % 2) { facet(a, b, c, tone); facet(a, c, d, (tone + 2) % 5) }
      else { facet(a, b, d, tone); facet(b, c, d, (tone + 3) % 5) }
    }
  }
  geo.make('Wing ' + name, gems)
  // The original crossing has 0.13 units of clearance before solidification.
  if (!awake) bpy.data.objects.get('Wing ' + name).modifiers.get('Thick').thickness = 0.066
  for (const face of mesh.polygons) face.use_smooth = false
  mesh.update()
}

export function style(awake) {
  const crystal = { Metallic: 0.36, Roughness: 0.23, IOR: 1.76, 'Transmission Weight': 0.26,
    'Specular Tint': hex(0xff7a70), 'Coat Weight': 0.33, 'Coat Tint': hex(0xffaca2), 'Coat Roughness': 0.18 }
  const gems = [0x600011, 0x910012, 0xbf0019, 0xe6081e, 0xff3028].map((color, i) =>
    material('Blood ruby ' + i, color, crystal))
  for (const side of ['L', 'R']) cut(side, awake, gems)
  material('U rib', 0xc7061c, { ...crystal, Metallic: 0.56 })
  material('U ear', 0xe30720, { Roughness: 0.36, Metallic: 0.19 })
  material('U body', 0x222128, { Roughness: 0.4, Metallic: 0.28, 'Specular IOR Level': 0.36 },
    { scale: [55, 55, 55], strength: 0.1, detail: 2, object: true })
  material('U sky', 0x270813, { Roughness: 0.94, 'Specular IOR Level': 0.05 })
  material('U light', awake ? 0xff1008 : 0x27050b, { Roughness: 0.18, 'Coat Weight': 1,
    'Emission Color': hex(0xff0803), 'Emission Strength': awake ? 2 : 0 })
  const glow = bpy.data.objects.get('Glow').data
  glow.color = [1, 0.012, 0.004]
  glow.energy = awake ? 16 : 0
}
