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
v = [1, 1, 0]
json.dump({
  'format_version': 2,
  'header': {'name': 'Newb x Niebla Pro', 'description': 'Terror: niebla espesa y noches oscuras. MB Loader.',
             'uuid': 'b16d4e82-9a07-4c35-8f1e-2d7a6c90b4e3', 'version': v, 'min_engine_version': [1, 26, 60]},
  'modules': [{'type': 'resources', 'uuid': '4c8f0a9d-61b2-4e74-9d35-a7e2c1f86b59', 'version': v}]
}, open(os.path.join(out, 'manifest.json'), 'w'), indent=2)
shutil.make_archive('NieblaPro', 'zip', out)
os.rename('NieblaPro.zip', 'NieblaPro.mcpack')
