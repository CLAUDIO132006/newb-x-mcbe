import glob, json, os, shutil, sys
M = 'Actor ActorGlint ActorMultiTexture Clouds EndSky ItemInHandColor ItemInHandColorGlint ItemInHandTextured RenderChunk Sky Stars SunMoon Weather'.split()
def found():
    f = glob.glob('build/**/*.material.bin', recursive=True)
    return {os.path.basename(x): x for x in f}
out = 'dist'
if sys.argv[1] == 'prueba':
    sub = os.path.join(out, 'subpacks', 'prueba', 'renderer', 'materials')
    os.makedirs(sub)
    new = found()['RenderChunk.material.bin']
    assert open(new, 'rb').read() != open(os.path.join(out, 'renderer', 'materials', 'RenderChunk.material.bin'), 'rb').read()
    shutil.copy(new, sub)
    sys.exit()
if sys.argv[1] == 'zip':
    shutil.make_archive('Sueno', 'zip', out)
    os.rename('Sueno.zip', 'Sueno.mcpack')
    sys.exit()
if sys.argv[1] == 'base':
    mats = os.path.join(out, 'renderer', 'materials')
    os.makedirs(mats)
    f = found()
    for n in M:
        shutil.copy(f[n + '.material.bin'], mats)
    shutil.copytree('assets/textures/blocks', os.path.join(out, 'textures', 'blocks'))
    shutil.copy('assets/textures/terrain_texture.json', os.path.join(out, 'textures'))
    shutil.copytree('assets/textures/particle', os.path.join(out, 'textures', 'particle'))
    os.makedirs(os.path.join(out, 'textures', 'environment'))
    shutil.copy('pescadito/galaxias.png', os.path.join(out, 'textures', 'environment', 'moon_phases.png'))
    shutil.copytree('pescadito/mobs', os.path.join(out, 'textures', 'entity'))
    shutil.copytree('pescadito/particles', os.path.join(out, 'particles'))
    shutil.copy('pescadito/estela.png', os.path.join(out, 'textures', 'particle', 'pz_estela.png'))
    sys.exit()
sea = os.path.join(out, 'subpacks', 'oceano', 'renderer', 'materials')
os.makedirs(sea)
os.makedirs(os.path.join(out, 'subpacks', 'normal'))
new = found()['Sky.material.bin']
assert open(new, 'rb').read() != open(os.path.join(out, 'renderer', 'materials', 'Sky.material.bin'), 'rb').read()
shutil.copy(new, sea)
open(os.path.join(out, 'subpacks', 'normal', 'leer.txt'), 'w').write('Cielo normal')
shutil.copy('pescadito/pack_icon.png', out)
shutil.copy('LICENSE', os.path.join(out, 'LICENSE.txt'))
open(os.path.join(out, 'CREDITS.txt'), 'w').write('Port a Bedrock del shader Java SnyderX de MrSnyder12: galaxias, olas y brillos traducidos de su codigo.\nAdaptacion: Pescadito.\nTexturas de peces, renacuajo y champinaca: Mojang (bedrock-samples), solo con la marca de brillo.\nBase de mobs, objetos, lluvia, texturas de minerales y herramientas: Newb X Legacy de devendrn (MIT).\n')
v = [1, 6, 0]
json.dump({
  'format_version': 2,
  'header': {'name': 'Newb x Sueno', 'description': 'Galaxias, auroras y flores que brillan. MB Loader.',
             'uuid': '2e9d6a41-8c73-4b5f-9e20-6a1f4d8b3c57', 'version': v, 'min_engine_version': [1, 26, 60]},
  'modules': [{'type': 'resources', 'uuid': '91c4f7b3-5a2e-4d68-b1a9-0e7d3c6f8b24', 'version': v}],
  'subpacks': [{'folder_name': 'oceano', 'name': 'Oceano en el cielo', 'memory_tier': 1},
               {'folder_name': 'normal', 'name': 'Cielo normal (recomendado)', 'memory_tier': 1},
               {'folder_name': 'prueba', 'name': 'Prueba de orilla (colores)', 'memory_tier': 1}]
}, open(os.path.join(out, 'manifest.json'), 'w'), indent=2, ensure_ascii=False)
