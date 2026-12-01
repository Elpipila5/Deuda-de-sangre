"""Adaptación reproducible de los modelos facilitados para La fiesta (Blender 4.3)."""
import bpy, math, json, argparse, sys, tempfile
from pathlib import Path
from mathutils import Vector, Quaternion
from mathutils.kdtree import KDTree

parser=argparse.ArgumentParser(description="Preparar los personajes de La fiesta en Blender 4.3")
parser.add_argument('--fuentes',required=True,help='Carpeta con Mariana_Modelos.obj y Mariana_texture.png del repositorio')
parser.add_argument('--diesel',required=True,help='Archivo original Diesel.glb facilitado por el usuario')
parser.add_argument('--proyecto',default=str(Path(__file__).resolve().parents[1]))
parser.add_argument('--revision',default=None,help='Carpeta para la escena Blender, el render y el informe técnico')
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
GAME=Path(args.proyecto).resolve()
SOURCES=Path(args.fuentes).resolve()
REVIEW=Path(args.revision).resolve() if args.revision else Path(tempfile.mkdtemp(prefix='fiesta_revision_'))
REVIEW.mkdir(parents=True,exist_ok=True)
OUT=GAME/'characters/fiesta'
OUT.mkdir(exist_ok=True)
scene=bpy.context.scene
scene.render.fps=30
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
for a in list(bpy.data.actions): bpy.data.actions.remove(a)

def imported(path,obj=False):
    before=set(bpy.data.objects)
    if obj: bpy.ops.wm.obj_import(filepath=str(path),forward_axis='NEGATIVE_Z',up_axis='Y')
    else: bpy.ops.import_scene.gltf(filepath=str(path))
    allnew=set(bpy.data.objects)-before
    rigs=[o for o in allnew if o.type=='ARMATURE']
    meshes=[o for o in allnew if o.type=='MESH' and not o.name.startswith('Icosphere')]
    return rigs,meshes

def bounds(meshes,evaluated=False):
    graph=bpy.context.evaluated_depsgraph_get()
    points=[]
    for o in meshes:
        q=o.evaluated_get(graph) if evaluated else o
        points.extend(q.matrix_world@Vector(c) for c in q.bound_box)
    return [(min(v[i] for v in points),max(v[i] for v in points)) for i in range(3)]

def material(name,image,limit):
    if max(image.size)>limit: image.scale(limit,limit)
    image.pack()
    m=bpy.data.materials.new(name)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=.85
    bs.inputs['Metallic'].default_value=0
    bs.inputs['Specular IOR Level'].default_value=.18
    tex=m.node_tree.nodes.new('ShaderNodeTexImage')
    tex.image=image
    m.node_tree.links.new(tex.outputs['Color'],bs.inputs['Base Color'])
    m.use_backface_culling=False
    return m

def reset(rig):
    rig.animation_data_clear()
    for p in rig.pose.bones:
        p.rotation_mode='QUATERNION'
        p.matrix_basis.identity()
    bpy.context.view_layer.update()

def action_from_pose(rig,name,frames,apply):
    reset(rig)
    a=bpy.data.actions.new(name)
    rig.animation_data_create()
    rig.animation_data.action=a
    for frame in frames:
        scene.frame_set(frame)
        apply(frame)
        for p in rig.pose.bones:
            p.keyframe_insert('rotation_quaternion',frame=frame,group=p.name)
            if p.parent is None: p.keyframe_insert('location',frame=frame,group=p.name)
    for curve in a.fcurves:
        for k in curve.keyframe_points: k.interpolation='LINEAR'
    return a

def semantic(name): return name.split(':')[-1]

def attach_tracks(rig,actions):
    rig.animation_data_create()
    rig.animation_data.action=None
    for t in list(rig.animation_data.nla_tracks): rig.animation_data.nla_tracks.remove(t)
    for name,a in actions.items():
        a.use_fake_user=True
        track=rig.animation_data.nla_tracks.new()
        track.name=name
        strip=track.strips.new(name,0,a)
        strip.action_frame_start=a.frame_range[0]
        strip.action_frame_end=a.frame_range[1]

