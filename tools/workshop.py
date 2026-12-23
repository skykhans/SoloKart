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


# UV.x below 1 encodes the finish. Bands 2 and 3 carry the ivory and lacquer designs.
def finish_surface(color, index):
    if color == '212738':
        return .91, 0
    if color == '101627':
        return .85, 0
    if color in ('34515c','192334','517480'):
        return .74, 0
    if color == strip:
        return .12, .34
    if color == jade:
        return .16, 0
    if color in (dark, white, ivory, 'e36534'):
        return .25, 0
    return .21, .72


ivory, carbon, rubber, steel, strip = 'fff3dc','192334','101627','666976','85ffff'


def suspension(side, axle):
    z=.94*axle
    for h in (.29,.53):
        for t in (-1,1):
            along([(side*.24,h,z+.33*t),(side*.742,h-.018,z+.032*t)],.021,carbon,7)
        along([(side*.66,h-.018,z),(side*.735,h-.018,z)],.045,steel,8)
    a=Vector((side*.304,.694,z))
    b=Vector((side*.661,.297,z))
    along([a,b],.036,steel,9)
    for t in (.08,.84):
        along([a.lerp(b,t),a.lerp(b,t+.08)],.064,gold,10)
    u=Vector((.744,.669*side,0))
    spring=[]
    for i in range(33):
        angle=i*pi/4
        spring.append(a.lerp(b,.16+.68*i/32)+.052*(u*cos(angle)+Vector((0,0,sin(angle)))))
    along(spring,.012,'f03420',5)


