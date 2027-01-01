"""Rebuild GLBs from the original rig and the CC0 MakeHuman mesh. See docs/realism.md."""

import hashlib, json, struct, subprocess, sys
from pathlib import Path
from math import sin, cos, pi
import numpy as np
from PIL import Image


def weave():
    # A seamless 16 cm swatch. Mipmaps suppress the stitches at broadcast distance.
    y, x = np.indices((256, 256), dtype=float) / 256
    chevron = np.abs((x * 2) % 1 - 0.5)
    panel = np.cos(2 * pi * (4 * y + chevron))
    thread = np.cos(2 * pi * 32 * y) * np.cos(2 * pi * 64 * x)
    stitch = np.cos(2 * pi * (64 * x + np.sin(2 * pi * 32 * y) * 0.26))
    dye = 233 + 7 * panel + 6 * (panel > 0.78) + 9 * thread + 6 * stitch
    pixels = np.repeat(np.clip(dye, 0, 255).astype("uint8")[:, :, None], 3, axis=2)
    Image.fromarray(pixels).save("assets/models/technical_knit.png")


base = Path(sys.argv[1]).read_bytes()
assert (
    hashlib.sha256(base).hexdigest()
    == "8e761e6624b8f54536409135d1636da63b32486a90d4897f84e121d144f6fb4c"
)
points, faces = [], []
for line in base.decode().splitlines():
    if line.startswith("v "):
        points.append(list(map(float, line.split()[1:])))
    if line.startswith("g "):
        group = line.split()[1]
    if line.startswith("f ") and group == "body":
        face = [int(i.split("/")[0]) - 1 for i in line.split()[1:]]
        if min(points[i][1] for i in face) > 5.57:
            faces.append(face)


def unit(v):
    return v / np.maximum(1e-10, np.linalg.norm(v, axis=-1, keepdims=True))


def add(mat, bone, verts, tris, colors=None, blend=None):
    vs, fs, cs, js, ws = surfaces[mat]
    fs.extend(np.array(tris) + len(vs))
    vs.extend(verts)
    cs.extend(colors if colors is not None else np.ones((len(verts), 3)))
    for i in range(len(verts)):
        other, t = blend[i] if blend else (bone, 0)
        js.append([bones[bone], bones[other], 0, 0])
        ws.append([1 - t, t, 0, 0])


def tube(mat, bone, start, end, rings, n=24, cloth=False, blend=None):
    # Elliptical cross sections in metres. Positive winding points outwards.
    a = np.array(start)
    y = unit(np.subtract(end, a))
    x = unit(np.cross(y, [0, 0, 1] if abs(y[2]) < 0.95 else [0, 1, 0]))
    z = np.cross(x, y)
    vs = []
    fs = []
    cs = []
    weights = []
    for k, (t, w, d) in enumerate(rings):
        for j in range(n):
            u = 2 * pi * j / n
            fold = (
                sin(11 * u + t * 6)
                + 0.55 * sin(19 * u - 9 * t)
                + 0.7 * sin(5 * u + 19 * t)
            )
            r = 1 + (0.022 * fold if cloth else 0)
            vs.append(a + y * t + r * (x * w * cos(u) + z * d * sin(u)))
            shade = 0.92 + 0.07 * fold if cloth else 1
            if mat == "jersey" and abs(sin(u)) < 0.22:
                shade *= 0.47
            cs.append(np.ones(3) * shade)
            if blend:
                weights.append(blend(t))
            i = k * n + j
            h = k * n + (j + 1) % n
            if k:
                fs.extend([(i - n, i, h), (i - n, h, h - n)])
    add(mat, bone, vs, fs, cs, weights)


def oval(mat, bone, center, radii, n=12):
    tube(
        mat,
        bone,
        center,
        np.add(center, [0, 1, 0]),
        [
            (radii[1] * sin(t), radii[0] * cos(t), radii[2] * cos(t))
            for t in np.linspace(-pi / 2, pi / 2, 9)
        ],
        n,
    )


def band(mat, bone, a, b, r):
    length = np.linalg.norm(np.subtract(b, a))
    tube(mat, bone, a, b, [(0, r, r), (length, r, r)], 10)