def export(rig,meshes,name,actions):
    attach_tracks(rig,actions)
    bpy.ops.object.select_all(action='DESELECT')
    rig.select_set(True)
    for o in meshes: o.select_set(True)
    bpy.context.view_layer.objects.active=rig
    scene.frame_set(0)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(name+'.glb')),export_format='GLB',use_selection=True,
        export_animations=True,export_animation_mode='NLA_TRACKS',export_frame_range=False,
        export_force_sampling=True,export_anim_slide_to_zero=True,export_image_format='AUTO',
        export_optimize_animation_size=True,export_yup=True)
    for track in list(rig.animation_data.nla_tracks): rig.animation_data.nla_tracks.remove(track)
    rig.animation_data.action=next(iter(actions.values()))
    scene.frame_set(1)
    return {'bytes':(OUT/(name+'.glb')).stat().st_size,'triangles':sum(sum(len(p.vertices)-2 for p in o.data.polygons)for o in meshes),'materials':len(set(m for o in meshes for m in o.data.materials)),'bounds':bounds(meshes),'animations':list(actions)}

# Mariana: la malla y los UV vienen de GitHub; el esqueleto del juego se conserva.
refs,refmeshes=imported(GAME/'characters/mariana anivatins v3.glb')
marig=refs[0]
mactions={n:next(a for a in bpy.data.actions if a.name==n+'_SmartRigArmature') for n in ['idle','walk']}
reset(marig)
_,newmeshes=imported(SOURCES/'Mariana_Modelos.obj',True)
mariana=newmeshes[0]
rb=bounds(refmeshes); nb=bounds([mariana])
scale=(rb[2][1]-rb[2][0])/(nb[2][1]-nb[2][0])
mariana.scale*=scale
mariana.location.z=rb[2][0]-nb[2][0]*scale
bpy.context.view_layer.update()
# Interpolación de pesos de los vértices más próximos en la pose de reposo.
points=[]
for ref in refmeshes:
    for v in ref.data.vertices: points.append((ref.matrix_world@v.co,ref,v))
kd=KDTree(len(points))
for i,(co,_,_) in enumerate(points): kd.insert(co,i)
kd.balance()
for b in marig.data.bones: mariana.vertex_groups.new(name=b.name)
for v in mariana.data.vertices:
    weights={}
    nearest=kd.find_n(mariana.matrix_world@v.co,4)
    for _,idx,dist in nearest:
        _,ref,rv=points[idx]
        coeff=1/max(dist,.003)**3
        for g in rv.groups:
            group=ref.vertex_groups[g.group].name
            if group in mariana.vertex_groups: weights[group]=weights.get(group,0)+g.weight*coeff
    selected=sorted(weights.items(),key=lambda p:p[1],reverse=True)[:4]
    total=sum(w for _,w in selected)
    for group,w in selected: mariana.vertex_groups[group].add([v.index],w/total,'REPLACE')
world=mariana.matrix_world.copy()
mariana.parent=marig
mariana.matrix_world=world
mod=mariana.modifiers.new('Esqueleto del juego','ARMATURE')
mod.object=marig
image=bpy.data.images.load(str(SOURCES/'Mariana_texture.png'))
mariana.data.materials.clear()
mariana.data.materials.append(material('Mariana · vestido y rostro',image,1024))
mariana.name='Mariana_Git'
report={'mariana':export(marig,[mariana],'mariana',mactions)}
for o in refmeshes: o.hide_render=True

# Moisés proporciona únicamente el movimiento para retargetear a Diesel.
srigs,smeshes=imported(GAME/'characters/moisex.glb')
source=srigs[0]
source_actions={n:next(a for a in bpy.data.actions if a.name==n+'_SmartRigArmature.001') for n in ['idle','walk']}
drigs,dmeshes=imported(str(Path(args.diesel).resolve()))
diesel=drigs[0]
for o in list(dmeshes):
    if 'mid_eyebrow' in o.name or 'small_eye_brow' in o.name:
        dmeshes.remove(o)
        bpy.data.objects.remove(o,do_unlink=True)
# Se mantienen las caras/silueta. Tres texturas de color sustituyen ocho mapas PBR.
converted={}
for o in dmeshes:
    for i,old in enumerate(o.data.materials):
        if old.name not in converted:
            bs=next(n for n in old.node_tree.nodes if n.type=='BSDF_PRINCIPLED')
            tex=bs.inputs['Base Color'].links[0].from_node.image
            converted[old.name]=material('Ernesto · '+old.name,tex,512 if 'Hair' in old.name else 1024)
        o.data.materials[i]=converted[old.name]
