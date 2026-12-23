"""Blender 5.3 -b --factory-startup --python-exit-code 1 -P tools/workshop.py
Build the named mesh library. Objects use metres, Y-up in the game, Z-up in Blender.
Pass -- path/to/workshop.blend to also save an editable scene with all five drivers.
"""
from math import sin, cos, pi, tau
from pathlib import Path
import re
import sys

import bmesh
import bpy
from mathutils import Vector, Euler, Matrix

root = Path(__file__).resolve().parents[1]


def export_library():
    bpy.ops.export_scene.gltf(filepath=str(root/'assets/world/workshop.glb'), export_format='GLB',
                              use_selection=True, export_vertex_color='ACTIVE', export_all_vertex_colors=True,
                              export_materials='NONE', export_animations=False, export_yup=True)


# With an edited Workshop.blend open, export only the original asset objects.
# Reset the display transforms in this background process without saving the blend.
if bpy.data.filepath:
    names = bpy.context.scene['library']
    bpy.ops.object.select_all(action='DESELECT')
    for name in names:
        obj = bpy.data.objects[name]
        obj.matrix_world = Matrix.Identity(4)
        obj.select_set(True)
    export_library()
    sys.exit(0)

bpy.ops.wm.read_factory_settings(use_empty=True)
gold, dark, wood, red, jade = 'dfb265', '153e42', '783628', 'df4733', '83edce'
white = 'ffffff'
verts, faces, inks = [], [], []


def loft(rows, ink, closed=True, caps=True):
    n = len(rows[0])
    start = len(verts)
    for row in rows:
        verts.extend((x, -z, y) for x, y, z in row)
    for j in range(len(rows)-1):
        b = start + j*n
        for i in range(n if closed else n-1):
            k = (i+1)%n
            faces.append((b+i,b+k,b+n+k,b+n+i))
            inks.append(ink(i,j) if callable(ink) else ink)
    if caps:
        faces.extend([tuple(range(start,start+n)),tuple(range(len(verts)-n,len(verts)))])
        inks.extend([ink(0,0) if callable(ink) else ink]*2)


def turn(profile, ink, n=12, x=0, z=0):
    loft([[(x+r*cos(i*tau/n),h,z+r*sin(i*tau/n)) for i in range(n)] for h,r in profile],ink)


def along(points, widths, ink, n=7):
    rows=[]
    path=list(map(Vector,points))
    for j,p in enumerate(path):
        direction=(path[min(len(path)-1,j+1)]-path[max(j-1,0)]).normalized()
        reference=Vector((0,1,0)) if abs(direction.y)<.94 else Vector((1,0,0))
        u=direction.cross(reference).normalized()
        v=direction.cross(u)
        r=widths[j] if isinstance(widths,list) else widths
        rows.append([p+r*(cos(i*tau/n)*u+sin(i*tau/n)*v) for i in range(n)])
    loft(rows,ink)


def finish(name, smooth=False, surface=None):
    data=bpy.data.meshes.new(name)
    data.from_pydata(verts,[],faces)
    attr=data.color_attributes.new(name='Pigment',type='FLOAT_COLOR',domain='CORNER')
    for face, color in zip(data.polygons, inks):
        rgba=[k/255 for k in bytes.fromhex(color)]+[1.0]
        face.use_smooth=smooth
        for i in face.loop_indices:
            attr.data[i].color=rgba
    if surface:
        layer = data.uv_layers.new(name='Surface')
        for face, color in zip(data.polygons, inks):
            for i in face.loop_indices:
                u,v = surface(color, data.loops[i].vertex_index)
                layer.data[i].uv = (u, 1-v)
    bm=bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bm.to_mesh(data)
    bm.free()
    obj=bpy.data.objects.new(name,data)
    bpy.context.collection.objects.link(obj)
    verts.clear()
    faces.clear()
    inks.clear()


# Pack roughness and metallic into UV, matching the in-game jade shader.
def finish_surface(color, index):
    if color == '212738':
        return .91, 0
    if color == '101627':
        return .85, 0
    if color in ('34515c','192334','517480'):
        return .74, 0
    if color in (jade, dark, white):
        return .25, 0
    return .21, .72


