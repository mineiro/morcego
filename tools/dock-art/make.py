#!/usr/bin/env python3
"""Render Morcego's alternate Dock icons under build/dock-art/."""
from concurrent.futures import ThreadPoolExecutor
import argparse
import json
import os
from pathlib import Path
import subprocess as sp
import uuid

here = Path(__file__).resolve().parent
repo = here.parent.parent
root = repo / 'build/dock-art'
original = repo / 'assets'
src = here / 'src'
ictool = Path(os.environ.get('ICTOOL', '/Applications/Icon Composer.app/Contents/Executables/ictool'))
sky = {
    'twilight': ('809bff', '222058'),
    'grape':    ('c6e3fa', 'c4b8ef'),
    'echo':     ('252534', '08080f'),
    'fuzz':     ('75dbff', '1671bd'),
    'blood':    ('350d19', '110508'),
}

def run(*cmd):
    return sp.check_output(cmd, text=True)

def color(hex_rgb):
    return 'srgb:' + ','.join(f'{v/255:.5f}' for v in bytes.fromhex(hex_rgb)) + ',1.00000'

def finish(name, mood):
    stem = f'{name}-{mood}'
    icon = root / 'icons' / (stem + '.icon')
    images = icon / 'Assets'
    images.mkdir(exist_ok=True, parents=True)
    # A dark background can trigger the 8-bit sRGB export path. Supply a
    # color-managed P3 layer so ictool preserves the master's 16-bit edge.
    profiles = Path('/System/Library/ColorSync/Profiles')
    run('magick', root / 'layers' / (stem+'.png'), '-profile', profiles / 'sRGB Profile.icc',
        '-profile', profiles / 'Display P3.icc', '-depth', '16', images / 'bat.png')
    doc = json.loads((original / 'Morcego.icon/icon.json').read_text())
    doc['fill-specializations'] = [{'value': {'linear-gradient': list(map(color, sky[name]))}}]
    layer = doc['groups'][0]['layers'][0]
    layer['image-name-specializations'] = [{'value': 'bat.png'}]
    (icon / 'icon.json').write_text(json.dumps(doc, indent=2) + '\n')
    face = root / 'proofs' / (stem + '-face.png')
    run(ictool, icon, '--export-image', '--output-file', face, '--platform', 'macOS',
        '--rendition', 'Default', '--width', '824', '--height', '824', '--scale', '1',
        '--design-generation', '27')
    tile = root / 'tiles' / (name + ('' if mood == 'awake' else '-asleep') + '.png')
    run('magick', face, '-background', 'none', '-gravity', 'center', '-extent', '1024x1024', tile)
    for path in (tile, original / 'dock/asleep.png'):
        if run('magick', 'identify', '-format', '%wx%h %z %[icc:description]', path) != '1024x1024 16 Display P3':
            raise ValueError(f'Unexpected image format: {path}')
    def mask(path):
        return sp.check_output(['magick',path,'-alpha','extract','-depth','16','gray:-'])
    if mask(tile) != mask(original / 'dock/asleep.png'):
        raise ValueError(f'Invalid mask: {tile}')
    print(f'{stem}: {tile.name}, 16-bit P3, mask matches original', flush=True)

def render(name, mood):
    stem = f'{name}-{mood}'
    session = 'dock-' + uuid.uuid4().hex[:10]
    def ba(*args):
        data = json.loads(run('ba', '--session', session, *args))
        if data.get('problems') or data.get('degraded_warnings'):
            raise ValueError(data)
        return data
    ba('session.open', '--path', here / 'bat.blend')
    try:
        ba('scene.inspect','--limit','1')
        options = dict(name=name,mood=mood,root=str(root),samples=160 if name == 'grape' else 96)
        result = ba('script', src/'render.js', '--root', root, '--module_paths', src,
                    '--params', json.dumps(options))['result']
        (root / 'proofs' / (stem+'.json')).write_text(json.dumps(result,indent=2)+'\n')
        print(stem, 'camera check:', result['bounds']['Plug'], flush=True)
        shot = ba('render.frame','--path',root/'layers'/(stem+'.png'),'--attach','none')
        if shot['stats']['is_blank'] or shot['width'] != 1024 or shot['height'] != 1024:
            raise ValueError(shot)
        print(stem, shot['engine'],shot['device'],shot['samples'],shot['warnings'],flush=True)
    finally:
        ba('session.shutdown')

def make(pair):
    if not args.finish_only:
        render(*pair)
    finish(*pair)

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('names', nargs='*', help='Names to build; defaults to all five')
    parser.add_argument('--finish-only',action='store_true',help='Reuse rendered layers')
    parser.add_argument('--pose',choices=['awake','asleep'])
    args = parser.parse_args()
    names = list(dict.fromkeys(args.names)) or list(sky)
    for name in names:
        if name not in sky:
            parser.error('Unknown bat: ' + name)
    for d in ['proofs','layers','scenes','icons','tiles']:
        (root / d).mkdir(exist_ok=True, parents=True)
    moods = [args.pose] if args.pose else ['awake','asleep']
    with ThreadPoolExecutor(max_workers=2) as pool:
        list(pool.map(make, [(n,m) for n in names for m in moods]))
