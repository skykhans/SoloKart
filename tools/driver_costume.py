"""Blender 5.3 -b --factory-startup -P tools/driver_costume.py
Sculpt the five riders in bone space before tools/build_characters.gd binds the meshes.
"""
import json
from math import sin, cos, tau, pi, exp
from pathlib import Path

import bmesh
from mathutils import Vector


def panel(rings, bone, cloth):
    mesh = bmesh.new()
    rows = [[mesh.verts.new((x, -z, y)) for x, y, z in row] for row in rings]
    for a, b in zip(rows, rows[1:]):
        for i in range(len(a)):
            mesh.faces.new((a[i-1], a[i], b[i], b[i-1]))
    mesh.faces.new(rows[0])
    mesh.faces.new(rows[-1])
    bmesh.ops.recalc_face_normals(mesh, faces=list(mesh.faces))
    bmesh.ops.triangulate(mesh, faces=list(mesh.faces))
    mesh.verts.index_update()
    points = [[round(x, 6), round(z, 6), round(-y, 6)] for x,y,z in (v.co for v in mesh.verts)]
    triangles = [v.index for face in mesh.faces for v in reversed(list(face.verts))]
    mesh.free()
    pieces.append([cloth, bone, points, triangles, len(rows[0])])


def oval(y, width, depth, z=0, n=20):
    return [(width*cos(tau*i/n), y, z+depth*sin(tau*i/n)) for i in range(n)]


def sweep(path, radii, bone, cloth, n=9, flat=1, normal=(0,0,1)):
    path = list(map(Vector,path))
    axis = Vector(normal)
    rows = []
    for i,p in enumerate(path):
        tangent = (path[min(i+1,len(path)-1)] - path[max(i-1,0)]).normalized()
        if abs(tangent.dot(axis)) > .99:
            axis = Vector((1,0,0))
        u = tangent.cross(axis).normalized()
        axis = u.cross(tangent)
        r = radii[i] if isinstance(radii,list) else radii
        rows.append([p+r*(u*cos(tau*j/n)+axis*flat*sin(tau*j/n)) for j in range(n)])
    panel(rows,bone,cloth)


def limb(vector, profile, bone, fabric):
    sweep([Vector(vector)*t for t,_ in profile], [r for _,r in profile], bone,fabric,12)


def face(driver):
    # Chin to temples. Compress depth behind the jaw and flatten the eye plane.
    rings = []
    for y,w,front,back in [(-.054,.005,-.084,-.062),(-.052,.017,-.093,-.047),(-.048,.029,-.099,-.035),(-.042,.041,-.101,-.02),(-.034,.053,-.104,-.012),
          (-.017,.070,-.109,.026),(-.008,.080,-.111,.042),(.005,.092,-.112,.062),(.013,.097,-.113,.081),
          (.019,.100,-.115,.093),(.031,.106,-.116,.105),(.049,.111,-.117,.12),(.058,.112,-.117,.125),
          (.064,.113,-.117,.127),(.070,.114,-.117,.129),(.077,.115,-.117,.13),(.081,.115,-.118,.131),
          (.086,.116,-.119,.132),(.096,.117,-.119,.134),(.112,.118,-.118,.136),(.141,.116,-.112,.132),
          (.175,.101,-.09,.116),(.198,.076,-.064,.084),(.216,.032,-.021,.048)]:
        ring=[]
        for i in range(48):
            a=i*tau/48
            x=w*sin(a)*(1+(.01,.055,.015,-.025,-.04)[driver]*max(0,1-abs(y)/.08))
            z=(front+back)*.5-(back-front)*.5*cos(a)
            if cos(a)>0:
                z-=.016*sin(2*a)**2*max(0,min(1,(y+.053)/.036))
                z-=(.018*exp(-((y-.016)/.012)**2)+.009*exp(-((y-.043)/.037)**2))*exp(-(x/.014)**2)
            # Ease the chin into the jaw without a flat bottom or a centre crease.
            lift=.012*min(1,abs(x)/.057)**2*max(0,1-abs(y+.047)/.043)
            ring.append((x,y+lift,z))
        rings.append(ring)
    panel(rings,'Head','face')
    panel([oval(-.072,.087,.077),oval(.012,.066,.061),oval(.087,.057,.055),oval(.131,.059,.063)],'Neck','skin')
    for s in (-1,1):
        sweep([(s*.109,.018,.001),(s*.117,.039,.004),(s*.124,.066,.009),(s*.121,.078,.012)],
              [.007,.015,.018,.009],'Head','skin',10,.68)


