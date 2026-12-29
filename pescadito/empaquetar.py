import glob, json, os, shutil
out = 'dist'
mats = os.path.join(out, 'renderer', 'materials')
os.makedirs(mats)
found = glob.glob('build/**/*.material.bin', recursive=True)
names = sorted(os.path.basename(f) for f in found)
assert names == ['RenderChunk.material.bin', 'Sky.material.bin'], names
for f in found:
    shutil.copy(f, mats)
shutil.copytree('assets/textures/blocks', os.path.join(out, 'textures', 'blocks'))
shutil.copy('assets/textures/terrain_texture.json', os.path.join(out, 'textures'))
shutil.copy('LICENSE', os.path.join(out, 'LICENSE.txt'))
open(os.path.join(out, 'CREDITS.txt'), 'w').write('Codigo de cielo y terreno: Pescadito.\nTexturas de minerales y herramientas de compilacion: Newb X Legacy de devendrn (MIT).\n')
v = [2, 1, 0]
json.dump({
  'format_version': 2,
  'header': {'name': 'Newb x Pescadito 2.1', 'description': 'Cielo rosa, minerales que brillan, ligero. MB Loader.',
             'uuid': '3b0e7c52-9d1a-4c7e-8f2b-6a5d4e1c9b70', 'version': v, 'min_engine_version': [1, 26, 60]},
  'modules': [{'type': 'resources', 'uuid': 'c41f9a2e-57b3-4d0a-9e68-1f2c8b7a3d55', 'version': v}]
}, open(os.path.join(out, 'manifest.json'), 'w'), indent=2)
shutil.make_archive('Pescadito2', 'zip', out)
os.rename('Pescadito2.zip', 'Pescadito2.mcpack')