# Agrupar la geometría: una malla, tres superficies/materiales, una animación.
bpy.ops.object.select_all(action='DESELECT')
for o in dmeshes: o.select_set(True)
bpy.context.view_layer.objects.active=dmeshes[0]
bpy.ops.object.join()
dmeshes=[bpy.context.object]
dmeshes[0].name='Ernesto_Diesel'
# Escala uniforme sin alterar la relación esqueleto/piel.
b=bounds(dmeshes)
factor=1.82/(b[2][1]-b[2][0])
diesel.scale*=factor
diesel.location.z=-b[2][0]*factor
bpy.context.view_layer.update()
smap={semantic(b.name):b for b in source.data.bones}
tmap={semantic(b.name):b for b in diesel.data.bones}
sr={k:(source.matrix_world@b.matrix_local).to_quaternion() for k,b in smap.items()}
tr={k:(diesel.matrix_world@b.matrix_local).to_quaternion() for k,b in tmap.items()}
dactions={}
for name,srcact in source_actions.items():
    source.animation_data.action=srcact
    start,end=srcact.frame_range
    length=int(math.ceil(end-start))
    def apply(f,start=start):
        scene.frame_set(int(start+f),subframe=(start+f)%1)
        desired={}
        for b in diesel.data.bones:
            k=semantic(b.name)
            if k in smap:
                q=(source.matrix_world@source.pose.bones[smap[k].name].matrix).to_quaternion()
                desired[b.name]=q@sr[k].inverted()@tr[k]
            else: desired[b.name]=tr[k]
            parentq=desired[b.parent.name] if b.parent else diesel.matrix_world.to_quaternion()
            restlocal=(b.parent.matrix_local.inverted()@b.matrix_local) if b.parent else b.matrix_local
            p=diesel.pose.bones[b.name]
            p.rotation_quaternion=restlocal.to_quaternion().inverted()@parentq.inverted()@desired[b.name]
            p.location=Vector((0,0,0)); p.scale=Vector((1,1,1))
        hip=diesel.pose.bones['mixamorig:Hips']
        sourcehip=source.pose.bones[smap['Hips'].name]
        bob=sourcehip.matrix.translation.z-smap['Hips'].head_local.z
        hip.location=tmap['Hips'].matrix_local.to_3x3().inverted()@Vector((0,0,bob))
    dactions[name]=action_from_pose(diesel,'Ernesto_'+name,range(0,length+1,2),apply)

# Herida y caída autoradas con el mismo esqueleto: nunca se estiran huesos.
reset(diesel)
diesel.animation_data_create()
diesel.animation_data.action=dactions['idle']
scene.frame_set(0)
baseline={p.name:p.rotation_quaternion.copy() for p in diesel.pose.bones}
basehip=diesel.pose.bones['mixamorig:Hips'].location.copy()
def pose_delta(name,axis,angle):
    p=diesel.pose.bones['mixamorig:'+name]
    p.rotation_quaternion=p.rotation_quaternion@Quaternion(axis,angle)
def wound(f):
    for p in diesel.pose.bones:
        p.rotation_quaternion=baseline[p.name]; p.location=Vector((0,0,0))
    p=diesel.pose.bones['mixamorig:Hips'];p.location=basehip
    t=min(1,f/12)
    pose_delta('Spine',(1,0,0),-.26*t)
    pose_delta('Spine1',(1,0,0),-.18*t)
    pose_delta('Neck',(1,0,0),.15*t)
    pose_delta('RightArm',(0,1,0),-.35*t)
    pose_delta('RightForeArm',(0,1,0),-.6*t)
    pose_delta('LeftArm',(0,0,1),.22*t)
dactions['herido']=action_from_pose(diesel,'Ernesto_herido',range(0,61,3),wound)
def death(f):
    wound(12)
    t=min(1,f/45); t=t*t*(3-2*t)
    hip=diesel.pose.bones['mixamorig:Hips']
    # Rotación respecto al mundo y corrección del suelo calculada sobre la piel.
    rest=tmap['Hips'].matrix_local.to_quaternion()
    hip.rotation_quaternion=rest.inverted()@Quaternion((1,0,0),math.radians(87)*t)@rest@baseline[hip.name]
    hip.location=basehip+rest.inverted()@Vector((0,.28*t,-.82*t))
    bpy.context.view_layer.update()
    floor=bounds(dmeshes,True)[2][0]
    hip.location+=rest.inverted()@Vector((0,0,(.015-floor)/factor))