def lock(a,b,c,d,w,bone='Head',fabric='hair',normal=(0,0,1),flat=.48,steps=9):
    a,b,c,d=map(Vector,(a,b,c,d))
    ts=[i/steps for i in range(steps+1)]
    path=[a*(1-t)**3+3*b*(1-t)**2*t+3*c*(1-t)*t*t+d*t**3 for t in ts]
    sweep(path,[w*(.54*(1-t)+.68*sin(pi*t)**.82+.012) for t in ts],bone,fabric,8,flat,normal)


def hair(driver):
    rows=[]
    for j in range(11):
        row=[]
        for i in range(32):
            a=i*tau/32
            phi=.04+(.795+1.845*(.5-.5*cos(a))**.92+.04*cos(5*a))*j/10
            row.append((.132*sin(phi)*sin(a),.081+.158*cos(phi),.012-.149*sin(phi)*cos(a)))
        rows.append(row)
    panel(rows,'Head','hair')
    part=(.037,-.021,.056,0,-.043)[driver]
    # Swept wings at the temples. Layer tips over the hairline, clear of the eyes.
    for s in (-1,1):
        for j in range(4):
            length=(.143,.16,.138,.135)[j]+(.008,-.008,.02,-.012,-.004)[driver]
            lock((part,.19+j*.008,-.088+j*.015),(s*.109,.245,-.111+j*.026),
                 (s*.113,.092+j*.014,-.098+j*.027),(s*length,.077+j*.028,-.041+j*.03),.028+j*.002)
        for j in range(3):
            tip=(-.018,-.012,.017,-.116,-.068)[driver]
            lock((s*.102,.171,-.048+j*.026),(s*.136,.108,-.088+j*.044),
                 (s*.104,.055,-.064+j*.036),(s*(.125+j*.009),tip+.018*j,-.037+j*.042),.019,normal=(s,0,-.48))
        for j in range(4):
            lock((s*.06,.192,-.07+j*.03),(s*.145,.186,.02+j*.016),(s*.105,.061+j*.026,.113),
                 (s*(.062+.011*j),-.038+j*.022,.093+j*.013),.031,normal=(s,0,.5))
    for s in (-1,1):
        long = (part*s < 0)
        for j in range(3):
            x=s*(.041+j*.039) if long else s*(.092+j*.024)
            lock((part,.173,-.093),(part+s*(.004+.026*j),.239,-.148),
                 (x*.72,.102+j*.024,-.147+j*.011),(x,.086+j*.019,-.111+j*.017),.019+j*.003)
        # Separate wisps catching light at the temples and the outside of each curl.
        for j in range(3):
            lock((part,.19,-.093),(s*.08,.24,-.17+j*.024),
                 (s*(.118+j*.011),.148,-.094),(s*(.084+j*.036),.043+.018*j,-.103+j*.021),.004+j*.001)
        lock((s*.11,.16,-.053),(s*.139,.12,-.088),(s*.102,.059,-.074),
             (s*.144,-.039,-.08),.006)
    if driver!=3:
        s=1 if part>0 else -1
        lock((part,.175,-.114),(-s*.022,.202,-.176),(-s*.039,.105,-.143),(s*.009,.063,-.132),.019)
    if driver in (3,4):
        for s in (-1,1):
            lock((s*.103,.165,-.043),(s*.147,.047,-.057),(s*.089,-.088,-.112),
                 (s*.168,-.217 if driver==3 else -.153,-.092),.016)
    # High ponytail, each lock is weighted along the four moving joints at bind time.
    for k in range(7):
        a=k*tau/7
        w=.043*cos(a)
        depth=.051*sin(a)
        length=(.57,.39,.46,.68,.56)[driver]+.102*cos(2*a)
        root=(.211,.167,.23,.132,.19)[driver]
        rise=(.422,.28,.48,.21,.336)[driver]
        spread=(.135,.106,.164,.178,.114)[driver]
        lock((0,root,.062),(w*1.6,rise+depth,.23),(w,.093,.271+depth),
             (spread*cos(a)+.10,-length,.39+depth),.046,'Head','tail',(0,1,0),.78,14)
    for s in (-1,1):
        lock((s*.026,.243,.071),(s*.138,.29,.26),(s*.103,-.11,.34),
             (s*.256,-.278,.47),.012,'Head','ribbon',(0,1,0),.35,12)


