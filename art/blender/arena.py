"""Arène : génère le stade de nuit par script et rend une image d'aperçu.

    blender -b --factory-startup -P art/blender/arena.py -- --out art/blender/out/arena.png

Options : --samples 64, --width 1600, --height 900, --blend art/blender/out/arena.blend
Export pour Unity, sans rendu :
    blender -b --factory-startup -P art/blender/arena.py -- --no-render --fbx apps/arena/Assets/Arena/Models/Arena.fbx
Le script est la source de vérité : la scène se régénère à l'identique (graine fixe).
"""
import argparse
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

# Palette « nuit de stade » (D-017), en sRGB
NIGHT = "#10121B"
SURFACE = "#1A1D2A"
IVORY = "#F5F0E6"
CAMP_A = "#F29A38"
CAMP_B = "#4BA3F2"
GOLD = "#F2C14E"

# Dimensions en mètres
FIELD_A, FIELD_B = 24.0, 16.0  # demi-axes de l'ellipse de la piste
TIERS = 14
TREAD, RISE = 1.6, 0.9         # profondeur et hauteur d'une rangée
WALL = 1.2                     # muret entre la piste et la première rangée
SEGMENTS = 192
STAGE_R, STAGE_H = 7.5, 0.8
SEED = 7


def parse_args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--out", default="art/blender/out/arena.png")
    p.add_argument("--samples", type=int, default=64)
    p.add_argument("--width", type=int, default=1600)
    p.add_argument("--height", type=int, default=900)
    p.add_argument("--blend", default="")
    p.add_argument("--fbx", default="", help="Exporte la scène en FBX pour Unity")
    p.add_argument("--no-render", action="store_true")
    return p.parse_args(argv)


def export_fbx(path):
    """Convertit les textes en maillages, puis exporte tous les maillages (axes et échelle de Unity)."""
    fonts = [o for o in bpy.context.scene.objects if o.type == "FONT"]
    if fonts:
        bpy.ops.object.select_all(action="DESELECT")
        for o in fonts:
            o.select_set(True)
        bpy.context.view_layer.objects.active = fonts[0]
        bpy.ops.object.convert(target="MESH")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.export_scene.fbx(
        filepath=path,
        object_types={"MESH"},
        apply_scale_options="FBX_SCALE_ALL",
        bake_space_transform=True,
        mesh_smooth_type="FACE",
        add_leaf_bones=False,
        bake_anim=False,
    )
    print(f"FBX écrit : {path}")


def linear(hex_color):
    h = hex_color.lstrip("#")
    rgb = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255
        rgb.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return (*rgb, 1.0)


# ---------------------------------------------------------------- matériaux

def node_tree(datablock):
    if datablock.node_tree is None:  # Blender 4 ; en Blender 5 les nœuds sont toujours actifs
        datablock.use_nodes = True
    nt = datablock.node_tree
    nt.nodes.clear()
    return nt


def mat_emission(name, color, strength):
    m = bpy.data.materials.new(name)
    nt = node_tree(m)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = linear(color)
    em.inputs["Strength"].default_value = strength
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


def mat_surface(name, color, roughness, metallic=0.0):
    m = bpy.data.materials.new(name)
    nt = node_tree(m)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = linear(color)
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    nt.links.new(bsdf.outputs[0], out.inputs["Surface"])
    return m


def mat_beam(name, color, strength, opacity):
    """Faisceau de projecteur : émission très transparente."""
    m = bpy.data.materials.new(name)
    nt = node_tree(m)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Color"].default_value = linear(color)
    em.inputs["Strength"].default_value = strength
    tr = nt.nodes.new("ShaderNodeBsdfTransparent")
    mix = nt.nodes.new("ShaderNodeMixShader")
    mix.inputs[0].default_value = opacity
    nt.links.new(tr.outputs[0], mix.inputs[1])
    nt.links.new(em.outputs[0], mix.inputs[2])
    nt.links.new(mix.outputs[0], out.inputs["Surface"])
    return m