dactions['caer']=action_from_pose(diesel,'Ernesto_caer',range(0,61,3),death)
report['ernesto']=export(diesel,dmeshes,'ernesto',dactions)

# Doble de Moisés sólo para planos de la misión. El jugador habitual se conserva.
hero_idle=source_actions['idle']
reset(source)
source.animation_data_create();source.animation_data.action=hero_idle
scene.frame_set(1)
hero_basis={p.name:p.matrix_basis.copy() for p in source.pose.bones}
source.animation_data.action=None
hand=bpy.data.objects.new('Destino de la mano',None);scene.collection.objects.link(hand)
pole=bpy.data.objects.new('Plano del codo',None);scene.collection.objects.link(pole);pole.location=(.65,-.1,1.3)
arm=source.pose.bones['smartrig:RightForeArm']
ik=arm.constraints.new('IK');ik.target=hand;ik.pole_target=pole;ik.chain_count=2
positions=[(0,Vector((-.28,-.08,.83))),(9,Vector((-.32,-.23,1.2))),(17,Vector((-.16,-.64,1.18))),(27,Vector((-.28,-.26,1.12))),(36,Vector((-.28,-.08,.83)))]
samples={}
for f in range(0,37,2):
    for p in source.pose.bones:p.matrix_basis=hero_basis[p.name]
    for i in range(len(positions)-1):
        af,a=positions[i];bf,b=positions[i+1]
        if af<=f<=bf:hand.location=a.lerp(b,(f-af)/(bf-af));break
    bpy.context.view_layer.update()
    samples[f]={p.name:p.matrix.copy() for p in source.pose.bones}
arm.constraints.remove(ik)
def thrust(f):
    for p in source.pose.bones:
        p.matrix=samples[f][p.name]
        p.scale=Vector((1,1,1))
hero_stab=action_from_pose(source,'Moises_cuchillo',range(0,37,2),thrust)
hero_image=bpy.data.images.load(str(GAME/'characters/moisex_texture.png'))
hero_material=material('Moisés · color original',hero_image,1024)
for o in smeshes:o.data.materials.clear();o.data.materials.append(hero_material)
report['moises_cinematica']=export(source,smeshes,'moises',{'idle':hero_idle,'cuchillo':hero_stab})

# Guardar escena de revisión; sólo los dos personajes solicitados son visibles.
for o in scene.objects:
    if o.type=='MESH': o.hide_render=o not in [mariana]+dmeshes
marig.animation_data.action=mactions['idle']
diesel.animation_data.action=dactions['idle']
scene.frame_set(1)
marig.location.x=-1.05
diesel.location.x=1.05
scene.render.engine='CYCLES'; scene.cycles.device='CPU';scene.cycles.samples=48;scene.cycles.use_denoising=False
scene.render.resolution_x=1100;scene.render.resolution_y=800;scene.render.resolution_percentage=100
scene.world.color=(.13,.13,.13)
for loc,power,size in [((2,-4,5),700,4),((-3,-1,3),420,3),((1,3,4),650,3)]:
    data=bpy.data.lights.new('Estudio','AREA');data.energy=power;data.size=size
    o=bpy.data.objects.new('Estudio',data);scene.collection.objects.link(o);o.location=loc
    o.rotation_euler=(Vector((0,0,1))-o.location).to_track_quat('-Z','Y').to_euler()
data=bpy.data.cameras.new('Revision');cam=bpy.data.objects.new('Revision',data);scene.collection.objects.link(cam)
cam.location=(2.8,-6.7,2.7);cam.rotation_euler=(Vector((0,0,1))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=4.1;scene.camera=cam
scene.render.filepath=str(REVIEW/'personajes_adaptados.png')
(REVIEW/'presupuesto_personajes.json').write_text(json.dumps(report,indent=2))
bpy.ops.wm.save_as_mainfile(filepath=str(REVIEW/'personajes_adaptados.blend'))
bpy.ops.render.render(write_still=True)
print('PARTY_ASSETS',json.dumps(report))