def head(index):
    keys = sorted(set(sum(faces, [])))
    lookup = {v: i for i, v in enumerate(keys)}
    verts = []
    cs = []
    blend = []
    fs = []
    for i in keys:
        x, y, z = points[i]
        jaw = np.clip((7.13 - y) * 1.4, 0, 1)
        # Widen jaw and neck, add brow relief and cheek colour.
        verts.append(
            (
                -x
                * (0.109 + 0.003 * index + 0.014 * jaw)
                * min(1, 0.46 / max(0.01, abs(x)) if y < 5.99 else 1),
                1.735 + (y - 7.28) * 0.111,
                (0.50 - z) * 0.109
                - 0.004 * np.exp(-(((y - 7.46) / 0.085) ** 2)) * max(z, 0),
            )
        )
        shade = 0.96 + 0.035 * sin(i * 31.5)
        c = np.array([1, 0.91, 0.87]) * shade
        if z > 1.46 and abs(y - 6.65) < 0.076 and abs(x) < 0.25:
            c *= [0.88, 0.69, 0.67]
        if z > 1.30 and abs(y - 7.30) < 0.09:
            c *= 0.81
        if y < 6.63 and z > 0.65:
            c *= 0.86 if index == 0 else 0.71
        if y > 7.68 + 0.26 * (z - 1.22) - 0.14 * abs(x) or (z < 0.28 and y > 6.98):
            c = np.array([0.051, 0.044, 0.045]) * (0.6 + 0.6 * sin(i) ** 2)
        cs.append(c)
        blend.append(("torso", float(np.clip((6.32 - y) * 1.6, 0, 1))))
    for f in faces:
        for k in range(1, len(f) - 1):
            fs.append([lookup[q] for q in (f[0], f[k], f[k + 1])])
    add("skin", "head", verts, fs, cs, blend)
    for s in [-1, 1]:
        x = s * 0.308 * (0.109 + 0.003 * index)
        oval("white", "head", (x, 1.735, -0.081), (0.015, 0.014, 0.015), 20)
        oval("iris", "head", (x, 1.735, -0.095), (0.006, 0.006, 0.0015))
        oval("pupil", "head", (x, 1.735, -0.096), (0.003, 0.003, 0.001))
        band(
            "hair",
            "head",
            (s * 0.016, 1.752, -0.114),
            (s * 0.048, 1.756, -0.105),
            0.0038,
        )
        band(
            "hair",
            "head",
            (s * 0.048, 1.756, -0.105),
            (s * 0.063, 1.750, -0.093),
            0.0028,
        )
    # Fitted crop, with individual swept ridges.
    for i in range(-10, 11):
        x = i * 0.007
        h = (1 - (x / 0.084) ** 2) ** 0.5
        oval(
            "hair",
            "head",
            (
                x,
                1.773 + (0.087 + 0.011 * (index == 0)) * h,
                -0.012 + 0.013 * sin(i * 0.19),
            ),
            (0.017, 0.015, 0.074 * h),
            14,
        )


def kit():
    tube(
        "shorts",
        "hips",
        (0, 0.89, 0),
        (0, 1, 0),
        [
            (0, 0.12, 0.073),
            (0.05, 0.194, 0.12),
            (0.13, 0.201, 0.128),
            (0.21, 0.173, 0.11),
        ],
        36,
        True,
    )
    rings = []
    for t in np.linspace(0, 0.51, 32):
        w = np.interp(
            t,
            [0, 0.12, 0.31, 0.42, 0.47, 0.51],
            [0.196, 0.181, 0.224, 0.246, 0.208, 0.08],
        )
        d = np.interp(
            t, [0, 0.14, 0.34, 0.45, 0.51], [0.135, 0.124, 0.149, 0.119, 0.077]
        )
        ripple = 0.0025 * sin(t * 115) * max(0, 1 - t * 3)
        rings.append((t, w + ripple, d + ripple))
    tube(
        "jersey",
        "torso",
        (0, 1.046, 0),
        (0, 2, 0),
        rings,
        64,
        True,
        lambda t: ("hips", max(0, 0.66 - t * 5)),
    )
    tube(
        "trim",
        "torso",
        (0, 1.54, 0),
        (0, 2, 0),
        [(0, 0.113, 0.095), (0.012, 0.102, 0.083), (0.02, 0.085, 0.077)],
        40,
    )
    for s in [-1, 1]:
        band("trim", "torso", (s * 0.09, 1.546, -0.045), (0, 1.472, -0.136), 0.006)
    # Shield and shirt numbers, attached to the same torso bone.
    oval("crest", "torso", (-0.095, 1.414, -0.143), (0.022, 0.027, 0.005))
    for s in [-1, 1]:
        scale = 0.041 if s < 0 else 0.083
        cx = 0.073 if s < 0 else 0
        for j, (a, b) in enumerate(
            [
                ((-0.45, 1), (0.45, 1)),
                ((0.45, 1), (0.45, 0)),
                ((0.45, 0), (0.45, -1)),
                ((-0.45, -1), (0.45, -1)),
                ((-0.45, 0), (-0.45, -1)),
                ((-0.45, 1), (-0.45, 0)),
                ((-0.45, 0), (0.45, 0)),
            ]
        ):
            if j not in digits:
                continue

            def point(q):
                return (cx + q[0] * scale * s, 1.33 + q[1] * scale, s * 0.155)

            band("white", "torso", point(a), point(b), scale * 0.115)