def jacket(driver):
    body=[(-.276,.175,.12,.029),(-.211,.177,.126,.022),(-.197,.18,.132,.017),
          (-.166,.205,.151,.013),(-.127,.194,.141,.01),(.023,.218,.148,0),(.123,.244,.159,-.006),
          (.206,.281,.138,-.012),(.239,.265,.121,-.016),(.258,.224,.108,-.022),(.277,.154,.098,-.027),(.284,.088,.083,-.032)]
    panel([[(x,y-max(0,-z-.032)*max(0,y-.19)*10,z) for x,y,z in oval(*row)] for row in body],'Chest','trim')
    for s in (-1,1):
        # Folded stand collar with a piped outer edge and crossing lapel.
        rows=[]
        for j in range(13):
            a=j*pi/12
            rows.append([(s*(.03*(1-j/12)+r*sin(a)),y-.074*max(0,cos(a))**4,-.034-d*cos(a))
                         for r,d,y in [(.09,.137,.229),(.108,.122,.328),(.11,.128,.332),(.097,.15,.226)]])
        panel(rows,'Chest','robe')
        sweep([row[2] for row in rows],.004,'Chest','gold',6)
        lapel=[(s*.109,.266,-.103),(s*.089,.22,-.159),(s*.025,.151,-.171)]
        if s==1:
            lapel.extend([(-.087,.023,-.146),(-.113,-.09,-.114),(-.106,-.19,-.117)])
        sweep(lapel,.021,'Chest','ink',8,.37)
        sweep([(x+s*.016,y,z-.006) for x,y,z in lapel],.003,'Chest','gold',6)
        # Tapered feather embroidery following the chest plane.
        for k in range(6):
            h=.045+k*.021
            x=.113+.009*k
            lock((s*x,h,-.14+.007*k),(s*(x+.036),h+.016,-.139+.008*k),
                 (s*(x+.051),h+.028,-.109+.006*k),(s*(x+.048),h+.061,-.099+.008*k),.007,'Chest','gold',flat=.26,steps=5)
    for y,r,h,cloth in [(.19,.214,.118,'ink'),(.14,.218,.007,'gold'),(.241,.218,.006,'gold')]:
        panel([oval(y+d,r,.172) for d in (-h/2,h/2)],'Hips',cloth)
    for s in (-1,1):
        rows=[]
        for j in range(11):
            t=j/10
            row=[]
            for i in range(11):
                u=i/10
                a=.08+.54*t+u*(2.96-.72*t)
                r=.23+t*.105+.015*sin(5*pi*u+2*t)
                row.append((s*r*sin(a),.153-t*(.49+.19*sin(pi*u)+.16*u),-(.188+.069*t)*cos(a)-.01*t))
            rows.append(row+[(x-s*.006,y,z+.003) for x,y,z in reversed(row)])
        panel(rows,'Hips','robe')
        sweep([row[0] for row in rows]+rows[-1][1:11],.005,'Hips','gold',6)
    # Jade ring and vermilion knot.
    sweep([(-.081,.194,-.158),(-.081,.12,-.181),(-.081,.066,-.212),(-.081,-.147,-.254)],
          [.012,.008,.009,.023],'Hips','cord',8)
    for r,f in [(.049,'gold'),(.035,'jade')]:
        sweep([(-.081,.066,-.212),(-.081,.066,-.233 if f=='gold' else -.239)],r,'Hips',f,16)


