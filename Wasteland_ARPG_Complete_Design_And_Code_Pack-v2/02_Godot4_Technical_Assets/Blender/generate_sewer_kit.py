import bpy
import os
import math

EXPORT_DIR = os.path.join(os.path.expanduser("~"), "GodotAssets", "Sewer_Kit")
os.makedirs(EXPORT_DIR, exist_ok=True)

def clear_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def get_or_create_material(name, color):
    if name in bpy.data.materials:
        return bpy.data.materials[name]
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = color
        bsdf.inputs["Roughness"].default_value = 0.65
    return mat

def export_selected_as_glb(filename):
    filepath = os.path.join(EXPORT_DIR, filename)
    bpy.ops.export_scene.gltf(
        filepath=filepath,
        export_format='GLB',
        use_selection=True,
        export_apply=True,
        export_yup=True
    )

def create_box(name, size, location, mat):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(mat)
    return obj

def join_and_set_origin(objs, final_name, origin_pos=(0, 0, 0)):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    merged = bpy.context.active_object
    merged.name = final_name
    bpy.context.scene.cursor.location = origin_pos
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    return merged

def build_sewer_kit():
    clear_scene()
    mat_concrete = get_or_create_material("Mat_Concrete_Wet", (0.2, 0.23, 0.22, 1.0))
    mat_rust = get_or_create_material("Mat_Metal_Rusted", (0.38, 0.18, 0.12, 1.0))

    floor = create_box("Floor_Slab", (4.0, 4.0, 0.3), (0, 0, -0.15), mat_concrete)
    curb_l = create_box("Curb_Left", (0.35, 4.0, 0.22), (-1.825, 0, 0.11), mat_rust)
    curb_r = create_box("Curb_Right", (0.35, 4.0, 0.22), (1.825, 0, 0.11), mat_rust)
    mod1 = join_and_set_origin([floor, curb_l, curb_r], "Sewer_Floor_4x4")
    export_selected_as_glb("Sewer_Floor_4x4.glb")
    bpy.data.objects.remove(mod1, do_unlink=True)

    wall_main = create_box("Wall_Main", (4.0, 0.5, 4.2), (0, 0, 2.1), mat_concrete)
    wall_base = create_box("Wall_Base", (4.0, 0.7, 0.5), (0, 0, 0.25), mat_concrete)
    bpy.ops.mesh.primitive_cylinder_add(vertices=12, radius=0.14, depth=4.0, location=(0, -0.32, 1.8), rotation=(0, math.pi / 2, 0))
    pipe = bpy.context.active_object
    pipe.data.materials.append(mat_rust)
    mod2 = join_and_set_origin([wall_main, wall_base, pipe], "Sewer_Wall_4m")
    export_selected_as_glb("Sewer_Wall_4m.glb")
    bpy.data.objects.remove(mod2, do_unlink=True)

    deck = create_box("Bridge_Deck", (5.2, 3.6, 0.14), (0, 0, 0.07), mat_rust)
    beam1 = create_box("Beam_1", (5.4, 0.22, 0.32), (0, -1.5, 0.02), mat_rust)
    beam2 = create_box("Beam_2", (5.4, 0.22, 0.32), (0, 1.5, 0.02), mat_rust)
    rail1 = create_box("Rail_L", (5.0, 0.12, 0.75), (0, -1.72, 0.45), mat_rust)
    mod3 = join_and_set_origin([deck, beam1, beam2, rail1], "Sewer_Bridge_4m")
    export_selected_as_glb("Sewer_Bridge_4m.glb")
    bpy.data.objects.remove(mod3, do_unlink=True)

    bpy.ops.mesh.primitive_cylinder_add(vertices=8, radius=0.95, depth=4.4, location=(0, 0, 2.2))
    pillar = bpy.context.active_object
    pillar.data.materials.append(mat_concrete)
    plinth = create_box("Plinth", (2.2, 2.2, 0.45), (0, 0, 0.225), mat_concrete)
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.18, depth=4.4, location=(0.95, 0, 2.2))
    v_pipe = bpy.context.active_object
    v_pipe.data.materials.append(mat_rust)
    mod4 = join_and_set_origin([pillar, plinth, v_pipe], "Sewer_Pillar_Pipe")
    export_selected_as_glb("Sewer_Pillar_Pipe.glb")
    bpy.data.objects.remove(mod4, do_unlink=True)

build_sewer_kit()
