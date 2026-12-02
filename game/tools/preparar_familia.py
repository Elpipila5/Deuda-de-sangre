"""Los cuatro diseños originales con un rig de reposo estable (Blender 4.3)."""
import argparse, hashlib, json, math, statistics, sys
from pathlib import Path
import bpy
from mathutils import Vector, Quaternion
parser=argparse.ArgumentParser()
parser.add_argument('--fuentes',required=True)
parser.add_argument('--proyecto',default=str(Path(__file__).resolve().parents[1]))
args=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
project,sources=Path(args.proyecto),Path(args.fuentes)
output=project/'characters/familia'
output.mkdir(exist_ok=True)
report={}
people=[('alejandro','Moisex_Padre','Moisex_Padre_texture',1.76),('natalia','Moisex_Madre','Moisex_Madre_texture',1.64),('armando','Armando_Modelos','Armando_texture',1.68),('luis','Luis_Models','Luis_texture',1.37)]
def distance(point,a,b):
 offset=b-a
 t=max(0,min(1,(point-a).dot(offset)/max(offset.length_squared,1e-8)))
 return (point-(a+t*offset)).length
for person,obj_name,texture_name,height in people:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.wm.obj_import(filepath=str(sources/(obj_name+'.obj')),forward_axis='NEGATIVE_Z',up_axis='Y')
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
 points=[o.matrix_world@v.co for o in meshes for v in o.data.vertices]
 lo=Vector(tuple(min(v[i] for v in points) for i in range(3)))
 hi=Vector(tuple(max(v[i] for v in points) for i in range(3)))
 scale=height/(hi.z-lo.z)
 for mesh in meshes:
  for v in mesh.data.vertices:
   co=mesh.matrix_world@v.co
   v.co=Vector(((co.x-(lo.x+hi.x)*.5)*scale,(co.y-(lo.y+hi.y)*.5)*scale,(co.z-lo.z)*scale))
  mesh.matrix_world.identity()
 points=[v.co for o in meshes for v in o.data.vertices]
 reach=max(abs(v.x) for v in points)
 arm_z=max(height*.70,min(height*.81,statistics.median(v.z for v in points if abs(v.x)>reach*.65)))
 shoulder,elbow,wrist=reach*.28,reach*.59,reach*.88
 bones={}
 def bone(name,a,b,parent=None):bones[name]=(Vector(a),Vector(b),parent)
 bone('Hips',(0,0,height*.51),(0,0,height*.60))
 bone('Spine',(0,0,height*.60),(0,0,height*.70),'Hips')
 bone('Spine1',(0,0,height*.70),(0,0,arm_z),'Spine')
 bone('Neck',(0,0,arm_z),(0,0,height*.88),'Spine1')
 bone('Head',(0,0,height*.88),(0,0,height*.98),'Neck')
 for sign,side in [(-1,'Right'),(1,'Left')]:
  bone(side+'Shoulder',(sign*.025*height,0,arm_z),(sign*shoulder,0,arm_z),'Spine1')
  bone(side+'Arm',(sign*shoulder,0,arm_z),(sign*elbow,0,arm_z),side+'Shoulder')
  bone(side+'ForeArm',(sign*elbow,0,arm_z),(sign*wrist,0,arm_z),side+'Arm')
  bone(side+'Hand',(sign*wrist,0,arm_z),(sign*reach,0,arm_z),side+'ForeArm')
  bone(side+'UpLeg',(sign*height*.065,0,height*.51),(sign*height*.065,0,height*.27),'Hips')
  bone(side+'Leg',(sign*height*.065,0,height*.27),(sign*height*.065,0,height*.055),side+'UpLeg')
  bone(side+'Foot',(sign*height*.065,0,height*.055),(sign*height*.065,-height*.08,height*.035),side+'Leg')
 data=bpy.data.armatures.new('Familia')
 rig=bpy.data.objects.new('Familia',data)
 bpy.context.collection.objects.link(rig)
 bpy.context.view_layer.objects.active=rig
 rig.select_set(True)
 bpy.ops.object.mode_set(mode='EDIT')
 for name,(a,b,parent) in bones.items():
  item=data.edit_bones.new(name);item.head=a;item.tail=b
  if parent:item.parent=data.edit_bones[parent]
 bpy.ops.object.mode_set(mode='OBJECT')
 image=bpy.data.images.load(str(sources/(texture_name+'.png')))
 if max(image.size)>1024:image.scale(1024,1024)
 image.pack()
 material=bpy.data.materials.new(person.capitalize()+'_Original');material.use_nodes=True
 shader=material.node_tree.nodes.get('Principled BSDF');shader.inputs['Roughness'].default_value=.85;shader.inputs['Specular IOR Level'].default_value=.2
 tex=material.node_tree.nodes.new('ShaderNodeTexImage');tex.image=image
 material.node_tree.links.new(tex.outputs['Color'],shader.inputs['Base Color'])
 for mesh in meshes:
  mesh.vertex_groups.clear()
  for name in bones:mesh.vertex_groups.new(name=name)
  for v in mesh.data.vertices:
   co=v.co;side='Left' if co.x>=0 else 'Right'
   names=[side+'UpLeg',side+'Leg',side+'Foot','Hips'] if co.z<height*.49 else ['Hips','Spine','Spine1','Neck','Head']
   if co.z>=height*.49 and abs(co.x)>shoulder*.75:names+=[side+'Shoulder',side+'Arm',side+'ForeArm',side+'Hand']
   nearest=sorted([(distance(co,bones[n][0],bones[n][1]),n) for n in names])[:3]
   weights=[(1/max(d,height*.012)**4,n) for d,n in nearest];total=sum(w for w,_ in weights)
   for w,n in weights:mesh.vertex_groups[n].add([v.index],w/total,'REPLACE')
  mesh.parent=rig
  mesh.modifiers.new('Esqueleto de reposo','ARMATURE').object=rig
  mesh.data.materials.clear();mesh.data.materials.append(material);mesh.name=person.capitalize()+'_GitHub'
 action=bpy.data.actions.new('idle');rig.animation_data_create();rig.animation_data.action=action
 for frame in [0,15,30,45,60]:
  bpy.context.scene.frame_set(frame)
  for sign,side in [(-1,'Right'),(1,'Left')]:
   pose=rig.pose.bones[side+'Arm'];rest=data.bones[side+'Arm'].matrix_local.to_quaternion();pose.rotation_mode='QUATERNION'
   pose.rotation_quaternion=rest.inverted()@Quaternion(Vector((0,1,0)),sign*math.radians(75))@rest
  rig.pose.bones['Neck'].rotation_mode='QUATERNION'
  rig.pose.bones['Neck'].rotation_quaternion=Quaternion(Vector((0,0,1)),math.sin(frame/60*math.tau)*.012)
  for pose in rig.pose.bones:pose.keyframe_insert('rotation_quaternion',frame=frame)
 rig.animation_data.action=None
 track=rig.animation_data.nla_tracks.new();track.name='idle';track.strips.new('idle',0,action)
 bpy.ops.object.select_all(action='DESELECT');rig.select_set(True)
 for mesh in meshes:mesh.select_set(True)
 bpy.context.view_layer.objects.active=rig;bpy.context.scene.frame_set(0)
 bpy.ops.export_scene.gltf(filepath=str(output/(person+'.glb')),export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_frame_range=False,export_force_sampling=True,export_anim_slide_to_zero=True,export_yup=True)
 report[person]={'source':obj_name+'.obj','sha256':hashlib.sha256((sources/(obj_name+'.obj')).read_bytes()).hexdigest(),'texture':texture_name+'.png','height':height,'animations':['idle']}
(output/'ORIGEN.json').write_text(json.dumps({'repository':'https://github.com/Elpipila5/Deuda-de-sangre/tree/main/game/assets/characters','models':report},ensure_ascii=False,indent=2)+'\n')
