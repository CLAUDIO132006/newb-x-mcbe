import glob, json, os, shutil
out = 'dist'
mats = os.path.join(out, 'renderer', 'materials')
os.makedirs(mats)
found = glob.glob('build/**/*.material.bin', recursive=True)
names = sorted(os.path.basename(f) for f in found)
assert names == sorted(n + '.material.bin' for n in 'Actor ActorGlint ActorMultiTexture Clouds ItemInHandColor ItemInHandColorGlint ItemInHandTextured RenderChunk Sky Stars SunMoon Weather'.split()), names
for f in found:
    shutil.copy(f, mats)
shutil.copy('pescadito/pack_icon.png', out)
shutil.copy('LICENSE', os.path.join(out, 'LICENSE.txt'))
open(os.path.join(out, 'CREDITS.txt'), 'w').write('Niebla, terreno y cielo: Pescadito.\nBase de mobs, objetos, lluvia y herramientas: Newb X Legacy de devendrn (MIT).\n')
v = [1, 0, 0]
json.dump({
  'format_version': 2,
  'header': {'name': 'Newb x Niebla', 'description': 'Terror: niebla espesa y noches oscuras. MB Loader.',
             'uuid': '7f2a9c14-3e6b-4d81-a5c0-9b1e2d4f6a38', 'version': v, 'min_engine_version': [1, 26, 60]},
  'modules': [{'type': 'resources', 'uuid': 'd8b5e1a7-24c9-4f03-8a6d-5c7e9f0b1a22', 'version': v}]
}, open(os.path.join(out, 'manifest.json'), 'w'), indent=2)
shutil.make_archive('Niebla', 'zip', out)
os.rename('Niebla.zip', 'Niebla.mcpack')
