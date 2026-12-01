"""Exporta la geometría del .blend aportado, sin depender de Blender al jugar."""
import bpy, math, json, argparse, sys, tempfile
from pathlib import Path
from mathutils import Matrix, Vector
parser=argparse.ArgumentParser(description='Exportar el cuchillo aportado para La fiesta')
parser.add_argument('--proyecto',default=str(Path(__file__).resolve().parents[1]))
parser.add_argument('--revision',default=None)
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
REVIEW=Path(args.revision).resolve() if args.revision else Path(tempfile.mkdtemp(prefix='cuchillo_fiesta_'))
REVIEW.mkdir(parents=True,exist_ok=True)
OUT=Path(args.proyecto).resolve()/'assets/historia' 
OUT.mkdir(parents=True,exist_ok=True)
objects=[o for o in bpy.context.scene.objects if o.type=='MESH']
assert {o.name for o in objects}=={'Plane','Plane.001','Plane.002'}
styles={'Plane':('Empuñadura de asta',(0.38,0.26,0.14,1),0.0,.78),
        'Plane.001':('Guarda',(0.14,0.16,0.18,1),.65,.35),
        'Plane.002':('Hoja de acero',(0.62,0.69,0.74,1),.8,.28)}
# El archivo trae referencias a tres PNG externos ausentes. Se conserva la
# geometría original y se asignan materiales ligeros que funcionan sin ellos.
points=[o.matrix_world@v.co for o in objects for v in o.data.vertices]
scale=.42/(max(p.x for p in points)-min(p.x for p in points))
grip=bpy.data.objects['Plane']
gpoints=[grip.matrix_world@v.co for v in grip.data.vertices]
center=Vector(((min(p.x for p in gpoints)+max(p.x for p in gpoints))*.5,0,0))
rotation=Matrix(((0,1,0),(-1,0,0),(0,0,1)))
report={'archivo_original':'deerKnife.blend','triangulos':0,'texturas_externas_requeridas':0,'partes':[]}
for o in objects:
    name,color,metal,rough=styles[o.name]
    world=o.matrix_world.copy()
    for v in o.data.vertices: v.co=rotation@(world@v.co-center)*scale
    o.matrix_world=Matrix.Identity(4)
    for modifier in list(o.modifiers): o.modifiers.remove(modifier)
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    shader=mat.node_tree.nodes.get('Principled BSDF')
    shader.inputs['Base Color'].default_value=color
    shader.inputs['Metallic'].default_value=metal
    shader.inputs['Roughness'].default_value=rough
    mat.diffuse_color=color
    o.data.materials.clear();o.data.materials.append(mat)
    o.name=name.replace(' ','_')
    count=sum(len(p.vertices)-2 for p in o.data.polygons)
    report['triangulos']+=count
    report['partes'].append({'nombre':name,'triangulos':count,'vertices':len(o.data.vertices)})
bpy.ops.object.select_all(action='DESELECT')
for o in objects:o.select_set(True)
bpy.context.view_layer.objects.active=objects[0]
bpy.ops.export_scene.gltf(filepath=str(OUT/'deer_knife.glb'),export_format='GLB',use_selection=True,export_animations=False,export_yup=True)
report['bytes']=(OUT/'deer_knife.glb').stat().st_size
(REVIEW/'cuchillo_adaptado.json').write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n')
scene=bpy.context.scene
scene.render.engine='CYCLES';scene.cycles.device='CPU';scene.cycles.samples=48;scene.cycles.use_denoising=False
scene.render.resolution_x=1000;scene.render.resolution_y=650;scene.render.resolution_percentage=100
scene.world.color=(.13,.13,.13)
for loc,power,size in [((1,-.6,1),100,2),((-.5,1,.4),70,1)]:
    data=bpy.data.lights.new('Estudio','AREA');data.energy=power;data.size=size
    o=bpy.data.objects.new('Estudio',data);scene.collection.objects.link(o);o.location=loc
    o.rotation_euler=(Vector((0,.1,0))-o.location).to_track_quat('-Z','Y').to_euler()
data=bpy.data.cameras.new('Vista');cam=bpy.data.objects.new('Vista',data);scene.collection.objects.link(cam)
cam.location=(.8,.45,.4);cam.rotation_euler=(Vector((0,.12,0))-cam.location).to_track_quat('-Z','Y').to_euler()
cam.data.type='ORTHO';cam.data.ortho_scale=.60;scene.camera=cam
scene.render.filepath=str(REVIEW/'cuchillo_integrado.png')
bpy.ops.render.render(write_still=True)
print('CUCHILLO_ADAPTADO',json.dumps(report))