def trim(settings, model):
    # Rolled lower lip, integrated headlamp bezels and swept side intakes.
    wing = float(re.search(r'wing_height = ([.\d]+)',settings)[1])
    rows = []
    for i in range(-12,13):
        t = i/12
        h = (.142,.095,.22)[model]*t**4
        z = -1.81+(.245,.138,.38)[model]*t*t
        rows.append([(t*(1.04,1.11,1.17)[model], h+y, z+d) for y,d in
                     [(.171,.3),(.172,.02),(.211,-.016),(.248,0),(.283,.001),(.32,-.02),(.38,.013),(.399,.16),(.385,.37)]])
    loft(rows,lambda i,j: ('101627','916135',gold,dark,gold,jade,jade,white,dark)[i])
    for side in (-1,1):
        rows=[]
        for j in range(11):
            t=j/10
            x=.86-.63*t
            h=.45+.094*t+.11*(1-t)**4
            z=-1.46-.198*t
            r=.15+.86*sin(pi*t)**.62
            rows.append([(side*x,h+y*r,z+d*r) for y,d in
                         [(-.114,.119),(-.099,-.047),(-.062,-.093),(-.04,-.101),(.033,-.107),(.057,-.083),(.076,-.061),(.11,.12)]])
        loft(rows,lambda i,j: [white,gold,dark,jade,dark,gold,white,white][i])
        along([(side*.26,.44,-1.59),(side*.28,.571,-1.34),(side*.32,.703,-1.048),(side*.36,.806,-.82)],
              [.012,.037,.028,.005],gold,8)
        # Recessed side scoop and metal sill.
        rows=[]
        for i in range(7):
            t=i/6
            r=.65+.35*sin(t*pi)
            rows.append([(side*(.91+x*r),.5+y*r,-.67+1.37*t) for x,y in
                         [(-.23,-.15),(.21,-.23),(.28,-.186),(.27,-.151),(.222,-.125),(.227,.06),(.283,.095),(.23,.155),(.06,.205),(-.19,.15)]])
        loft(rows,lambda i,j: (dark,gold,jade,gold,dark,gold,white,white,white,dark)[i])
        for k in range(4):
            z=k*.143-.21
            along([(side*1.145,.368,z),(side*1.15,.555,z-.092)],.018,gold,5)
        # Exhaust turbine, tail strip and swept spoiler strut.
        x=side*.55
        profile=[(1.24,.208),(1.49,.205),(1.545,.17),(1.57,.198),(1.608,.189),(1.63,.136),(1.62,.127),(1.56,.105)]
        loft([[(x+r*cos(i*tau/18),.4+r*sin(i*tau/18),z) for i in range(18)] for z,r in profile],
             lambda i,j: ('916135',dark,gold,gold,'916135',jade,'101627')[j])
        inks[-1]='101627'
        along([(x*.52,.66,1.417),(x,.711,1.449),(x*1.37,.76,1.406)], [.032,.056,.021],red,8)
        along([(x,.715,1.11),(x,.8,1.128),(x,wing,1.21)],[.086,.069,.043],dark,7)
        if model==1:
            along([(side*.84,.728,.39),(side*.89,.83,.755),(side*.89,.83,1.31),(side*.89,.83,1.43)],
                  [.039,.221,.212,.144],lambda i,j:gold if j==2 else white,12)
            inks[-1]=dark
        elif model==2:
            rows=[]
            for dx,y,z in [(.43,.826,1.09),(.8,1.01,1.19),(1.11,1.35,1.41),(1.16,1.62,1.61)]:
                rows.append([(side*(dx+v),y+h,z+d) for v,h,d in [(-.037,.008,-.22),(.047,-.022,-.19),(.052,-.031,.15),(-.046,.013,.23)]])
            loft(rows,lambda i,j:jade if j==2 else gold if i==0 else white)
    for i in range(-2,3):
        x = .145*i
        along([(x,.165,1.36),(x,.336,1.47),(x,.64,1.433)],[.034,.043,.012],gold,5)
    normal = Vector((0,.57,-.23)).normalized()
    base = Vector((0,.735,-1.035))
    for r,ink,h in [(.245,gold,.028),(.222,dark,.041)]:
        along([base+normal*(h-.057),base+normal*h],r,ink,24)