def limbs(s,side):
    upper,lower,hand=[side+k for k in ('UpperArm','LowerArm','Hand')]
    arm=(s*.08,-.27,-.27)
    wrist=(-s*.07,-.01,-.35)
    limb(arm,[(-.097,.016),(-.069,.04),(-.013,.063),(.128,.078),(.36,.08),(.72,.094),
              (.84,.091),(.867,.098),(.945,.082),(1.09,.065)],upper,'trim')
    limb(arm,[(.14,.079),(.192,.082),(.25,.081)],upper,'robe')
    limb(arm,[(.137,.08),(.16,.083)],upper,'gold')
    limb(arm,[(.23,.083),(.253,.082)],upper,'gold')
    limb(wrist,[(-.168,.039),(-.06,.082),(.147,.092),(.199,.089),(.25,.097),(.51,.084),(.59,.061)],lower,'trim')
    limb(wrist,[(.526,.082),(.62,.072),(.745,.059)],lower,'robe')
    limb(wrist,[(.529,.083),(.563,.081)],lower,'gold')
    limb(wrist,[(.706,.064),(.745,.062)],lower,'gold')
    limb(wrist,[(.69,.054),(.897,.046),(1.032,.042)],lower,'leather')
    limb(wrist,[(.929,.047),(.952,.046)],lower,'gold')
    panel([oval(h,r,d,z) for h,r,d,z in [(-.055,.023,.032,.014),(-.034,.042,.054,.016),
           (.014,.048,.058,.012),(.048,.039,.046,.008)]],hand,'leather')
    for j in range(4):
        sweep([((j-1.5)*.022,y+.004*sin(j),z) for y,z in [(.036,-.009),(.034,-.047),(-.008,-.054),(-.033,-.033)]],
              [.014,.014,.013,.01],hand,'leather',7)
    sweep([(-s*.035,.004,.02),(-s*.052,.026,-.007),(-s*.036,.036,-.04)], [.021,.022,.017],hand,'leather',8)
    thigh=(.05*s,.024,-.475)
    shin=(.01*s,-.296,-.35)
    limb(thigh,[(-.11,.086),(.05,.114),(.48,.102),(.84,.086),(.972,.084),(1.06,.075),(1.158,.04)],side+'UpperLeg','ink')
    limb(shin,[(-.194,.046),(-.06,.084),(.075,.086),(.17,.081),(.38,.088),(.53,.077)],side+'LowerLeg','ink')
    limb(shin,[(.4,.088),(.53,.086),(.87,.061),(1.05,.065)],side+'LowerLeg','leather')
    limb(shin,[(.398,.09),(.415,.09)],side+'LowerLeg','gold')
    panel([oval(-.1,.079,.147,-.059),oval(-.066,.081,.152,-.061),oval(-.035,.077,.137,-.055),
           oval(.022,.066,.079),oval(.078,.066,.069)],side+'Foot','leather')
    panel([oval(-.088,.081,.151,-.059),oval(-.082,.081,.152,-.06)],side+'Foot','gold')


out=[]
for driver in range(5):
    pieces=[]
    face(driver)
    hair(driver)
    jacket(driver)
    limbs(-1,'Left')
    limbs(1,'Right')
    out.append(pieces)
Path('.godot/costume.json').write_text(json.dumps(out,separators=(',',':')),encoding='utf-8')