def chassis(model, nose, wing):
    # Carbon undertray and swept brass splitter.
    loft([[(w*x,y,z) for x,y in [(-1,.116),(-1,.15),(-.96,.166),(.96,.166),(1,.15),(1,.116)]]
          for z,w in [(-1.86,.24),(-1.72,1.03),(-1.46,1.044),(-1.405,.54),(-.65,.48),
                      (-.491,1.047),(.485,1.047),(.59,.56),(1.39,.61)]],lambda i,j: gold if i in (1,3) else carbon)
    # Raised centre keel flanked by two dark channels and ivory blades.
    rows=[]
    for z,w,h in [(-1.855,.014,.195),(-1.754,.099,.302),(-1.48,.203,.498),(-1.21,.267,.655),
                  (-.94,.319,.784),(-.692,.322,.847),(-.589,.259,.872),(-.528,.175,.835)]:
        w*=.85+.65*nose
        section=[(0,1),(.45,.938),(.61,.85),(.67,.81),(.87,.84),(1,.711),(.97,.516),(.71,.199),(.63,0)]
        section+=[(-x,y) for x,y in section[:0:-1]]
        rows.append([(x*w,.16+(h-.16)*y,z) for x,y in section])
    primary,accent=(ivory,white) if model==0 else (white,('','e36534',ivory)[model])
    motifs={}
    for j,row in enumerate(rows):
        for i,(x,y,z) in enumerate(row):
            u=.5+.488*x/row[2][0]
            motifs[len(verts)+17*j+i]=(2+u,(-.528-z)/1.327,primary)
    loft(rows,lambda i,j: [primary,primary,gold,accent,accent,dark,carbon,carbon,carbon][min(i,16-i)])
    # Raised cabochon aligned with the feather setting on the curved nose.
    for radius,color,height in [(.072,gold,.016),(.057,jade,.031)]:
        rings=[]
        for scale,dy in [(1,-.016),(1,height*.28),(.79,height),(.25,height+.016)]:
            ring=[]
            for i in range(16):
                a=i*tau/16
                x=radius*scale*sin(a)*(1+.24*cos(a))
                z=1.52*radius*scale*cos(a)
                ring.append((x,.79+.41*z+dy-.18*abs(x),-.914+z))
            rings.append(ring)
        loft(rings,color)
    # Cockpit and sculpted seat with a padded headrest, piping and harness.
    loft([[(x*w,y,z) for x,y in [(-1,.19),(-1,h),(-.819,h+.028),(-.788,.433),(.788,.433),(.819,h+.028),(1,h),(1,.19)]]
          for z,w,h in [(-.76,.265,.642),(-.538,.39,.673),(-.324,.45,.569),(.056,.489,.531),(.44,.45,.81),(.701,.391,.766),(1.29,.309,.578)]],
         lambda i,j: white if i in (0,6) else ivory if i in (1,5) else carbon)
    rows=[]
    for y,w,z in [(.468,.37,.31),(.63,.397,.367),(.91,.382,.397),(1.09,.323,.442),(1.28,.201,.46),(1.324,.132,.467)]:
        section=[(-1,-.108),(-.922,-.154),(-.824,-.152),(-.69,-.055),(-.43,-.049),(.43,-.049),(.69,-.055),(.824,-.152),(.922,-.154),(1,-.108),(.96,.069),(-.96,.069)]
        rows.append([(x*w,y,z+dz) for x,dz in section])
    loft(rows,lambda i,j: ivory if i in (0,8) else rubber if i in (3,4,5) else carbon)
    along([(-.251,.811,.555),(-.168,1.27,.518),(-.116,1.387,.512),(0,1.401,.512),(.116,1.387,.512),(.168,1.27,.518),(.251,.811,.555)],.031,carbon,9)
    for side in (-1,1):
        for axle in (-1,1):
            suspension(side,axle)
        along([(side*.132,.482,-.081),(side*.13,.47,.265),(side*.127,.93,.311),(side*.109,1.22,.376)],.029,'34515c',8)
        along([(side*.13,.786,.286),(side*.13,.846,.291)],.044,gold,6)
        # Curved twin front aero blades with an illuminated slit.
        rows=[]
        for i in range(13):
            t=i/12
            x=.135+.881*t
            h=.176+.215*(1-(1-t)**7)+(.026,.061,.134)[model]*t**4
            z=-1.769+.196*t
            rows.append([(side*x,h+y,z+d) for y,d in [(-.025,.165),(-.036,0),(-.012,-.021),(.007,-.015),(.04,.057),(.058,.172),(.049,.224)]])
        for j,row in enumerate(rows):
            for i in range(3,7):
                motifs[len(verts)+7*j+i]=(3.01+.98*j/12,(6-i)/3,white)
        loft(rows,lambda i,j: [carbon,dark,ivory if model==0 else gold,white,white,white,carbon][i])
        along([(side*.48,.314,-1.648),(side*.594,.332,-1.626),(side*.95,.359,-1.557)],[.003,.015,.01],strip,8)
        loft([[(side*(x+d),y,z) for y,z in [(.164,-1.717),(.18,-1.449),(.51,-1.424),(.486,-1.468)]] for x,d in [(1,-.022),(1,.009)]],lambda i,j: gold if i==3 else white)
        # Sidepod colour bands follow the surface from intake to trailing point.
        rows=[]
        for z,w,h,lift in [(-.712,.411,.522,.06),(-.534,.677,.581,.081),(-.444,.924,.602,.143),
                           (-.294,1.013,.643,.178),(-.114,1.039,.67,.28),(.076,1.026,.714,.49),
                           (.251,.979,.762,.698),(.417,.868,.797,.888),(.518,.738,.809,.95),(.709,.599,.765,.98),(.929,.49,.664,.991)]:
            w*= (1,1.037,.93)[model]
            section=[(.32,.19),(.915,.19),(.98,.231),(.99,.24+lift*.22),(.997,.26+lift*.34),
                     (1,.284+lift*.34+(1-lift)*.116),(.98,h-.047),(.951,h-.015),(.75,h),(.622,h-.08),(.46,h-.095),(.37,h-.164)]
            rows.append([(side*x*w,y,z) for x,y in section])
        for j,row in enumerate(rows):
            for i in range(5,10):
                motifs[len(verts)+12*j+i]=(3.01+.098*j,(9-i)/4,white)
        loft(rows,lambda i,j: [carbon,gold,white,carbon if j<5 else white,ivory if model!=1 else gold,white,white,white,white,rubber,dark,carbon][i])
        for i in range(3):
            x=side*(.997-.031*(i-1)**2)*(1,1.037,.93)[model]
            z=-.323+i*.078
            along([(x,.246,z),(x,.34+i*.026,z+.056)],[.015,.007],steel,5)
        x=side*.515
        along([(x*.55,.608,.895),(x*.74,.716,1.054),(x,wing,1.21)],[.057,.039,.032],carbon,8)
        along([(x,.57,1.09),(x,.635,1.314),(x*.83,wing,1.27)],[.056,.041,.034],steel,8)
        # Twin nitro nozzles, carbon diffuser and variable rear fairing.
        loft([[(x+r*cos(i*tau/16),.39+r*sin(i*tau/16),z) for i in range(16)] for z,r in
              [(1.06,.165),(1.413,.157),(1.489,.14),(1.486,.113),(1.382,.092)]],lambda i,j: [carbon,steel,gold,dark][j])
        inks[-1]=rubber
        if model==1:
            along([(side*.37,.729,.31),(side*.462,.795,.81),(side*.478,.809,1.32),(side*.478,.809,1.4)],
                  [.015,.153,.146,.137],lambda i,j:gold if j==2 else white,12)
            inks[-1]=rubber
        elif model==2:
            loft([[(side*(x+r),y,z+d) for r,d in [(-.034,-.22),(.037,-.19),(.052,.15),(-.038,.23)]]
                  for x,y,z in [(.51,.646,.356),(.658,.78,.475),(.793,1.049,.93),(.836,1.283,1.14)]],
                 lambda i,j: gold if i==0 else white)
    for k in range(-2,3):
        along([(.17*k,.121,1.371),(.17*k,.292,1.445),(.17*k,.458,1.386)],[.019,.027,.013],carbon,5)
    def painted_panel(color,index):
        if index in motifs and motifs[index][2]==color:
            return motifs[index][:2]
        return finish_surface(color,index)
    finish(f'body{model}',True,painted_panel)