def mat_screen(name, color):
    """Écran vertical d'un créateur : dégradé vers la couleur de son camp."""
    m = bpy.data.materials.new(name)
    nt = node_tree(m)
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    coords = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    ramp = nt.nodes.new("ShaderNodeValToRGB")
    ramp.color_ramp.elements[0].position = 0.0
    ramp.color_ramp.elements[0].color = linear(SURFACE)
    ramp.color_ramp.elements[1].position = 1.0
    ramp.color_ramp.elements[1].color = linear(color)
    em = nt.nodes.new("ShaderNodeEmission")
    em.inputs["Strength"].default_value = 2.5
    nt.links.new(coords.outputs["Generated"], sep.inputs[0])
    nt.links.new(sep.outputs["Y"], ramp.inputs["Fac"])
    nt.links.new(ramp.outputs["Color"], em.inputs["Color"])
    nt.links.new(em.outputs[0], out.inputs["Surface"])
    return m


# ---------------------------------------------------------------- géométrie

def link(obj):
    bpy.context.scene.collection.objects.link(obj)
    return obj


def mesh_object(name, bm, materials):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = link(bpy.data.objects.new(name, me))
    for m in materials:
        obj.data.materials.append(m)
    return obj


def on_ellipse(a, b, t):
    return a * math.cos(t), b * math.sin(t)


def build_stands(mat):
    """Gradins en escalier : muret, puis marche et contremarche pour chaque rangée."""
    bm = bmesh.new()

    def ring(a, b, z):
        return [bm.verts.new((*on_ellipse(a, b, 2 * math.pi * i / SEGMENTS), z)) for i in range(SEGMENTS)]

    def bridge(r1, r2):
        for i in range(SEGMENTS):
            j = (i + 1) % SEGMENTS
            bm.faces.new((r1[i], r1[j], r2[j], r2[i]))

    z = WALL
    prev = ring(FIELD_A, FIELD_B, z)
    bridge(ring(FIELD_A, FIELD_B, 0.0), prev)
    for k in range(TIERS):
        a, b = FIELD_A + (k + 1) * TREAD, FIELD_B + (k + 1) * TREAD
        tread_end = ring(a, b, z)
        bridge(prev, tread_end)
        z += RISE
        prev = ring(a, b, z)
        bridge(tread_end, prev)
    outer_a, outer_b = FIELD_A + TIERS * TREAD, FIELD_B + TIERS * TREAD
    bridge(prev, ring(outer_a, outer_b, 0.0))
    return mesh_object("Stands", bm, [mat])


def build_crowd(mats, rng):
    """Une lumière par spectateur : orange côté camp A (x < 0), bleu côté camp B."""
    bm = bmesh.new()
    size = 0.16
    for k in range(TIERS):
        a, b = FIELD_A + (k + 0.5) * TREAD, FIELD_B + (k + 0.5) * TREAD
        z = WALL + k * RISE + 0.9
        perimeter = 2 * math.pi * math.sqrt((a * a + b * b) / 2)
        count = int(perimeter / 0.5)
        for i in range(count):
            if rng.random() < 0.28:
                continue  # sièges vides
            t = 2 * math.pi * (i + rng.uniform(-0.3, 0.3)) / count
            x, y = on_ellipse(a + rng.uniform(-0.4, 0.4), b + rng.uniform(-0.4, 0.4), t)
            pos = Matrix.Translation((x, y, z + rng.uniform(-0.15, 0.25)))
            cube = bmesh.ops.create_cube(bm, size=size, matrix=pos)
            roll = rng.random()
            side = 0 if x < 0 else 2
            index = 4 if roll < 0.04 else side + (1 if roll < 0.3 else 0)
            for f in {f for v in cube["verts"] for f in v.link_faces}:
                f.material_index = index
    return mesh_object("Crowd", bm, mats)