# Whites in the body and wings are paint masks. The game applies the selected livery.
for model, spec in enumerate(('gale','blaze','aero')):
    settings=(root/f'src/kart/{spec}.tres').read_text(encoding='utf-8')
    nose=float(re.search(r'nose_width = ([.\d]+)',settings)[1])
    shoulder=(.74,.88,.59)[model]
    stations=[(-1.64,nose,.42),(-1.53,.5*(nose+shoulder),.53),(-1.32,shoulder,.61),
              (-1.03,shoulder,.738),(-.75,.64,.84),(-.49,.78,.79),(-.28,.94,.69),
              (.28,1.04,.67),(.74,.78,.78),(1.18,.92,.87),(1.41,.8,.79)]
    rows=[]
    for z,w,h in stations:
        section=[(0,1),(.15,.997),(.21,.98),(.57,.94),(.8,.84),(.96,.62),(1,.33),(.85,.06),(.72,0)]
        section += [(-x,y) for x,y in reversed(section[1:])]
        rows.append([(x*w,.25+(h-.25)*y,z) for x,y in section])
    loft(rows,lambda i,j: gold if i in (1,15) else (dark if 6<=i<=10 else white))
    for side in (-1,1):
        for axle in (-1,1):
            rows=[]
            for i in range(13):
                a=(i-6)*.186
                r=(.495,.51,.475)[model]
                w=.3-.045*(abs(i-6)/6)**2
                section=[(-w,0),(-w,.042),(-w*.72,.092),(-.065,.12),(.065,.12),(w*.77,.087),(w,.052),(w,0)]
                rows.append([(side*.92+x,.4+(r+h)*cos(a),axle*.94+(r+h)*sin(a)) for x,h in section])
            loft(rows,lambda i,j: gold if i in (0,6) else (jade if i==3 and 1<j<11 else white))
    # Bolstered seat and piped seams. The wheel and harness retain independent pivots.
    rows=[]
    for y,w,z in [(.52,.39,.37),(.74,.48,.43),(.97,.46,.51),(1.19,.365,.55),(1.25,.25,.57)]:
        section=[(-1,-.2),(-.84,-.23),(-.73,-.21),(-.64,-.12),(-.46,-.094),(.46,-.094),(.64,-.12),(.73,-.21),(.84,-.23),(1,-.2),(.99,.076),(-.99,.076)]
        rows.append([(x*w,y,z+dz) for x,dz in section])
    loft(rows,lambda i,j: gold if i in (1,7) else ('34515c' if i in (3,4,5) else '192334'))
    for y in (.77,.875,.98,1.085):
        along([(-.24,y,.325+(y-.77)*.32),(0,y-.036,.316+(y-.77)*.32),(.24,y,.325+(y-.77)*.32)],.015,'517480',5)
    trim(settings, model)
    finish(f'body{model}',True,finish_surface)
    span=(2.17,1.76,1.58)[model]*.5
    rows=[]
    for i in range(-10,11):
        t=abs(i)/10
        up=(.08,.19,.29)[model]*t**5
        sweep=(.06,.17,.29)[model]*t*t
        rows.append([(i*span/10,y+up,z+sweep) for y,z in [(-.058,-.17),(-.02,-.24),(.047,-.19),(.071,-.11),(.068,.11),(.037,.199),(-.047,.2)]])
    loft(rows,lambda i,j: gold if i==2 or j in (1,18) else (dark if i in (0,6) else white))
    for s in (-1,1):
        fin=[]
        for h,r in [(-.08,.21),(.06,.25),(.14,.19),(.19,.03)]:
            x=span*s*(.94+h*(.45,.95,1.65)[model])
            fin.append([(x+.042*cos(k*tau/8),h*(1,1.5,1.85)[model]+(.08,.19,.29)[model],r*sin(k*tau/8)+h*.66+(.06,.17,.29)[model]) for k in range(8)])
        loft(fin,lambda i,j: gold if j==2 else dark)
    finish(f'wing{model}',True,finish_surface)
    for side in (-1,1):
        for j in range(4):
            rows=[]
            for t in (.148+j*.16, .292+j*.16):
                y=(.08,.19,.29)[model]*t**5
                z=.208+(.06,.17,.29)[model]*t*t
                rows.append([(t*span*side,y+h,z+d) for h,d in [(-.035,-.022),(.035,-.022),(.035,.013),(-.035,.013)]])
            loft(rows,red)
    finish(f'stop{model}')

# Ribbed silk lantern with brass fittings, a tassel and curved pagoda cap.
turn([(-.42,.023),(.28,.029),(.34,.072),(.38,.078)],dark)
turn([(.335,.086),(.361,.102),(.39,.092),(.714,.092),(.737,.112),(.765,.062)],gold)
turn([(.38,.087),(.421,.125),(.509,.146),(.595,.146),(.676,.125),(.715,.087)],lambda i,j:'df4636' if i%2 else 'ff6243',16)
for y,r in [(.426,.13),(.51,.15),(.591,.15),(.67,.13)]:
    turn([(y-.004,r),(y+.004,r)],'ffb766',16)