def spoiler(model):
    span=(.866,1.02,.901)[model]
    rise=(.046,.1,.224)[model]
    rows=[]
    for j in range(-12,13):
        t=abs(j)/12
        rows.append([(span*j/12,h+rise*t**4,z+.093*t*t) for h,z in
                     [(-.037,-.185),(.005,-.21),(.037,-.175),(.042,-.064),(.049,.116),(.038,.17),(.007,.181),(-.028,.153)]])
    loft(rows,lambda i,j:[carbon,gold,ivory,white,white,dark,carbon,carbon][i])
    for side in (-1,1):
        loft([[(side*(span+d),rise+h,z+.093) for h,z in [(-.171,-.222),(.059,-.164),(.178,.261),(.102,.239),(-.094,.108)]]
              for d in (-.016,.014)],lambda i,j: gold if i==1 else white)
        along([(side*(span+.017),rise-.101,-.061),(side*(span+.018),rise+.015,.044),(side*(span+.017),rise+.108,.194)],
              [.003,.021,.002],ivory,6)
    def painted_wing(color,index):
        if color==white and index<25*8:
            return 3.01+.98*abs(index//8-12)/12, (5-index%8)*.5
        return finish_surface(color,index)
    finish(f'wing{model}',True,painted_wing)
    for side in (-1,1):
        along([(side*t*span,.017+rise*t**4,.184+.093*t*t) for t in (.13,.49,.73,.933)],[.006,.016,.014,.007],red,6)
    finish(f'stop{model}')


for model,spec in enumerate(('gale','blaze','aero')):
    settings=(root/f'src/kart/{spec}.tres').read_text(encoding='utf-8')
    chassis(model,float(re.search(r'nose_width = ([.\d]+)',settings)[1]),float(re.search(r'wing_height = ([.\d]+)',settings)[1]))
    spoiler(model)


# Ribbed silk lantern with brass fittings, a tassel and curved pagoda cap.
turn([(-.42,.023),(.28,.029),(.34,.072),(.38,.078)],dark)
turn([(.335,.086),(.361,.102),(.39,.092),(.714,.092),(.737,.112),(.765,.062)],gold)
turn([(.38,.087),(.421,.125),(.509,.146),(.595,.146),(.676,.125),(.715,.087)],lambda i,j:'df4636' if i%2 else 'ff6243',16)
for y,r in [(.426,.13),(.51,.15),(.591,.15),(.67,.13)]:
    turn([(y-.004,r),(y+.004,r)],'ffb766',16)
turn([(.743,.186),(.764,.192),(.782,.126),(.84,.043),(.861,.012)],lambda i,j:gold if j==0 else dark)
turn([(.85,.029),(.88,.035),(.924,.005)],gold)
finish('lantern', True)

# UV.x above 1 selects a painted material in scenery.gdshader.
rings=[]
for j,(h,r) in enumerate([(-.5,.25),(-.29,.34),(-.14,.43),(.14,.48),(.32,.51),(.46,.49),(.497,.392)]):
    row=[]
    for i in range(24):
        a=i*tau/24
        radius=r*(1+.126*sin(3*a)+.078*cos(5*a)+.096*cos(9*a+j*.39))
        row.append((radius*cos(a),h+.022*sin(a*5.0),radius*sin(a)*1.16))
    rings.append(row)
loft(rings,lambda i,j: ('7888a1','97a4b3','b3c0d1','cfe1e3','e0e5d2','f4f4ee')[j])
finish('crag',False,lambda color,i:(abs((i%12)/6-1),.5-verts[i][2]))

# A shared jade and ivory rostrum, scaled to the three award heights.
profile=[(0,2.39),(.05,2.39),(.091,2.31),(.145,2.26),(.19,2.27),(.79,2.27),
         (.816,2.29),(.87,2.375),(.907,2.39),(.94,2.38),(.993,2.31),(1,2.16),(1,1.99)]
turn(profile,lambda i,j:[gold,dark,'edd5b4',gold,white,gold,'dfc49a',gold,dark,gold,'f9ead1',gold][j],96)
inks[-1]='faf1dc'
finish('podium',False,lambda c,i:(3.01+.98*abs(i%16-8)/8,1-(verts[i][2]-.19)/.6) if c==white else (0,0))

# Lotus finials, decorated bridge panels and a draped silk course pennant.
turn([(-.15,.39),(-.08,.41),(-.04,.317),(.02,.23),(.105,.278),(.202,.172),(.26,.02)],
     lambda i,j: (dark,gold,'ece4cb',gold,'ffce64','fff5bd')[j],8)
finish('finial',True)
loft([[(x,y,z) for y,z in [(-.5,-.5),(-.5,.5),(.5,.5),(.5,-.5)]] for x in (-.5,.5)],white)
finish('balustrade',False,lambda c,i:(3.1+(.69 if i%4 in (1,2) else 0),.64 if i%4<2 else .29))
rows=[]
for j in range(6):
    t=j/5
    rows.append([(x,1.49-2.94*t-.27*t**4*(1-abs(x)/.7),d+.111*sin(t*9.0)) for x,d in
                 [(-.682,-.036),(0,-.063),(.682,-.036),(.682,.036),(0,.053),(-.682,.036)]])
loft(rows,white)
finish('pennant',False,lambda c,i:(3.49+verts[i][0]*.702,(i//6)*.2))

# A collectible jade lotus with an openwork gold cage.
turn([(-.61,.012),(-.38,.289),(.06,.43),(.48,.29),(.68,.018)],'37ecc9',10)
for k in range(6):
    a=k*tau/6
    along([(r*cos(a),y,r*sin(a)) for r,y in [(0,-.74),(.19,-.53),(.54,-.14),(.59,.21),(.26,.51),(.12,.64)]],
          [.021,.066,.048,.021,.037,.018],gold,6)
for h in (-.52,.56):
    turn([(h-.06,.29),(h,.35),(h+.06,.29)],gold,12)
finish('relic',True)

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
turn([(-1,2.36),(1,1.9),(3.1,1.73),(5.1,1.55),(7.1,1.38),(9.1,1.22),(10.7,1.06)],'fff0d9',16)
for h,r in [(1,1.94),(5.1,1.59),(9.1,1.26)]:
    turn([(h-.24,r),(h-.12,r+.14),(h,r+.15),(h+.09,r)],lambda i,j:gold if j==1 else '8d4432',16)
    for k in range(8):
        a=k*tau/8
        turn([(h+.05,.049),(h+1.34,.06),(h+1.52,.021)],dark,5,r*cos(a),r*sin(a))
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
finish('junk',False,lambda c,i: (4.49+max(-.47,min(.47,(verts[i][1]+1.95)*.23)),1-(verts[i][2]-1.75)/8.1)
       if c in ('ca4024','e95228') else (0,0))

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
finish('dragon',True,lambda c,i: (5.48+verts[i][0]*.575,(11-verts[i][2])*.214) if c=='b2dacf' else (0,0))

# Leather-wrapped yoke, fitted at the rig's two 28 cm grip targets.
rows = []
for i in range(33):
    a = i*tau/32
    rows.append([((.28+.036*cos(b))*cos(a), (.213+.036*cos(b))*sin(a), .039*sin(b))
                 for b in [k*tau/8 for k in range(8)]])
loft(rows, lambda i,j: gold if j in (3,12,19,28) else '101627', caps=False)
for side in (-1,1):
    along([(0,0,0), (.17*side,-.04,0), (.274*side,0,0)], [.074,.035,.043],steel,8)
    along([(0,-.08,0),(.1*side,-.18,0)], [.034,.02],dark,6)
along([(0,0,-.07),(0,0,-.04),(0,0,.04),(0,0,.071)], [.058,.093,.093,.071],gold,16)
along([(0,0,-.106),(0,0,-.092),(0,0,-.064),(0,0,.064),(0,0,.092),(0,0,.106)], [.016,.047,.059,.059,.047,.016],jade,16)
finish('steering', True, finish_surface)

# The full tyre, brake disc and paired swept spokes rotate about the X axle.
for model,count in enumerate((10,12,14)):
    spec = ('gale', 'blaze', 'aero')[model]
    settings = (root/f'src/kart/{spec}.tres').read_text(encoding='utf-8')
    hub = re.search(r'hub_color = "(\w+)"',settings)[1]
    for half,side in enumerate((-1,1)):
        profile = [(-.21,.287),(-.217,.363),(-.192,.389),(-.161,.4),(.161,.4),(.201,.391),
                   (.229,.375),(.236,.347),(.236,.303),(.236,.291),(.239,.277),(.234,.269),
                   (.167,.256),(.145,.233),(.151,.196),(.153,.106),(.21,.085),(.244,.062),(.246,.042)]
        bands=[rubber]*2+['212738']*3+[rubber]*3+[steel,hub,gold,steel,rubber,carbon,'424252',carbon,steel,gold]
        loft([[(side*x,r*cos(i*tau/32),r*sin(i*tau/32)) for i in range(32)] for x,r in profile],lambda i,j: bands[j])
        inks[-1]=jade
        # Inner lip and ventilated disc remain visible from the driver's side.
        lip=[(-.211,.294),(-.221,.279),(-.222,.262),(-.188,.254),(-.185,.162),(-.212,.098),(-.226,.076)]
        loft([[(side*x,r*cos(i*tau/32),r*sin(i*tau/32)) for i in range(32)] for x,r in lip],
             lambda i,j:[hub,gold,steel,carbon if i%4 else steel,steel,hub][j],caps=False)
        for i in range(count):
            angle=tau*i/count
            rows=[]
            for r,x,w in [(.04,.217,.042),(.096,.217,.033),(.174,.206,.022),(.235,.216,.024),(.278,.219,.031)]:
                a=angle+side*(.5+.22*model)*r
                rows.append([(side*(x+dx),r*cos(a)-sin(a)*w*f,r*sin(a)+cos(a)*w*f) for dx,f in
                             [(-.022,-1),(.011,-1),(.018,-.75),(.018,.75),(.011,1),(-.022,1)]])
            loft(rows,lambda k,j: gold if k in (1,3) else hub if k==2 else carbon)
            y,z=.074*cos(angle),.074*sin(angle)
            along([(side*.226,y,z),(side*.243,y,z)],.011,hub,6)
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

for i in range(4):
    a=tau*i/4
    def blade(x,y,z):
        return (cos(a)*x-sin(a)*y, sin(a)*x+cos(a)*y,z)
    along([blade(0,0,0),blade(0,8.6,.04)],.127,gold,6)
    rows=[]
    for j in range(5):
        t=j/4
        w=1.48+1.32*t
        y=2.2+5.9*t
        row=[blade(w*k/6,y+.35*k/6,.42*sin(pi*k/6)+.19*k/6) for k in range(7)]
        rows.append(row+[(x,b,c-.076) for x,b,c in reversed(row)])
        along(row,.065,gold,4)
    loft(rows,lambda i,j: gold if i in (0,5,7,12) else ('35866c','56ac88')[j%2])
along([(0,0,-.48),(0,0,.35),(0,0,.46),(0,0,1.18)],[1.18,1.39,1.21,.27],lambda i,j:gold if j<2 else jade,18)
finish('rotor',False,lambda c,i:(6,0) if c in ('35866c','56ac88') else (0,0))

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
