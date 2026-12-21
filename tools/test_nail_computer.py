#!/usr/bin/env python3
"""Headless test for carts/nail-computer.p8.

Runs the cart's own code in PICO-8 (-x) with a test appended: every level
starts unsolved, the answer key below solves it, and the nand level is also solved
through the cursor the way a player would. Screens are saved as PNGs (and as rows of palette digits, the format of a
cart's __label__) when a directory is given.

It also checks looking inside a part, all the way down, and the screen that
shows every relay.

usage: python3 tools/test_nail_computer.py [screenshot-dir]
       python3 tools/test_nail_computer.py --blueprints
         (writes the answer key into the cart as the built-in inside of each
         part, for when the player did not build it this session)
"""
import os, subprocess, sys, tempfile, zlib, struct

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PICO8 = os.environ.get('PICO8', '/Applications/PICO-8.app/Contents/MacOS/pico8')
PAL = ['000000', '1d2b53', '7e2553', '008751', 'ab5236', '5f574f', 'c2c3c7', 'fff1e8',
       'ff004d', 'ffa300', 'ffec27', '00e436', '29adff', '83769c', 'ff77a8', 'ffccaa']

TEST = r'''
-- appended by tools/test_nail_computer.py
_init()
-- the save slot outlives a run: start from nothing
dset(0,0) maxlv,sel=1,1
local fails=0
local function ok(c,m)
 if(not c) fails+=1 printh("FAIL "..m)
end
local function o(n,k) return {n=n,k=k or 1} end
local function g(t,x,y,...)
 local n=mk(t,x,y)
 for k,s in ipairs({...}) do n.s[k]=s end
 return n
end
local function lamp(k,s) outs[k].s[1]=s end
local function shot(name)
 _draw()
 printh("--shot "..name)
 local hx="0123456789abcdef"
 for y=0,127 do
  local s=""
  for x=0,127 do local c=pget(x,y)%16 s..=sub(hx,c+1,c+1) end
  printh(s)
 end
end

-- answer key, one per level
local sol={
 function(a) lamp(1,o(a)) end,
 function(a)
  lamp(1,o(g("relay",50,34,o(g("+",30,16)),o(a)),1))
 end,
 function(a,b) lamp(1,o(g("relay",50,34,o(b),o(a)),2)) end,
 function(a,b)
  local r=g("relay",24,10,o(b),o(a))
  local p=g("+",40,70)
  lamp(1,o(g("relay",70,40,o(p),o(r,2)),1))
 end,
 function(a) lamp(1,o(g("nand",50,30,o(a),o(a)))) end,
 function(a,b) lamp(1,o(g("not",70,30,o(g("nand",34,28,o(a),o(b)))))) end,
 function(a,b)
  lamp(1,o(g("nand",70,30,o(g("not",34,14,o(a))),o(g("not",34,50,o(b))))))
 end,
 function(a,b)
  lamp(1,o(g("and",74,30,o(g("or",36,14,o(a),o(b))),o(g("nand",36,50,o(a),o(b))))))
 end,
 function(a,b)
  lamp(1,o(g("and",50,14,o(a),o(b))))
  lamp(2,o(g("xor",50,46,o(a),o(b))))
 end,
 function(a,b,c)
  local h1=g("add",28,12,o(a),o(b))
  local h2=g("add",54,34,o(h1,2),o(c))
  lamp(1,o(g("or",84,14,o(h1,1),o(h2,1))))
  lamp(2,o(h2,2))
 end,
 function(a1,a0,b1,b0)
  local h=g("add",32,36,o(a0),o(b0))
  local f=g("add3",66,8,o(a1),o(b1),o(h,1))
  lamp(1,o(f,1)) lamp(2,o(f,2)) lamp(3,o(h,2))
 end,
 function(s,a,b)
  local x=g("and",52,10,o(g("not",26,8,o(s))),o(a))
  local y=g("and",52,44,o(s),o(b))
  lamp(1,o(g("or",84,28,o(x),o(y))))
 end,
 function(a,b)
  local na,nb=g("not",26,10,o(a)),g("not",26,56,o(b))
  lamp(1,o(g("and",70,9,o(na),o(nb))))
  lamp(2,o(g("and",70,24,o(a),o(nb))))
  lamp(3,o(g("and",70,39,o(na),o(b))))
  lamp(4,o(g("and",70,54,o(a),o(b))))
 end,
 function(set,rst)
  local r=g("or",36,20)
  local q=g("and",70,30,o(r),o(g("not",36,60,o(rst))))
  r.s={o(set),o(q)}
  lamp(1,o(q))
 end,
 function(s,d)
  local m=g("select",50,30)
  m.s={o(s),o(m),o(d)}
  lamp(1,o(m))
 end,
}
ok(#sol==#lvs,"an answer for every level")
shot("title")
for i=1,#lvs do
 loadlv(i)
 ok(not pass,"level "..i.." starts unsolved")
 for t in all(pal) do ok(types[t.t],"level "..i.." part "..t.t) end
 for k=1,#outs do ok(#want[k]==ncase,"level "..i.." table width") end
 for l in all(text) do ok(#l<=30,"level "..i.." text width") end
 st="intro" shot("intro"..i)
 if lvof[lname]==i then
  ok(bps[lname],"a built-in "..lname)
  if(bps[lname]) apply(bps[lname]) runtests() ok(pass,"built-in "..lname.." passes") loadlv(i)
 end
 sol[i](unpack(ins))
 runtests()
 ok(pass,"level "..i.." answer passes")
 local s=ser()
 if(lvof[lname]==i) printh("bp "..lname.."|"..s)
 loadlv(i) apply(s) runtests()
 ok(pass and ser()==s,"level "..i.." saves and loads")
 printh("level "..i.." "..lname.." pass="..tostr(pass).." parts="..(#nodes-#ins-#outs))
 st="play" cx,cy=60,paly-6 findhot() shot("play"..i)
 if lname=="nand" then
  -- the picture on the cart
  ins[1].v[1]=1 settle() cx,cy=100,70 shot("cover")
  ins[2].v[1]=1 settle() shot("nand11")
 end
end

-- nand through the cursor
loadlv(4) st="play"
local function at(x,y) cx,cy=x,y end
local function O() play(true,false) end
local function X() play(false,true) end
local function take(k,x,y)
 at(pal[k].x+2,paly+4) O()
 ok(mode=="carry","took a part")
 at(x,y) O()
 ok(mode==nil,"put it down")
 return nodes[#nodes]
end
local function join(a,ak,b,bk)
 at(pin(a,true,ak)) O()
 ok(mode=="wire","started a wire")
 at(pin(b,false,bk)) O()
 ok(mode==nil and b.s[bk] and b.s[bk].n==a,"joined")
end
local a,b,l=ins[1],ins[2],outs[1]
local r=take(1,40,22)
local f=take(1,78,46)
local p=take(2,44,70)
ok(#nodes==6,"three parts on the board")
ok(r.w==31 and r.h==25,"a relay is drawn big")
join(b,1,r,1) join(a,1,r,2)
ok(won==0,"not solved halfway")
-- wire the other way round: pin first, then source
at(pin(f,false,2)) O() at(pin(r,true,2)) O()
ok(f.s[2] and f.s[2].n==r,"joined backwards")
join(p,1,f,1)
join(f,1,l,1)
ok(pass and won==1,"nand solved by hand")
ok(bps.nand==ser(),"kept the nand to look inside")
shot("solved")
X() ok(won==2,"x stays on the level")
-- switches
ok(l.v[1]==1,"lamp on with both off")
at(a.x+2,a.y+4) X() at(b.x+2,b.y+4) X()
ok(l.v[1]==0,"lamp off with both on")
shot("lit")
-- cut a wire, lamp goes dark for a=b=1 either way; table must fail
at(pin(f,false,1)) X()
ok(f.s[1]==nil and not pass,"cut a wire")
join(p,1,f,1)
ok(pass,"rejoined")
-- delete a part: its wires go too
at(r.x+10,r.y+3) X()
ok(#nodes==5 and f.s[2]==nil and not pass,"deleted a part")
-- carry a part to the parts row to bin it
at(p.x+4,p.y+4) O() at(60,paly+4) O()
ok(#nodes==4,"binned a part")
-- solving moves on and unlocks
loadlv(1) st="play" sol[1](unpack(ins)) dirty=true play(false,false)
ok(won==1 and maxlv==5,"solving nand by hand unlocked level 5")
O()
ok(lv==2 and st=="intro","next level")
-- memory keeps its state between frames
loadlv(#lvs) st="play" sol[#lvs](unpack(ins))
local s,d,q=ins[1],ins[2],outs[1]
local function set(n,v) n.v[1]=v play(false,false) end
set(d,1) set(s,1) set(s,0) set(d,0)
ok(q.v[1]==1,"latch remembers 1")
set(s,1) set(s,0) set(d,1)
ok(q.v[1]==0,"latch remembers 0")
-- look inside a part: press twice
unwind() loadlv(5) st="play"
local nd=g("nand",50,30,o(ins[1]),o(ins[1])) lamp(1,o(nd)) dirty=true play(false,false)
ok(won==1,"not solved") X()
local function anim() local i=0 while zd and i<20 do zstep() i+=1 end end
at(nd.x+4,nd.y+4) O() ok(mode=="carry","picked up") O()
ok(zd==1 and nd.x==50 and nd.y==30 and #nodes==3,"second press zooms, part stays put")
zstep() zstep() zstep() shot("zoom")
anim()
ok(look and lname=="nand" and #stack==1,"inside nand")
ok(ins[1].v[1]==0 and ins[2].v[1]==0 and outs[1].v[1]==1,"inside starts with the part's inputs")
cx,cy=60,paly-4 findhot() shot("inside")
local n0=#nodes
at(nodes[#nodes].x+2,nodes[#nodes].y+2) O()
ok(look and #nodes==n0 and mode==nil,"cannot pick up a part inside")
X() anim() ok(not look and #stack==0,"x went back") zoomin(nd) anim()
at(ins[1].x+2,ins[1].y+4) X() ok(ins[1].v[1]==1,"flip a switch inside")
at(60,paly-4) X() anim()
ok(not look and lname=="not" and #stack==0 and #nodes==3 and ins[1].v[1]==0,"back out")

-- every relay
unwind() loadlv(11) st="play" sol[11](unpack(ins)) runtests()
at(allc.x+3,paly+4) O()
ok(mach and mcount==54,"2-bit add is 54 relays, got "..tostr(mcount))
local function chk(i,n)
 for k,l in ipairs(i.outs) do ok(l.v[1]==n.v[k],"all: inside agrees with the part") end
 for m,c in pairs(i.kids) do chk(c,m) end
end
for c=0,15 do
 for k=1,4 do ins[k].v[1]=(c>>(k-1))&1 end
 play(false,false)
 for n,i in pairs(mtree) do chk(i,n) end
end
ins[2].v[1]=0 ins[3].v[1]=0 play(false,false) shot("all")
at(60,40) O() ok(not mach,"closed")
loadlv(13) sol[13](unpack(ins)) runtests() showall() play(false,false) ok(mcount==20,"1 of 4 is 20 relays") shot("all13") mach=false

-- zoom all the way down
unwind() loadlv(11) st="play" sol[11](unpack(ins)) runtests()
ins[1].v[1]=1 ins[4].v[1]=1 settle()
local function zin(i,name)
 local n=nodes[i]
 local v=n.v
 zoomin(n) anim()
 ok(lname==name,"inside "..name)
 for k,l in ipairs(outs) do ok(l.v[1]==v[k],name.." inside agrees with outside") end
end
zin(9,"add3") shot("deep1") zin(6,"add") zin(6,"xor") zin(4,"or") shot("deep4") zin(4,"not") zin(3,"nand")
ok(#stack==6,"six deep")
cx,cy=60,paly-4 findhot() shot("deep6")
showall() ok(mcount==2,"a nand is 2 relays") mach=false
zoomout() anim() ok(lname=="not" and #stack==5,"one back")
unwind()
ok(lname=="2-bit add" and not look and #stack==0 and #nodes==9,"unwound")
st="end" shot("end")
printh("fails="..fails)
'''