turn([(.743,.186),(.764,.192),(.782,.126),(.84,.043),(.861,.012)],lambda i,j:gold if j==0 else dark)
turn([(.85,.029),(.88,.035),(.924,.005)],gold)
finish('lantern', True)

# Asymmetric strata and contour-following rice paddies.
for terrace in (False,True):
    levels=[(-.5,.04),(-.33,.25),(-.17,.3),(.18,.44),(.4,.52),(.49,.46)]
    if terrace:
        levels=[(-6.2,1.5),(-4.9,4.95),(-3.95,5.76),(-3.86,5.72),(-3.85,4.8),(-2.95,4.85),(-2.84,4.72),(-2.83,3.91),(-1.83,3.93),(-1.7,3.77),(-1.69,2.91),(-.74,2.93),(-.65,2.79)]
    rings=[]
    for j,(h,r) in enumerate(levels):
        row=[]
        for i in range(22):
            a=i*tau/22
            radius=r*(1+.112*sin(3*a)+.078*cos(5*a)+(.018 if terrace else .084)*cos(9*a+j*.49))
            row.append((radius*cos(a),h+(.09 if terrace else .031)*sin(a*5.0),radius*sin(a)*1.16))
        rings.append(row)
    def terrain_color(i,j):
        if terrace:
            return ('87ae5c','bcbe65','508450')[j%3] if j%3!=1 else ('5e7650','5b754c')[i%2]
        return ('858692','afbdba','b9c6c2','e0e5d2','f4f4ee')[j]
    loft(rings,terrain_color)
    finish('paddies' if terrace else 'crag')

turn([(-.5,.39),(.16,.51),(.31,.4),(.5,.01)],lambda i,j:('aff8ff','94c9f8','deffff')[i%3],6)
finish('crystal')
turn([(-3.4,.043),(.12,.046)],wood,8)
turn([(-.56,1.84),(-.42,1.68),(-.16,.91),(.035,.043)],lambda i,j: 'ea463b' if i%2 else 'f56f47',20)
for j in range(10):
    a=tau*j/10
    along([(0,.066,0),(.91*cos(a),-.14,.91*sin(a)),(1.87*cos(a),-.54,1.87*sin(a))],.018,gold,4)
finish('parasol')

# A low arch carries two curved rails and inset gold fillets.
rows=[]
for i in range(-12,13):
    z=i*.54
    h=2.36-.078*z*z
    rows.append([(x,h+y,z) for x,y in [(-1.2,0),(1.2,0),(1.26,-.16),(1.22,-.25),(1.17,-.46-.02*z*z),(-1.17,-.46-.02*z*z),(-1.22,-.25),(-1.26,-.16)]])
loft(rows,lambda i,j:gold if i in (2,6) else (wood if i==0 else red))
for x in (-1.09,1.09):
    for h in (.4,1.0):
        along([(x,2.36+h-.078*(i*.54)**2,i*.54) for i in range(-12,13)],.086,red,6)
    for j in range(-6,7):
        z=j*1.08
        h=2.36-.078*z*z
        turn([(h-.08,.09),(h+1.2,.09),(h+1.25,.13),(h+1.4,.024)],lambda i,k:red if k==0 else gold,6,x,z)
finish('bridge')

# Tapered beacon and the battened, cambered sails of a junk.
turn([(-1,2.36),(1,1.9),(3.1,1.73),(5.1,1.55),(7.1,1.38),(9.1,1.22),(10.7,1.06)],lambda i,j:'fff0d9' if j%2 else 'bb4431',16)
turn([(10.6,1.08),(10.98,1.84),(11.26,1.86),(11.28,1.05),(12.98,1.05),(13.07,1.7),(13.38,1.24),(14.34,.08)],lambda i,j:('684038',gold,'85432e','ffdc76',gold,'9e3c35','c94838')[j])
for i in range(8):
    turn([(11.24,.073),(13.1,.073)],dark,5,1.04*cos(i*tau/8),1.04*sin(i*tau/8))
finish('beacon')
rows=[]
for i in range(-8,9):
    t=i/8
    rows.append([(x*(1-.85*t*t),y+.81*t*t,5.0*t) for x,y in [(-1.36,1.14),(1.36,1.14),(1.34,1.03),(1.18,.23),(.75,-.48),(-.75,-.48),(-1.18,.23),(-1.34,1.03)]])