def build_floor(mat_floor, mat_a, mat_b):
    """Piste brillante et anneaux lumineux, moitié orange, moitié bleue."""
    bm = bmesh.new()
    center = bm.verts.new((0, 0, 0))
    rim = [bm.verts.new((*on_ellipse(FIELD_A, FIELD_B, 2 * math.pi * i / SEGMENTS), 0)) for i in range(SEGMENTS)]
    for i in range(SEGMENTS):
        bm.faces.new((center, rim[i], rim[(i + 1) % SEGMENTS]))
    floor = mesh_object("Floor", bm, [mat_floor])

    bm = bmesh.new()
    for a, b, w in ((11.0, 8.5, 0.14), (15.0, 10.6, 0.10), (19.5, 13.0, 0.08)):
        inner = [bm.verts.new((*on_ellipse(a, b, 2 * math.pi * i / SEGMENTS), 0.02)) for i in range(SEGMENTS)]
        outer = [bm.verts.new((*on_ellipse(a + w, b + w, 2 * math.pi * i / SEGMENTS), 0.02)) for i in range(SEGMENTS)]
        for i in range(SEGMENTS):
            j = (i + 1) % SEGMENTS
            f = bm.faces.new((inner[i], inner[j], outer[j], outer[i]))
            f.material_index = 0 if f.calc_center_median().x < 0 else 1
    mesh_object("FloorRings", bm, [mat_a, mat_b])
    return floor


def build_chevrons(mat_gold):
    """Frise dorée en zigzag sur le muret : la touche afro-futuriste."""
    bm = bmesh.new()
    count = 150
    for i in range(count):
        t = 2 * math.pi * i / count
        x, y = on_ellipse(FIELD_A - 0.03, FIELD_B - 0.03, t)
        normal = Vector((x / FIELD_A ** 2, y / FIELD_B ** 2, 0)).normalized()
        tangent = Vector((-normal.y, normal.x, 0))
        base = Vector((x, y, 0.25)) - normal * 0.01
        up = Vector((0, 0, 0.7))
        w = tangent * 0.38
        if i % 2:
            tri = (base - w, base + w, base + up)
        else:
            tri = (base - w + up, base + w + up, base)
        bm.faces.new([bm.verts.new(p) for p in tri])
    return mesh_object("Frieze", bm, [mat_gold])


def add_text(name, body, size, location, mat, extrude=0.04):
    cu = bpy.data.curves.new(name, "FONT")
    cu.body = body
    cu.size = size
    cu.extrude = extrude
    cu.align_x = "CENTER"
    cu.align_y = "CENTER"
    obj = link(bpy.data.objects.new(name, cu))
    obj.location = location
    obj.rotation_euler = (math.radians(90), 0, 0)  # debout, face à la caméra
    obj.data.materials.append(mat)
    return obj


def add_plane(name, width, height, location, mat):
    bm = bmesh.new()
    w, h = width / 2, height / 2
    bm.faces.new([bm.verts.new(p) for p in ((-w, -h, 0), (w, -h, 0), (w, h, 0), (-w, h, 0))])
    obj = mesh_object(name, bm, [mat])
    obj.location = location
    obj.rotation_euler = (math.radians(90), 0, 0)
    return obj


def add_silhouette(side, x, z_center, mat):
    """Silhouette du créateur sur son écran, en attendant sa vraie vidéo."""
    bm = bmesh.new()

    def fan(cx, cz, rx, rz, start, end, n=40):
        c = bm.verts.new((cx, 0, cz))
        pts = [bm.verts.new((cx + rx * math.cos(a), 0, cz + rz * math.sin(a)))
               for a in (start + (end - start) * i / n for i in range(n + 1))]
        for i in range(n):
            bm.faces.new((c, pts[i], pts[i + 1]))

    fan(x, z_center + 0.55, 0.62, 0.75, 0, 2 * math.pi)  # tête
    fan(x, z_center - 3.7, 1.7, 3.4, 0, math.pi)         # épaules et buste
    obj = mesh_object(f"Silhouette{side}", bm, [mat])
    obj.location.y = -0.04


