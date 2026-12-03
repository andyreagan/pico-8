pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- butterflies vs bees
-- idea by etta

fcols={8,13,12,9,7}
maxlvl=5

function _init()
 state="title"
 t=0
 grass={}
 for i=1,60 do
  add(grass,{x=flr(rnd(128)),y=10+flr(rnd(118)),c=rnd(1)<0.5 and 11 or 1})
 end
 flowers={{x=24,y=100,c=8},{x=104,y=104,c=12},{x=16,y=30,c=9},{x=112,y=28,c=13}}
 leaves={} bees={} parts={}
end

function dist(ax,ay,bx,by)
 local dx,dy=(ax-bx)/16,(ay-by)/16
 return sqrt(dx*dx+dy*dy)*16
end

function start_game()
 lvl=1 lives=3 total=0
 start_level()
 state="play"
end

function start_level()
 need=4+lvl*2
 got=0
 flowers={}
 local slots={{34,44},{94,44},{34,98},{94,98}}
 for i=1,4 do
  add(flowers,{
   x=slots[i][1]+flr(rnd(21))-10,
   y=slots[i][2]+flr(rnd(17))-8,
   c=fcols[(i+lvl)%5+1]})
 end
 p={x=flowers[1].x,y=flowers[1].y,mov=false}
 safe=true
 inv=0 calm=60
 bees={}
 for i=1,2+lvl\2 do
  local b={vx=0,vy=0,ph=rnd(1),ox=rnd(24)-12,oy=rnd(24)-12,wt=0,tx=64,ty=64}
  repeat
   b.x=8+rnd(112) b.y=16+rnd(108)
  until dist(b.x,b.y,p.x,p.y)>56
  add(bees,b)
 end
 leaves={}
 parts={}
 fill_leaves()
end

function fill_leaves()
 while #leaves<min(3,need-got) do
  local l={ph=rnd(1)}
  local ok
  repeat
   ok=true
   l.x=8+flr(rnd(112)) l.y=18+flr(rnd(102))
   for f in all(flowers) do
    if dist(l.x,l.y,f.x,f.y)<18 then ok=false end
   end
   for o in all(leaves) do
    if dist(l.x,l.y,o.x,o.y)<14 then ok=false end
   end
   if dist(l.x,l.y,p.x,p.y)<20 then ok=false end
  until ok
  add(leaves,l)
 end
end

function wander_target(b)
 local n=0
 repeat
  b.tx=8+rnd(112) b.ty=16+rnd(108)
  n+=1
 until dist(b.tx,b.ty,p.x,p.y)>44 or n>20
 b.wt=60+flr(rnd(60))
end

function _update()
 t+=1
 if state=="title" then
  if btnp(4) or btnp(5) then start_game() end
 elseif state=="play" then
  update_play()
 elseif state=="next" then
  if btnp(4) then lvl+=1 lives=min(3,lives+1) start_level() state="play" end
 else
  if btnp(4) then state="title" end
 end
end

function update_play()
 -- butterfly
 local dx,dy=0,0
 if btn(0) then dx-=1 end
 if btn(1) then dx+=1 end
 if btn(2) then dy-=1 end
 if btn(3) then dy+=1 end
 if dx!=0 and dy!=0 then dx*=0.707 dy*=0.707 end
 p.mov=dx!=0 or dy!=0
 p.x=mid(4,p.x+dx*1.4,123)
 p.y=mid(14,p.y+dy*1.4,123)

 local was=safe
 safe=false
 for f in all(flowers) do
  if dist(p.x,p.y,f.x,f.y)<9 then safe=true end
 end
 if safe and not was then sfx(3) end
 if inv>0 then inv-=1 end
 if calm>0 then calm-=1 end

 -- leaves
 for l in all(leaves) do
  if dist(p.x,p.y,l.x,l.y)<7 then
   del(leaves,l)
   got+=1 total+=1
   sfx(0)
   for i=1,6 do
    add(parts,{x=l.x,y=l.y,vx=rnd(2)-1,vy=rnd(2)-1,n=12,c=rnd(1)<0.5 and 11 or 10})
   end
  end
 end
 if got>=need then
  sfx(2)
  state=lvl>=maxlvl and "win" or "next"
  return
 end
 fill_leaves()

 -- bees
 local spd=0.45+lvl*0.06
 local chase=not safe and calm==0
 for b in all(bees) do
  local tx,ty,mx
  if chase then
   tx,ty,mx=p.x,p.y,spd
   if dist(b.x,b.y,p.x,p.y)>26 then tx+=b.ox ty+=b.oy end
   b.wt=0
  else
   b.wt-=1
   if b.wt<=0 or dist(b.x,b.y,b.tx,b.ty)<6 then wander_target(b) end
   tx,ty,mx=b.tx,b.ty,spd*0.7
  end
  local a=atan2(tx-b.x,ty-b.y)
  b.vx+=cos(a)*0.06
  b.vy+=sin(a)*0.06
  local v=dist(b.vx,b.vy,0,0)
  if v>mx then b.vx*=mx/v b.vy*=mx/v end
  b.x=mid(4,b.x+b.vx,123)
  b.y=mid(14,b.y+b.vy,123)
  -- bees stay off the flowers
  for f in all(flowers) do
   local d=dist(b.x,b.y,f.x,f.y)
   if d<13 and d>0 then
    b.x=f.x+(b.x-f.x)*13/d
    b.y=f.y+(b.y-f.y)*13/d
   end
  end
  if not safe and inv==0 and dist(b.x,b.y,p.x,p.y)<5 then
   lives-=1
   inv=90 calm=75
   sfx(1)
   if lives<=0 then
    state="over"
    sfx(4)
    return
   end
  end
 end

 for q in all(parts) do
  q.x+=q.vx q.y+=q.vy q.n-=1
  if q.n<=0 then del(parts,q) end
 end