loft(rows,lambda i,j: gold if i in (1,7) else wood)
for sign in (-1,1):
    z=sign*1.95
    h=8.2+1.38*sign
    turn([(1,.14),(h+.5,.072)],wood,8,z=z)
    rows=[]
    for j in range(7):
        t=j/6
        w=1.82-.72*t**3
        y=1.75+t*(h-1.75)
        row=[(.52*sin(pi*i/8)+.08, y+.35*(i/4-1)*t, z+w*(i/4-1)+.34*t) for i in range(9)]
        along(row,.052,wood,4)
        rows.append(row+[(x-.057,a,b) for x,a,b in reversed(row)])
    loft(rows,lambda i,j: ('ca4024','e95228')[j%2] if sign>0 else ('ffe7ae','f7d091')[j%2])
finish('junk')

# The dragon follows a double helix around a jade column. Taper the tail, jaw and horns.
path=[(-1.11*cos(i*pi/14),1.91+i*.13,1.11*sin(i*pi/14)) for i in range(57)]
along(path,[.028+.207*min(1,i/18) for i in range(57)],lambda i,j:'ffda81' if i%3==0 else 'de9735',9)
for i in range(7,57,3):
    x,y,z=path[i]
    along([(x,y,z),(x*1.4,y+.36,z*1.4)],[.127,.008],gold,5)
along([(-1.11,9.19,-.05),(-1.17,9.28,.32),(-1.27,9.22,.73),(-1.33,9.24,1.1)],[.26,.51,.32,.27],'ffbf4a',10)
for side in (-1,1):
    x=-1.17+.31*side
    along([(x,9.41,.31),(x,9.77,-.05),(x+.14*side,10.13,-.39),(x+.22*side,10.34,-.33)],[.12,.09,.05,.01],'fff2bb')
    turn([(9.25,.04),(9.35,.13),(9.45,.06)],dark,7,x,.61)
    along([(x,9.17,.82),(x+.47*side,9.13,1.04),(x+.77*side,9.47,.99),(x+.69*side,9.55,.75)],[.066,.045,.03,.005],gold,5)
turn([(-12,.8),(12,.8)],'b2dacf',16)
for h in [-12,-10,1.8,10.7,11.7]:
    turn([(h-.27,.92),(h-.16,1.08),(h+.16,1.08),(h+.27,.92)],gold)
turn([(11.96,2.23),(12.24,2.22),(12.58,1.54),(14.45,.23),(14.82,.1)],lambda i,j:gold if j in (0,3) else dark)
turn([(-16,.092),(-12,1.27)],gold)
finish('dragon')

# Leather-wrapped yoke, fitted at the rig's two 28 cm grip targets.
rows = []
for i in range(33):
    a = i*tau/32
    rows.append([((.28+.036*cos(b))*cos(a), (.28+.036*cos(b))*sin(a), .039*sin(b))
                 for b in [k*tau/8 for k in range(8)]])
loft(rows, lambda i,j: gold if j in (3,12,19,28) else '101627', caps=False)
for side in (-1,1):
    along([(0,0,0), (.17*side,-.04,0), (.274*side,0,0)], [.074,.035,.043],gold,8)
    along([(0,-.08,0),(.1*side,-.23,0)], [.034,.02],dark,6)
along([(0,0,-.07),(0,0,-.04),(0,0,.04),(0,0,.071)], [.058,.093,.093,.071],gold,16)
along([(0,0,-.083),(0,0,.082)], .052,jade,16)
finish('steering', True, finish_surface)

# The full tyre, brake disc and paired swept spokes rotate about the X axle.
for model,count in enumerate((10,6,8)):
    spec = ('gale', 'blaze', 'aero')[model]
    settings = (root/f'src/kart/{spec}.tres').read_text(encoding='utf-8')
    hub = re.search(r'hub_color = "(\w+)"',settings)[1]
    for half,side in enumerate((-1,1)):
        profile = [(-.22,.29),(-.225,.368),(-.203,.394),(-.167,.4),(.167,.4),(.211,.391),
                   (.236,.379),(.236,.354),(.239,.342),(.249,.337),(.249,.325),(.24,.304),
                   (.21,.283),(.205,.265),(.215,.254),(.217,.13),(.294,.126),(.302,.103),(.309,.082),(.312,.069)]
        inks_by_ring = ['101627']*2 + ['212738']*3 + ['101627']*3 + [gold,hub,hub,gold,dark,gold,'9b9083',dark,gold,hub,jade]
        loft([[(side*x,r*cos(i*tau/28),r*sin(i*tau/28)) for i in range(28)] for x,r in profile],
             lambda i,j: '101627' if j==14 and i%2 else inks_by_ring[j])
        inks[-1] = jade
        for i in range(count):
            angle=tau*i/count
            for sign in (-1,1):
                rows=[]
                for k in range(5):
                    t=k/4
                    a=angle+side*(.32*t*t+sign*.145*t)
                    r=.117+.18*t
                    rows.append([(side*(.286+.016*cos(t*pi)+.013*cos(j*tau/5)),r*cos(a)-sin(a)*.024*sin(j*tau/5),r*sin(a)+cos(a)*.024*sin(j*tau/5)) for j in range(5)])
                loft(rows,gold if sign>0 else 'ba8849')
        finish(f'wheel{model}_{half}', True, finish_surface)