def limbs(tag, s):
    thigh, shin, arm, fore, hand, boot = [
        p + "_" + tag for p in ("thigh", "shin", "upper_arm", "forearm", "hand", "boot")
    ]

    def segment(bone, length):
        m = rest[bones[bone]]
        return m[:3, 3] - m[:3, 1] * length / 2, m[:3, 3] + m[:3, 1] * length / 2

    hip, knee = segment(thigh, 0.53)
    _, ankle = segment(shin, 0.53)
    shoulder, elbow = segment(arm, 0.30)
    _, wrist = segment(fore, 0.30)
    tube(
        "shorts",
        thigh,
        hip,
        knee,
        [
            (-0.07, 0.054, 0.065),
            (-0.014, 0.108, 0.125),
            (0.082, 0.116, 0.13),
            (0.18, 0.108, 0.123),
            (0.25, 0.111, 0.111),
            (0.274, 0.108, 0.11),
            (0.28, 0.085, 0.087),
        ],
        32,
        True,
        lambda t: ("hips", np.clip(0.58 - 3 * t, 0, 0.85)),
    )
    tube("trim", thigh, hip, knee, [(0.252, 0.113, 0.115), (0.263, 0.113, 0.115)], 32)
    tube(
        "skin",
        thigh,
        hip,
        knee,
        [
            (0.19, 0.094, 0.099),
            (0.29, 0.092, 0.098),
            (0.36, 0.08, 0.088),
            (0.44, 0.066, 0.072),
            (0.51, 0.063, 0.069),
            (0.56, 0.058, 0.059),
            (0.585, 0.03, 0.034),
        ],
        blend=lambda t: (shin, np.clip((t - 0.45) * 6, 0, 0.7)),
    )
    oval("skin", shin, knee, (0.064, 0.067, 0.066))
    tube(
        "trim",
        shin,
        knee,
        ankle,
        [
            (0.018, 0.059, 0.06),
            (0.07, 0.065, 0.067),
            (0.14, 0.071, 0.078),
            (0.21, 0.065, 0.073),
            (0.33, 0.049, 0.057),
            (0.43, 0.037, 0.045),
            (0.50, 0.043, 0.047),
            (0.548, 0.043, 0.04),
        ],
    )
    for t in [0.061, 0.084]:
        tube(
            "jersey", shin, knee, ankle, [(t, 0.069, 0.071), (t + 0.012, 0.069, 0.072)]
        )
    tube(
        "jersey",
        arm,
        shoulder,
        elbow,
        [
            (-0.115, 0.021, 0.026),
            (-0.073, 0.074, 0.076),
            (-0.025, 0.085, 0.092),
            (0.035, 0.085, 0.092),
            (0.103, 0.08, 0.084),
            (0.182, 0.074, 0.079),
            (0.19, 0.059, 0.061),
        ],
        32,
        True,
        lambda t: ("torso", np.clip(0.42 - 4 * t, 0, 0.9)),
    )
    tube("trim", arm, shoulder, elbow, [(0.162, 0.079, 0.084), (0.174, 0.079, 0.084)])
    mat = "shorts" if keeper else "skin"
    tube(
        mat,
        arm,
        shoulder,
        elbow,
        [
            (0.105, 0.061, 0.06),
            (0.175, 0.063, 0.065),
            (0.23, 0.051, 0.055),
            (0.302, 0.047, 0.048),
            (0.334, 0.024, 0.024),
        ],
        blend=lambda t: (fore, np.clip((t - 0.25) * 9, 0, 0.7)),
    )
    tube(
        mat,
        fore,
        elbow,
        wrist,
        [
            (-0.037, 0.022, 0.021),
            (0, 0.047, 0.046),
            (0.055, 0.054, 0.056),
            (0.123, 0.048, 0.051),
            (0.218, 0.034, 0.036),
            (0.30, 0.031, 0.027),
            (0.32, 0.02, 0.021),
        ],
    )

    def local(x, y, z):
        return wrist + rest[bones[hand]][:3, :3] @ np.array([x, y, z])

    glove = "white" if keeper else "skin"
    size = 1.22 if keeper else 1
    tube(
        glove,
        hand,
        wrist,
        local(0, 1, 0),
        [
            (t, w * size, d * size)
            for t, w, d in [
                (-0.026, 0.029, 0.028),
                (0.02, 0.04, 0.026),
                (0.065, 0.042, 0.023),
                (0.088, 0.035, 0.017),
            ]
        ],
    )
    for j in range(4):
        x = (j - 1.5) * 0.019 * size
        tip = local(x * 1.14, [0.143, 0.163, 0.155, 0.141][j] * size, -0.016)
        band(glove, hand, local(x, 0.068, 0), tip, 0.0105 * size)
        oval(glove, hand, tip, (0.0105 * size,) * 3)
        if keeper:
            for side in [-1, 1]:
                for y0, y1, color in [
                    (0.04, 0.086, "boot"),
                    (0.09, 0.12, "jersey"),
                    (0.123, 0.146, "boot"),
                ]:
                    pad_z = side * 0.014 - max(0, y0 - 0.065) * 0.16
                    band(
                        color,
                        hand,
                        local(x, y0, pad_z),
                        local(x, y1, pad_z - 0.004),
                        0.008,
                    )

    band(glove, hand, local(s * 0.029, 0.012, 0), local(s * 0.062, 0.08, -0.022), 0.016)
    if keeper:
        for side in [-1, 1]:
            band(
                "jersey",
                hand,
                local(-0.039, 0.015, 0.03 * side),
                local(0.039, 0.015, 0.03 * side),
                0.009,
            )
        tube(
            "boot",
            hand,
            wrist,
            local(0, 1, 0),
            [(-0.048, 0.044, 0.04), (-0.008, 0.045, 0.042)],
        )
        tube(
            "crest",
            hand,
            wrist,
            local(0, 1, 0),
            [(-0.025, 0.046, 0.043), (-0.016, 0.046, 0.043)],
        )
    foot = rest[bones[boot]][:3, 3]
    for i in range(5):
        for side in [-1, 1]:
            band(
                "white",
                boot,
                foot + [side * 0.027, 0.044 + i * 0.004, -0.04 + i * 0.017],
                foot + [-side * 0.027, 0.048 + i * 0.004, -0.023 + i * 0.017],
                0.002,
            )
    for side in [-1, 1]:
        for z in [-0.089, -0.046, 0.066]:
            oval("boot", boot, foot + [side * 0.034, -0.048, z], (0.009, 0.008, 0.01))