def build_stage(mats):
    bpy.ops.mesh.primitive_cylinder_add(vertices=96, radius=STAGE_R, depth=STAGE_H, location=(0, 0, STAGE_H / 2))
    stage = bpy.context.active_object
    stage.name = "Stage"
    stage.data.materials.append(mats["stage"])
    bpy.ops.mesh.primitive_torus_add(major_radius=STAGE_R, minor_radius=0.07, location=(0, 0, STAGE_H))
    bpy.context.active_object.name = "StageEdge"
    bpy.context.active_object.data.materials.append(mats["gold_strong"])

    # Deux écrans verticaux, au format d'une vidéo de téléphone
    sw, sh = 4.2, 7.5
    z = STAGE_H + 0.4 + sh / 2
    for side, x, screen, frame in (("A", -3.1, mats["screen_a"], mats["camp_a_strong"]),
                                   ("B", 3.1, mats["screen_b"], mats["camp_b_strong"])):
        add_plane(f"Frame{side}", sw + 0.3, sh + 0.3, (x, 0.06, z), frame)
        add_plane(f"Screen{side}", sw, sh, (x, 0.0, z), screen)
        add_silhouette(side, x, z, mats["silhouette"])
    add_text("VS", "VS", 1.3, (0, -1.4, z + 0.5), mats["gold_strong"], extrude=0.15)
    add_text("NameA", "SÈNA", 0.9, (-3.1, -0.2, STAGE_H + 0.25 + sh + 0.9), mats["camp_a_text"])
    add_text("NameB", "BIO", 0.9, (3.1, -0.2, STAGE_H + 0.25 + sh + 0.9), mats["camp_b_text"])


def build_sponsor_boards(mats):
    """Deux panneaux du sponsor sur la piste, de part et d'autre de la scène, tournés vers le centre."""
    for side in (-1, 1):
        x, y = on_ellipse(FIELD_A - 1.5, FIELD_B - 1.5, math.radians(90 + side * 42))
        rz = math.atan2(-x, y)
        facing = Vector((math.sin(rz), -math.cos(rz), 0))
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, 0.9))
        board = bpy.context.active_object
        board.name = f"SponsorBoard{side:+d}"
        board.scale = (7.5, 0.15, 1.5)
        board.rotation_euler = (0, 0, rz)
        board.data.materials.append(mats["board"])
        text = add_text(f"SponsorText{side:+d}", "VOTRE MARQUE", 0.8, Vector((x, y, 0.9)) + facing * 0.1, mats["ivory"])
        text.rotation_euler = (math.radians(90), 0, rz)


def build_rim(mats, rng):
    """Mâts lumineux sur le haut des tribunes et faisceaux vers la scène."""
    outer_a, outer_b = FIELD_A + TIERS * TREAD + 0.8, FIELD_B + TIERS * TREAD + 0.8
    top = WALL + TIERS * RISE
    masts = 20
    for i in range(masts):
        t = 2 * math.pi * (i + 0.5) / masts
        x, y = on_ellipse(outer_a, outer_b, t)
        if y < -4:
            continue  # rien devant la caméra
        camp = "a" if x < 0 else "b"
        bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, top + 3))
        mast = bpy.context.active_object
        mast.name = f"Mast{i}"
        mast.scale = (0.25, 0.25, 6)
        mast.data.materials.append(mats[f"camp_{camp}_strong"])
        if i % 2:
            continue
        source = Vector((x, y, top + 6.2))
        target = Vector((x, y, 0)).normalized() * 9.5  # flaque de lumière au pied de la scène, côté du camp
        d = target - source
        bpy.ops.mesh.primitive_cone_add(vertices=32, radius1=0.25, radius2=2.6, depth=d.length,
                                        location=source + d / 2)
        beam = bpy.context.active_object
        beam.name = f"Beam{i}"
        beam.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
        beam.data.materials.append(mats[f"beam_{camp}"])
        try:
            beam.visible_shadow = False
        except AttributeError:
            pass

    bpy.ops.mesh.primitive_torus_add(major_radius=13, minor_radius=0.1, location=(0, 0, 21))
    bpy.context.active_object.name = "Crown"
    bpy.context.active_object.data.materials.append(mats["gold_soft"])


# ---------------------------------------------------------------- scène