# A modular storey with lattice windows, bracket arms and vermilion pillars.
def wall_part(face, x,y,z, w,h,d, color):
    a = face*pi/2
    section = [(x-w/2,z-d/2),(x+w/2,z-d/2),(x+w/2,z+d/2),(x-w/2,z+d/2)]
    loft([[(u*cos(a)-v*sin(a),height,u*sin(a)+v*cos(a)) for u,v in section] for height in (y-h/2,y+h/2)],color)

wall_part(0,0,2.2,0,8.16,4.4,8.16,wood)
for j in range(4):
    wall_part(j,0,2.34,4.13,7.1,2.43,.12,'ffdf9c')
    wall_part(j,0,.65,4.22,9.6,.66,.38,'a13b2f')
    for x in range(-3,4):
        wall_part(j,x,2.3,4.24,.144,2.61,.15,wood)
        wall_part(j,x+.36,3.02,4.23,.055,.79,.12,wood)
    for h in (1.12,2.63,3.39):
        wall_part(j,0,h,4.27,7.64,.12,.18,gold)
    wall_part(j,0,3.87,4.31,10.4,.45,.6,dark)
    wall_part(j,4.56,4.19,4.55,2.25,.44,.54,wood)
    wall_part(j,4.56,4.38,4.55,.42,.23,2.25,gold)
    turn([(0,.39),(.28,.39),(.42,.31),(3.56,.29),(3.79,.48),(4.3,.53)],
         lambda i,k: 'a62d22' if k==2 else gold,8,4.56*cos(j*pi/2)-4.56*sin(j*pi/2),4.56*cos(j*pi/2)+4.56*sin(j*pi/2))
finish('pavilion')

# The start and sector gates share a swept, tiled ridge.
for side in (-1,1):
    turn([(-.8,.84),(.67,.86),(1.14,.72),(1.21,.58),(5.72,.54),(5.83,.73),(6.7,.72),(7.8,.64)],
         lambda i,j: ('657773', 'afbbab',gold,wood,gold,red,gold)[j],12,9.8*side)
    turn([(4.31,.05),(4.94,.074),(5.04,.38),(5.14,.47),(5.64,.59),(6.06,.5),(6.3,.27)],
         lambda i,j: red if j in (0,3,4) else gold,10,7.12*side)
wall_part(0,0,7,0,22,1.68,.96,dark)
wall_part(0,0,6.15,0,22.1,.17,1.1,gold)
rows=[]
for i in range(-22,23):
    t=i/22
    rows.append([(12.7*t,7.74+1.59*t**6+height+.073*(i%2),z) for z,height in
                 [(-1.97,0),(-2,.18),(-1.21,.38),(-.34,.91),(-.14,1.17),(.14,1.17),(.34,.91),(1.21,.38),(2,.18),(1.97,0)]])
loft(rows,lambda i,j: gold if i in (0,4,8) else ('174742','36736a')[j%2])
finish('checkpoint')

for side in (-1,1):
    turn([(-14,.78),(-3,.62),(-2.3,.91),(-2,.65),(1.7,.62),(2.5,.93),(4.9,.88),(6,1.16),(8,.065)],
         lambda i,j: 'c7ebd7' if j in (0,3,5) else gold,12,6.5*side)
    wall_part(0,side*5.12,-.73,0,1.83,8,.18,red)
for y in (2,4):
    along([(-9,y+.99,0),(-7,y,0),(7,y,0),(9,y+.99,0)],[.17,.46,.46,.17],gold,8)
wall_part(0,0,3,0,5.2,2.29,1.53,dark)
finish('cloud_gate')