def write_png(path, rows, scale=4):
    w = h = 128 * scale
    raw = b''
    for r in rows:
        line = b''.join(bytes.fromhex(PAL[int(c, 16)]) * scale for c in r)
        raw += (b'\x00' + line) * scale
    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    open(path, 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0))
                           + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))

def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    cart = os.path.join(ROOT, 'carts', 'nail-computer.p8')
    src = open(cart).read()
    # its own save slot, so the test does not unlock levels in the real game
    src = src.replace('andyreagan_nail_computer', 'andyreagan_nail_computer_test')
    i = src.index('__gfx__')
    with tempfile.TemporaryDirectory() as tmp:
        p = os.path.join(tmp, 'harness.p8')
        open(p, 'w').write(src[:i] + TEST + src[i:])
        try:
            r = subprocess.run([PICO8, '-x', p], cwd=tmp, capture_output=True, text=True, timeout=60)
            out = r.stdout + r.stderr
        except subprocess.TimeoutExpired as e:
            out = (e.stdout or b'').decode() if isinstance(e.stdout, bytes) else (e.stdout or '')
    lines = out.split('\n')
    shots, keep, i = {}, [], 0
    while i < len(lines):
        if lines[i].startswith('--shot '):
            shots[lines[i][7:]] = lines[i + 1:i + 129]
            i += 129
        else:
            keep.append(lines[i]); i += 1
    if '--blueprints' in sys.argv:
        # the answer key becomes the cart's built-in insides of each part
        bp = [l[3:] for l in keep if l.startswith('bp ')]
        real = open(cart).read()
        a = real.index('bpdef=[[') + 8
        open(cart, 'w').write(real[:a] + '\n'.join(bp) + real[real.index(']]', a):])
        print('wrote', len(bp), 'blueprints')
        return
    print('\n'.join(l for l in keep if l.strip() and not l.startswith('bp ')))
    if args:
        sys.argv[1:] = args
        os.makedirs(sys.argv[1], exist_ok=True)
        for name, rows in shots.items():
            write_png(os.path.join(sys.argv[1], name + '.png'), rows)
            open(os.path.join(sys.argv[1], name + '.txt'), 'w').write('\n'.join(rows) + '\n')
        print(len(shots), 'screens in', sys.argv[1])
    sys.exit(0 if 'fails=0' in out else 1)

if __name__ == '__main__':
    main()
