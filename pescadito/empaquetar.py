import glob, json, os, shutil
out = 'dist'
mats = os.path.join(out, 'renderer', 'materials')
os.makedirs(mats)
found = glob.glob('build/**/*.material.bin', recursive=True)
names = sorted(os.path.basename(f) for f in found)
assert names == sorted(n + '.material.bin' for n in 'Actor ActorGlint ActorMultiTexture EndSky ItemInHandColor ItemInHandColorGlint ItemInHandTextured RenderChunk Sky SunMoon Weather'.split()), names
for f in found:
    shutil.copy(f, mats)
shutil.copytree('assets/textures/blocks', os.path.join(out, 'textures', 'blocks'))
shutil.copy('assets/textures/terrain_texture.json', os.path.join(out, 'textures'))
shutil.copytree('assets/textures/environment', os.path.join(out, 'textures', 'environment'), ignore=shutil.ignore_patterns('clouds.png'))
shutil.copytree('assets/textures/particle', os.path.join(out, 'textures', 'particle'))
shutil.copytree('assets/biomes', os.path.join(out, 'biomes'))
shutil.copytree('assets/fogs', os.path.join(out, 'fogs'))
shutil.copy('assets/biomes_client.json', out)
shutil.copy('pescadito/pack_icon.png', out)
shutil.copy('LICENSE', os.path.join(out, 'LICENSE.txt'))
open(os.path.join(out, 'CREDITS.txt'), 'w').write('Codigo de cielo y terreno: Pescadito.\nMobs, objetos, sol, luna, lluvia, End, texturas y herramientas: Newb X Legacy de devendrn (MIT).\n')
v = [3, 4, 0]
json.dump({
  'format_version': 2,
  'header': {'name': 'Newb x Pescadito', 'description': 'Cielo rosa, minerales que brillan, ligero. MB Loader.',
             'uuid': '3b0e7c52-9d1a-4c7e-8f2b-6a5d4e1c9b70', 'version': v, 'min_engine_version': [1, 26, 60]},
  'modules': [{'type': 'resources', 'uuid': 'c41f9a2e-57b3-4d0a-9e68-1f2c8b7a3d55', 'version': v}]
}, open(os.path.join(out, 'manifest.json'), 'w'), indent=2)
shutil.make_archive('Pescadito', 'zip', out)
os.rename('Pescadito.zip', 'Pescadito.mcpack')
