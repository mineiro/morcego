// Runs in Baku on a fresh copy of the original bat.blend.
import { pose, camera, room } from './usb.js'

const { name, mood, root, samples } = params
const id = name + '-' + mood
const awake = mood === 'awake'
const { style } = await import('./' + name + '.js')
const s = C.scene
pose({ mood, waves: false })
camera()
room({ wall: true })
style(awake)
// Keep the studio wall available for look development. Icon Composer will
// supply the backdrop, shadow and glass edge to the transparent Cycles layer.
const wall = D.objects.get('Wall')
wall.hide_render = wall.hide_viewport = true
s.render.film_transparent = true
s.render.image_settings.file_format = 'PNG'
s.render.image_settings.color_mode = 'RGBA'
s.render.image_settings.color_depth = '8'
s.render.resolution_x = s.render.resolution_y = 1024
s.render.resolution_percentage = 100
s.render.filepath = '//../layers/' + id + '.png'
s.cycles.samples = samples
s.cycles.use_denoising = true

// Arrange each shader from coordinates at left to output at right, so the
// generated materials can be edited directly in Blender's shader editor.
for (const m of D.materials) {
  const graph = m.node_tree
  if (!graph) continue
  const depth = new Map(), rows = []
  for (const n of graph.nodes) depth.set(n.name, 0)
  for (let i = 0; i < depth.size; i++) {
    let changed = false
    for (const link of graph.links) {
      const from = link.from_node.name, to = link.to_node.name
      if (depth.get(from) <= depth.get(to)) {
        depth.set(from, depth.get(to) + 1)
        changed = true
      }
    }
    if (!changed) break
  }
  for (const n of graph.nodes) {
    const d = depth.get(n.name)
    const y = rows[d] || 0
    n.location = [390 - d * 354, 260 - y]
    rows[d] = y + (n.type === 'BSDF_PRINCIPLED' ? 1050 : 570)
    n.select = false
  }
}
C.view_layer.update()
const objects = ['Plug','Stick','Light',awake ? 'Eyes' : 'Closed eyes','Wing L','Wing R','Ear edge L','Ear edge R']
const framed = await ba.camera.project({objects, exact:true, occlusion:true})
const bounds = {}
for (const o of framed.objects) {
  if (!o.in_frame || o.cropped.length) throw Error(o.name + ' outside frame')
  bounds[o.name] = o.pixels
}
const check = await ba.scene.validate({})
if (!check.ok) throw Error(JSON.stringify(check.issues))
const work = await ba.render.frame({path:root+'/proofs/'+id+'.png',preset:'workbench',width:448,height:448,attach:'none'})
if (work.stats.is_blank) throw Error('Empty preview')
const scene = await ba.session.save({path:root+'/scenes/'+id+'.blend',compress:true,copy:true})
return {bounds,issues:check.issues,scene}