def setup_world():
    world = bpy.data.worlds.new("Night")
    nt = node_tree(world)
    out = nt.nodes.new("ShaderNodeOutputWorld")
    bg = nt.nodes.new("ShaderNodeBackground")
    bg.inputs["Color"].default_value = linear("#0B0C14")
    bg.inputs["Strength"].default_value = 1.0
    nt.links.new(bg.outputs[0], out.inputs["Surface"])
    bpy.context.scene.world = world


def setup_lights():
    key = bpy.data.lights.new("StageKey", "AREA")
    key.size = 9
    key.energy = 3500
    key.color = linear(IVORY)[:3]
    link(bpy.data.objects.new("StageKey", key)).location = (0, -2, 16)


def setup_camera():
    cam = bpy.data.cameras.new("Camera")
    cam.lens = 24
    obj = link(bpy.data.objects.new("Camera", cam))
    obj.location = Vector((0, -54, 25))
    obj.rotation_euler = (Vector((0, 4, 3)) - obj.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = obj


def setup_render(args):
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = args.samples
    sc.cycles.use_denoising = True
    sc.cycles.max_bounces = 4
    sc.cycles.diffuse_bounces = 2
    sc.cycles.glossy_bounces = 3
    sc.cycles.transparent_max_bounces = 12
    sc.render.resolution_x = args.width
    sc.render.resolution_y = args.height
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    try:
        sc.view_settings.view_transform = "AgX"
        sc.view_settings.look = "AgX - Punchy"
    except TypeError:
        pass


def main():
    args = parse_args()
    rng = random.Random(SEED)
    bpy.ops.wm.read_factory_settings(use_empty=True)

    mats = {
        "stand": mat_surface("stands", SURFACE, 0.55),
        "floor": mat_surface("floor", SURFACE, 0.16, metallic=0.6),
        "stage": mat_surface("stage", NIGHT, 0.2, metallic=0.4),
        "board": mat_surface("board", NIGHT, 0.4),
        "screen_a": mat_screen("screen_a", CAMP_A),
        "screen_b": mat_screen("screen_b", CAMP_B),
        "camp_a_strong": mat_emission("camp_a_strong", CAMP_A, 14),
        "camp_b_strong": mat_emission("camp_b_strong", CAMP_B, 14),
        "camp_a_text": mat_emission("camp_a_text", CAMP_A, 6),
        "camp_b_text": mat_emission("camp_b_text", CAMP_B, 6),
        "camp_a_ring": mat_emission("camp_a_ring", CAMP_A, 2.5),
        "camp_b_ring": mat_emission("camp_b_ring", CAMP_B, 2.5),
        "silhouette": mat_surface("silhouette", NIGHT, 1.0),
        "gold_strong": mat_emission("gold_strong", GOLD, 12),
        "gold_soft": mat_emission("gold_soft", GOLD, 5),
        "ivory": mat_emission("ivory", IVORY, 4),
        "beam_a": mat_beam("beam_a", CAMP_A, 3, 0.07),
        "beam_b": mat_beam("beam_b", CAMP_B, 3, 0.07),
    }
    crowd = [
        mat_emission("crowd_a", CAMP_A, 5),
        mat_emission("crowd_a_bright", CAMP_A, 16),
        mat_emission("crowd_b", CAMP_B, 5),
        mat_emission("crowd_b_bright", CAMP_B, 16),
        mat_emission("crowd_flash", IVORY, 12),
    ]

    build_stands(mats["stand"])
    build_crowd(crowd, rng)
    build_floor(mats["floor"], mats["camp_a_ring"], mats["camp_b_ring"])
    build_chevrons(mats["gold_strong"])
    build_stage(mats)
    build_sponsor_boards(mats)
    build_rim(mats, rng)
    setup_world()
    setup_lights()
    setup_camera()
    setup_render(args)

    if args.blend:
        os.makedirs(os.path.dirname(os.path.abspath(args.blend)), exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.abspath(args.blend))
    if not args.no_render:
        out = os.path.abspath(args.out)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        bpy.context.scene.render.filepath = out
        bpy.ops.render.render(write_still=True)
        print(f"Rendu écrit : {out}")
    if args.fbx:
        export_fbx(os.path.abspath(args.fbx))


main()