for moon in (False,True):
    radius = 2.95 if moon else 1.95
    turn([(radius*cos(j*pi/10),radius*sin(j*pi/10)) for j in range(1,10)],'c2fff6',16)
    for side in (-1,1):
        tilt = Euler((0 if moon else .89*side,0,.28*side))
        r = 5.74+.35*side
        rows=[]
        for j in range(37):
            a=j*tau/36
            row=[]
            for k in range(6):
                b=k*tau/6
                xyz=Vector(((r+.206*cos(b))*cos(a),(r+.206*cos(b))*sin(a),.25*sin(b)))
                xyz.rotate(tilt)
                row.append(xyz)
            rows.append(row)
        loft(rows,jade if moon and side<0 else gold,caps=False)
    if moon:
        for i in range(12):
            a=i*tau/12
            along([(r*cos(a),r*sin(a),0) for r in (5.8,6.48,8.22)],[.21,.46,.017],'c8efff',5)
    finish('moon_wheel' if moon else 'observatory',True)

# A four-sided upturned tile roof. Normalized footprint allows stacked floors.
for side in range(4):
    a=side*pi/2
    rows=[]
    for i in range(33):
        u=(i-16)/16
        row=[]
        for j,v in enumerate((.96,1,1,.85,.57,.23,.01)):
            y=2.55*(1-v)**2+1.3*abs(u*v)**3
            y+=(-.12 if j==0 else 0 if j==1 else .29+.115*v*(i%2))
            row.append((v*(u*cos(a)-sin(a)),y,v*(u*sin(a)+cos(a))))
        row+= [(x,h-.12,z) for x,h,z in reversed(row[2:])]
        rows.append(row)
    loft(rows,lambda i,j:gold if i in (1,2) or j in (0,31) else ('27665d','1a4e4c')[j%2])
    along([(x,y,z) for x,y,z in rows[0][6:1:-1]]+[(1.07*(-cos(a)-sin(a)),2.25,1.07*(-sin(a)+cos(a)))], [.019,.018,.018,.019,.022,.004],gold,6)
finish('eaves')

for i in range(6):
    a=tau*i/6
    def blade(x,y,z):
        return (cos(a)*x-sin(a)*y, sin(a)*x+cos(a)*y,z)
    along([blade(0,0,0),blade(0,8.6,.04)],.127,gold,6)
    rows=[]
    for j in range(5):
        t=j/4
        w=1.14+1.1*t
        y=2.2+5.9*t
        row=[blade(w*k/6,y+.35*k/6,.42*sin(pi*k/6)+.19*k/6) for k in range(7)]
        rows.append(row+[(x,b,c-.076) for x,b,c in reversed(row)])
        along(row,.065,gold,4)
    loft(rows,lambda i,j: gold if i in (0,5,7,12) else ('35866c','56ac88')[j%2])
along([(0,0,-.48),(0,0,.35),(0,0,.46),(0,0,1.18)],[1.18,1.39,1.21,.27],lambda i,j:gold if j<2 else jade,18)
finish('rotor')

turn([(-.25,.32),(.34,.31),(.47,.21),(1.3,.16),(1.43,.35),(1.56,.42),(1.62,.27)],'6c827a',8)
turn([(1.61,.31),(2.13,.31)],'ffdf87',6)
for i in range(6):
    turn([(1.6,.035),(2.14,.035)],wood,4,.29*cos(i*tau/6),.29*sin(i*tau/6))
turn([(2.13,.32),(2.21,.65),(2.29,.46),(2.69,.12),(2.85,.015)],lambda i,j:gold if j in (1,3) else dark,8)
finish('stone_lamp')

for j in range(10):
    rows=[]
    for k in range(4):
        a=j*.227+.217*k/3
        rows.append([(x,1+r*sin(a),r*cos(a)) for x,r in [(-.7,5.3),(.7,5.3),(.76,5.49),(.76,5.59),(.63,5.79),(.6,6.4),(-.6,6.4)]])
    loft(rows,lambda i,q:'57b1cb' if i==2 else ('354771','465e84')[j%2])
finish('ruin')