end

function draw_flower(f,glow)
 for i=0,4 do
  local a=i/5+0.05
  circfill(f.x+cos(a)*5.5,f.y+sin(a)*5.5,4,f.c)
 end
 for i=0,4 do
  local a=i/5+0.05
  circ(f.x+cos(a)*5.5,f.y+sin(a)*5.5,4,f.c==7 and 6 or 2)
 end
 for i=0,4 do
  local a=i/5+0.05
  circfill(f.x+cos(a)*5,f.y+sin(a)*5,3,f.c)
 end
 circfill(f.x,f.y,3,10)
 circfill(f.x,f.y,1,9)
 if glow then circ(f.x,f.y,12+(t\4)%2,7) end
end

function draw_field()
 cls(3)
 for g in all(grass) do
  pset(g.x,g.y,g.c==1 and 1 or 11)
  if g.c==11 then pset(g.x+1,g.y-1,11) end
 end
end

function draw_bee(x,y,left)
 spr(3+(t\2)%2,x-4,y-4,1,1,left)
end

function cprint(s,y,c)
 print(s,64-#s*2,y,c)
end

function shadow(s,y,c)
 print(s,65-#s*2,y+1,1)
 print(s,64-#s*2,y,c)
end

function _draw()
 if state=="title" then
  draw_title()
  return
 end
 draw_field()
 for f in all(flowers) do
  draw_flower(f,state=="play" and safe and dist(p.x,p.y,f.x,f.y)<9)
 end
 for l in all(leaves) do
  spr(5,l.x-4,l.y-4+sin(t/40+l.ph)*1.5)
 end
 for q in all(parts) do pset(q.x,q.y,q.c) end
 if inv==0 or (t\3)%2==0 then
  local fr=p.mov and (t\3)%2 or (t\10)%2
  spr(1+fr,p.x-4,p.y-4)
 end
 for b in all(bees) do
  draw_bee(b.x,b.y+sin(t/20+b.ph)*1.5,b.vx<0)
 end
 -- hud
 rectfill(0,0,127,8,1)
 for i=1,3 do
  spr(i<=lives and 6 or 7,1+(i-1)*8,1)
 end
 spr(5,44,0)
 print(got.."/"..need,54,2,7)
 print("level "..lvl,99,2,7)

 if state=="next" then
  box(40,46)
  shadow("level "..lvl.." done!",50,10)
  cprint("more bees are coming...",62,7)
  cprint("press z",74,11)
 elseif state=="win" then
  box(36,54)
  shadow("you got all the leaves!",42,10)
  cprint("the butterfly wins!",54,14)
  cprint(total.." leaves",64,11)
  cprint("press z",78,7)
 elseif state=="over" then
  box(40,46)
  shadow("the bees got you!",50,8)
  cprint("you got "..total.." leaves",62,7)
  cprint("press z",74,11)
 end
end

function box(y,h)
 rectfill(8,y,119,y+h,1)
 rect(8,y,119,y+h,7)
end

function draw_title()
 draw_field()
 draw_flower(flowers[1])
 draw_flower(flowers[2])
 draw_flower(flowers[3])
 draw_flower(flowers[4])
 shadow("butterflies vs bees",10,7)
 local fr=(t\6)%2
 sspr(8+fr*8,0,8,8,26,26+sin(t/60)*2,32,32)
 sspr(24+(t\2)%2*8,0,8,8,76,32+sin(t/45)*2,24,24,true)
 spr(5,60,58+sin(t/40)*1.5)
 shadow("collect the leaves!",72,10)
 shadow("bees can't sting you",82,7)
 shadow("on a flower",89,7)
 shadow("arrows fly",102,10)
 if (t\15)%2==0 then shadow("press z to start",114,7) end
end
__gfx__
0000000001000010010000100067700000000000000000b000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000ee0110ee0e0110e00677670000677600000bbbb0088088000dd0dd000000000000000000000000000000000000000000000000000000000000000000
00000000e7e11e7e0ee11ee0006776000667766000bb3bbb8e888880d00d00d00000000000000000000000000000000000000000000000000000000000000000
00000000eee11eee07e11e700a1a1aa00a1a1aa00bb3bbb088888880d00000d00000000000000000000000000000000000000000000000000000000000000000
000000000ee11ee00ee11ee01a1a1a1a1a1a1a1a0b3bbbb0088888000d000d000000000000000000000000000000000000000000000000000000000000000000
0000000022e11e2202e11e200a1a1aa00a1a1aa003bbbb000088800000d0d0000000000000000000000000000000000000000000000000000000000000000000
000000002a2112a20a2112a0001010000010100040bb000000080000000d00000000000000000000000000000000000000000000000000000000000000000000
00000000022002200020020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
0004000024050280502b0503004030020000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300001e6601a26016650122500e6400a2300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0008000024550285502b550305502b540305503053000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000500003003034030370200000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000c00001f1501c150181501314013120000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
