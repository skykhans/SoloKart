"""Blender 5.3 --background --factory-startup --python tools/driver_costume.py
Run from the repository root before tools/build_characters.gd. Units are metres.
"""
import json
from math import sin, cos, tau
from pathlib import Path

import bpy
import bmesh


def panel(rings, bone, cloth, smooth=True):
    # Coordinates in local bone space. Model in Z-up and return Godot Y-up.
    mesh = bmesh.new()
    rows = [[mesh.verts.new((x, -z, y)) for x, y, z in ring] for ring in rings]
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)):
            mesh.faces.new((a[i-1], a[i], b[i], b[i-1]))
    mesh.faces.new(rows[0])
    mesh.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    if smooth:
        bmesh.ops.subdivide_edges(mesh, edges=list(mesh.edges), cuts=1, use_grid_fill=True, smooth=0.32)
    bmesh.ops.triangulate(mesh, faces=list(mesh.faces))
    mesh.verts.index_update()
    points = [[round(x, 6), round(z, 6), round(-y, 6)] for x,y,z in (v.co for v in mesh.verts)]
    triangles = [v.index for face in mesh.faces for v in reversed(list(face.verts))]
    mesh.free()
    pieces.append([cloth, bone, points, triangles])


def oval(y, width, depth, offset=0, num=12):
    return [(width*cos(tau*i/num), y, offset+depth*sin(tau*i/num)) for i in range(num)]


out = []
for driver in range(5):
    pieces = []
    for side in ('LeftFoot', 'RightFoot'):
        panel([oval(-.108,.083,.146,-.054), oval(-.064,.085,.154,-.06),
               oval(-.029,.081,.137,-.049), oval(.02,.071,.082), oval(.09,.073,.072)], side, 'leather')
        panel([oval(-.098,.086,.153,-.055),oval(-.083,.086,.155,-.055)],side,'gold',False)
    for side,sign in [('Left',-1),('Right',1)]:
        # Nested shoulder shells with a curved rim and inset jade stud.
        def cap(h, r):
            return [(sign*(.18+.127*r*cos(a)),h-.043*r*cos(a),.109*r*sin(a))
                    for a in (i*tau/16 for i in range(16))]
        panel([cap(-.037,.98),cap(.01,1),cap(.059,.81),cap(.088,.48),cap(.092,.13)],side+'Shoulder','gold',False)
        panel([cap(-.021,1.025),cap(.003,1.029)],side+'Shoulder','jade',False)
        panel([cap(.065,.78),cap(.091,.46),cap(.096,.13)],side+'Shoulder','robe',False)
        # Round, closed inner elbow and a fitted riding glove with curled fingers.
        panel([oval(h,r,r) for h,r in [(-.084,.024),(-.04,.073),(.025,.081),(.08,.036)]],side+'LowerArm','robe')
        hand = side+'Hand'
        panel([oval(h,r,d,z) for h,r,d,z in [(-.052,.025,.033,.014),(-.03,.046,.054,.016),
              (.015,.053,.062,.012),(.053,.04,.046,.008)]],hand,'leather')
        for i in range(4):
            finger = []
            for y,z,r in [(.043,-.011,.015),(.032,-.047,.016),(-.008,-.054,.015),(-.033,-.033,.013)]:
                finger.append([((i-1.5)*.024+r*cos(k*tau/7), y+.006*sin(i), z+r*sin(k*tau/7)) for k in range(7)])
            panel(finger,hand,'leather',False)
        panel([[(x-sign*shift,y,z) for x,y,z in oval(h,r,r,z0,8)] for shift,h,r,z0 in
               [(.035,.004,.021,.02),(.052,.026,.022,-.007),(.036,.036,.017,-.04)]],hand,'leather')
    # Scalloped overskirt, with a longer split at the back and a matching welt.
    def hem(t):
        ring=[]
        for i in range(32):
            a=tau*i/32
            fold=(.008+.011*t)*cos(8*a+driver*.6)
            length=(.27,.33,.25,.39,.35)[driver]+.085*sin(a)+.028*cos(4*a+driver)
            ring.append(((.201+.084*t+fold)*cos(a), .156-length*t, (.17+.047*t+fold)*sin(a)))
        return ring
    panel([hem(t) for t in (0,.35,.7,1)],'Hips','robe',False)
    panel([[(x*1.012,y,z*1.012) for x,y,z in hem(t)] for t in (.86,.92)], 'Hips','gold',False)
    # Cloisonne pendant and a polished cabochon on the crossed lapels.
    for cloth, r, depth in [('gold',.048,-.188),('jade',.035,-.197)]:
        rows=[]
        for j in range(5):
            phi=tau*(j+.07)/8.14
            rows.append([(r*sin(phi)*cos(i*tau/12), .18+1.28*r*sin(phi)*sin(i*tau/12), depth+.021*cos(phi)) for i in range(12)])
        panel(rows,'Chest',cloth,False)
    out.append(pieces)
Path('.godot/costume.json').write_text(json.dumps(out,separators=(',',':')),encoding='utf-8')
print('Costume meshes built in Blender', bpy.app.version_string)