# A solid lobed crown under leaf cards keeps the silhouette full at a distance.
for name in ('pine', 'crown'):
    pine = name == 'pine'
    profile = [(-.48,.09),(-.29,.49),(.06,.33),(.35,.15),(.51,.025)] if pine else [(-.46,.08),(-.26,.39),(.03,.49),(.32,.41),(.48,.12)]
    rows = []
    for j,(h,r) in enumerate(profile):
        row = []
        for i in range(12):
            a = i*tau/12
            lobe = cos(6*a)+.44*sin(4*a+j) if pine else sin(5*a+j)+.51*sin(3*a)
            radius = r*(.88+.15*lobe)
            row.append((radius*cos(a), h-r*(.2*lobe+.1*cos(3*a)), radius*sin(a)))
        rows.append(row)
    loft(rows, lambda i,j: ('989898','c3c3c3','dddddd',white)[j])
    inks[-1] = white
    core = len(verts)
    uv = [(0,0),(1,0),(1,1),(0,1)]
    for i in range(13):
        a = i*2.4
        t = i/12
        w = .51-.16*t
        dist = .48-.42*t if pine else .25+.15*sin(pi*t)
        start = len(verts)
        for u,v in uv:
            radial = dist-.65*w*(v-.5)
            x = radial*cos(a)-w*(u-.5)*sin(a)
            z = radial*sin(a)+w*(u-.5)*cos(a)
            verts.append((x,-z,t*.66-.33+w*(v-.5)))
        faces.append(tuple(range(start,start+4)))
        inks.append(white)
    finish(name, True, lambda color,i: (.5,.5) if i<core else uv[(i-core)%4])

bpy.ops.object.select_all(action='SELECT')
export_library()
if '--' in sys.argv:
    bpy.context.scene['library'] = [obj.name for obj in bpy.context.scene.objects]
    # The editable display file spaces the independent assets out for inspection.
    mat=bpy.data.materials.new('Pigment')
    nodes=mat.node_tree.nodes
    color=nodes.new('ShaderNodeVertexColor')
    color.layer_name='Pigment'
    mat.node_tree.links.new(color.outputs[0],nodes.get('Principled BSDF').inputs['Base Color'])
    def group(label):
        collection = bpy.data.collections.new(label)
        bpy.context.scene.collection.children.link(collection)
        return collection

    vehicles = [group(n) for n in ('疾风', '烈焰', '锋翼')]
    scenery = group('赛道与大厅')
    for i,obj in enumerate(list(bpy.context.scene.objects)):
        dest = scenery
        obj.location = ((i%5)*25, 20+(i//5)*25, 0)
        vehicle = re.match(r'(body|wing|wheel|stop)(\d)',obj.name)
        if vehicle:
            kind,model = vehicle[1],int(vehicle[2])
            dest = vehicles[model]
            obj.location = (model*4, 0, 0)
            if kind in ('wing','stop'):
                spec = ('gale','blaze','aero')[model]
                settings = (root/f'src/kart/{spec}.tres').read_text(encoding='utf-8')
                obj.location.y = -1.21
                obj.location.z = float(re.search(r'wing_height = ([.\d]+)',settings)[1])
            if kind=='wheel':
                obj.location.x += .92 if obj.name.endswith('_1') else -.92
                obj.location.y = .94
                obj.location.z = .4
                rear = obj.copy()
                rear.location.y = -.94
                dest.objects.link(rear)
        if obj.name=='steering':
            dest = vehicles[0]
            obj.location = (0,.46,1.05)
            for j in (1,2):
                wheel = obj.copy()
                wheel.location.x = j*4
                vehicles[j].objects.link(wheel)
        bpy.context.scene.collection.objects.unlink(obj)
        dest.objects.link(obj)
        obj.data.materials.append(mat)
        if obj.name=='eaves':
            obj.scale=(6,6,1)
    for i,name in enumerate(('lingyun','canglan','chiyu','shuanghua','kaykit_rogue')):
        bpy.ops.import_scene.gltf(filepath=str(root/f'assets/characters/drivers/{name}.glb'))
        dest = group(('凌云','沧澜','赤羽','霜华','青萝')[i])
        for obj in list(bpy.context.selected_objects):
            for parent in obj.users_collection:
                parent.objects.unlink(obj)
            dest.objects.link(obj)
            if not obj.parent:
                obj.location=(i*2.2,-5,0)
    bpy.ops.object.select_all(action='DESELECT')
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='VIEW_3D':
                area.spaces.active.shading.type='MATERIAL'
                area.spaces.active.region_3d.view_distance=12
                area.spaces.active.region_3d.view_location=(4,-2,1)
    bpy.ops.file.pack_all()
    bpy.context.preferences.filepaths.save_version=0
    bpy.ops.wm.save_as_mainfile(filepath=str(Path(sys.argv[-1]).resolve()), compress=True)