def accessor(data, kind, dtype="<f4"):
    arr = np.asarray(data, dtype=dtype)
    offset = len(blob)
    blob.extend(arr.tobytes())
    blob.extend(bytes(-len(blob) % 4))
    views.append(dict(buffer=0, byteOffset=offset, byteLength=arr.nbytes))
    item = dict(
        bufferView=len(views) - 1,
        componentType={"<f4": 5126, "<u4": 5125, "B": 5121}[dtype],
        count=len(arr),
        type=kind,
    )
    if kind == "VEC3":
        item.update(min=arr.min(0).tolist(), max=arr.max(0).tolist())
    accessors.append(item)
    return len(accessors) - 1


def original(index):
    a = model["accessors"][index]
    v = model["bufferViews"][a["bufferView"]]
    dtype = {5126: "<f4", 5121: "B", 5123: "<u2", 5125: "<u4"}[a["componentType"]]
    return np.frombuffer(
        binary[v.get("byteOffset", 0) :][: v["byteLength"]], dtype
    ).reshape(a["count"], -1)


weave()
manifest = []
for index, role in enumerate(["cobalt_striker", "amber_keeper", "graphite_defender"]):
    path = Path("assets/models") / (role + ".glb")
    src = subprocess.check_output(
        ["git", "show", "467efb86844568dacb1c51cca83ed20b33cee0fe:" + str(path)]
    )
    end = 20 + struct.unpack_from("<I", src, 12)[0]
    model = json.loads(src[20:end])
    binary = src[end + 8 :]
    skin = model["skins"][0]
    bones = {model["nodes"][q]["name"]: i for i, q in enumerate(skin["joints"])}
    inverse = original(skin["inverseBindMatrices"])
    rest = np.linalg.inv(inverse.reshape(-1, 4, 4).transpose(0, 2, 1))
    keeper = index == 1
    digits = [[0, 1, 2, 3, 5, 6], [1, 2], [0, 2, 3, 4, 5, 6]][index]
    colors = dict(
        skin=[[0.43, 0.222, 0.133], [0.29, 0.132, 0.067], [0.165, 0.068, 0.039]][index],
        jersey=[[0.014, 0.107, 0.335], [0.79, 0.184, 0.008], [0.032, 0.043, 0.069]][
            index
        ],
        shorts=[0.012, 0.024, 0.046],
        trim=[0.56, 0.63, 0.68] if index == 0 else [0.079, 0.111, 0.145],
        white=[0.69, 0.72, 0.69],
        hair=[0.014, 0.009, 0.007],
        iris=[0.052, 0.035, 0.022],
        pupil=[0.004, 0.003, 0.002],
        boot=[0.024, 0.034, 0.048],
        crest=[0.87, 0.49, 0.046],
    )
    surfaces = {k: ([], [], [], [], []) for k in colors}
    # Retain the fitted boot uppers and outsoles from the authored Blender model.
    for p in model["meshes"][0]["primitives"]:
        name = model["materials"][p["material"]]["name"].removeprefix(role + "_")
        if name not in ("boot", "shorts", "boot_accent"):
            continue
        v = original(p["attributes"]["POSITION"])
        joints = original(p["attributes"]["JOINTS_0"])[:, 0]
        tri = original(p["indices"]).reshape(-1, 3)
        for bone in ["boot_l", "boot_r"]:
            f = tri[joints[tri[:, 0]] == bones[bone]]
            if not len(f):
                continue
            ids, idx = np.unique(f.flatten(), return_inverse=True)
            add(
                "crest" if name == "boot_accent" else name,
                bone,
                v[ids],
                idx.reshape(-1, 3),
            )
    head(index)
    kit()
    limbs("l", -1)
    limbs("r", 1)
    blob = bytearray()
    views = []
    accessors = []
    prims = []
    model["images"] = [{"uri": "technical_knit.png"}]
    model["textures"] = [{"source": 0}]
    model["materials"] = []
    skin["inverseBindMatrices"] = accessor(inverse, "MAT4")
    for name, (v, f, c, j, w) in sorted(surfaces.items()):
        v = np.array(v)
        f = np.array(f)
        normals = np.zeros_like(v)
        a, b, d = v[f].transpose(1, 0, 2)
        cross = np.cross(b - a, d - a)
        for col in f.T:
            np.add.at(normals, col, cross)
        attrs = dict(
            POSITION=accessor(v, "VEC3"),
            NORMAL=accessor(unit(normals), "VEC3"),
            COLOR_0=accessor(np.clip(c, 0, 1), "VEC3"),
            JOINTS_0=accessor(j, "VEC4", "B"),
            WEIGHTS_0=accessor(w, "VEC4"),
        )
        fabric = name in ("jersey", "shorts")
        if fabric:
            # Use bind coordinates so detail bends with the garment.
            uv = (
                np.column_stack((v[:, 0] + 0.53 * v[:, 2], v[:, 1] - 0.23 * v[:, 2]))
                / 0.16
            )
            attrs["TEXCOORD_0"] = accessor(uv, "VEC2")
        prims.append(
            dict(
                attributes=attrs,
                indices=accessor(f.flatten(), "SCALAR", "<u4"),
                material=len(model["materials"]),
            )
        )
        pbr = dict(
            baseColorFactor=colors[name] + [1],
            metallicFactor=0,
            roughnessFactor={"skin": 0.59, "boot": 0.38, "iris": 0.24}.get(name, 0.84),
        )
        if fabric:
            pbr["baseColorTexture"] = {"index": 0}
        model["materials"].append(
            dict(name=role + "_" + name, pbrMetallicRoughness=pbr)
        )
    model["meshes"][0]["primitives"] = prims
    model.update(
        buffers=[dict(byteLength=len(blob))], accessors=accessors, bufferViews=views
    )
    model["asset"]["generator"] = "FreeKick realism_players.py"
    js = json.dumps(model, separators=(",", ":")).encode()
    js += b" " * (-len(js) % 4)
    path.write_bytes(
        struct.pack("<4sIII4s", b"glTF", 2, len(js) + len(blob) + 28, len(js), b"JSON")
        + js
        + struct.pack("<I4s", len(blob), b"BIN\0")
        + blob
    )
    manifest.append(
        dict(
            role=role,
            vertices=sum(len(v[0]) for v in surfaces.values()),
            triangles=sum(len(v[1]) for v in surfaces.values()),
            bones=len(bones),
        )
    )
Path("assets/models/original_players_manifest.json").write_text(
    json.dumps(manifest, indent=2) + "\n"
)
