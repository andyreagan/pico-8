pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- carrot quest
-- idea and drawings by abel

gy=112   -- top of the moon ground
ww=1024  -- how wide the world is

csrc={o={24,2},y={42,8},r={62,14}}

function _init()
 state="title"
 wait=0
 stars={}
 for i=1,60 do
  add(stars,{x=rnd(128),y=rnd(108),
   c=rnd({1,5,6,7,13}),p=0.05+rnd(0.3)})
 end
end

function start()
 state="play"
 p={x=16,y=gy-15,vy=0,gnd=true,ear=0,inv=0}
 lives=3
 has_y=false
 has_r=false
 safex=p.x safey=p.y
 cam=0 msg="" msgt=0 t=0 got=0
 spikes={}
 for x in all({90,215,280,372,520,533,546,
  680,835,848,861}) do
  add(spikes,{x=x,y=gy-4})
 end
 -- x, y of the top, width
 plats={{600,80,56},{716,76,70},
  {900,84,50},{960,56,50}}
 -- the carrots hide behind moon rocks
 rocks={}
 rock(40,gy) rock(150,gy,"y")
 rock(320,gy,"o") rock(420,gy)
 rock(470,gy,"r") rock(640,gy)
 rock(750,76,"o") rock(985,gy)
 gems={}
 for g in all({{120,68},{185,64},{245,70},
  {345,62},{440,66},{530,40},{624,30},
  {700,48},{760,24},{981,8},{1000,70}}) do
  add(gems,{x=g[1],y=g[2]})
 end
 items={}
end

function rock(x,y,c)
 add(rocks,{x=x,y=y,c=c,sh=0})
end

function box(ax,ay,aw,ah,bx,by,bw,bh)
 return ax<bx+bw and bx<ax+aw
  and ay<by+bh and by<ay+ah
end

function say(s)
 msg=s msgt=240
end

function land(y)
 p.y=y-15 p.vy=0 p.gnd=true
end

function hurt()
 lives-=1
 sfx(3)
 if lives<=0 then
  state="over" wait=30
  return
 end
 p.x=safex p.y=safey p.vy=0
 p.inv=40 p.ear=0
end

function _update60()
 if wait>0 then wait-=1 end
 if state=="play" then
  upd_play()
 elseif btnp(4) and wait==0 then
  if state=="title" then
   start()
  else
   state="title" wait=20
  end
 end
end

function upd_play()
 t+=1
 if msgt>0 then msgt-=1 end
 if p.inv>0 then p.inv-=1 end

 -- walk
 local dx=0
 if btn(0) then dx=-1.25 end
 if btn(1) then dx=1.25 end
 p.x=mid(0,p.x+dx,ww-12)

 -- jump: tiny, or really high
 -- with the red carrot
 if btnp(4) and p.gnd then
  p.vy=has_r and -2.9 or -1.5
  p.gnd=false
  sfx(0)
 end
 p.vy+=0.1
 if has_r and p.vy<0 and not btn(4) then
  p.vy+=0.15
 end
 local ob=p.y+15
 p.y+=p.vy
 p.gnd=false
 if p.vy>=0 then
  for q in all(plats) do
   if ob<=q[2] and p.y+15>=q[2]
    and p.x+9>q[1] and p.x+3<q[1]+q[3] then
    land(q[2])
   end
  end
  if p.y+15>=gy then land(gy) end
 end

 -- stretchy ears
 if has_y and btn(5) then
  if p.ear==0 then sfx(6) end
  p.ear=min(p.ear+2,40)
 else
  p.ear=max(p.ear-3,0)
 end

 -- look behind rocks
 for r in all(rocks) do
  if r.sh>0 then r.sh-=1 end
  if not r.done and
   box(p.x,p.y,12,15,r.x+2,r.y-9,10,9) then
   r.done=true r.sh=20
   sfx(5)
   if r.c then
    add(items,{x=r.x,y=r.y-14,vy=-2,
     c=r.c,t=0,by=r.y-8})
   else
    say("just a moon rock")
   end
  end
 end

 -- carrots that popped out
 for i in all(items) do
  i.t+=1
  i.vy+=0.1
  i.y=min(i.y+i.vy,i.by)
  if i.t>50 and
   box(p.x,p.y,12,15,i.x,i.y,14,8) then
   del(items,i)
   sfx(2)
   if i.c=="o" then
    lives+=1
    say("orange carrot! extra life")
   elseif i.c=="y" then
    has_y=true
    say("yellow carrot! \151 = long ears")
   else
    has_r=true
    say("red carrot! jump really high")
   end
  end
 end

 -- diamonds: ears or bunny
 for g in all(gems) do
  if not g.got and
   (box(p.x+3,p.y-p.ear,7,p.ear+5,g.x,g.y,8,8)
   or box(p.x,p.y+4,12,11,g.x,g.y,8,8)) then
   g.got=true
   got+=1
   sfx(1)
   if got==#gems then
    state="win" wait=60
    sfx(4)
   end
  end
 end

 -- spikes
 local safe=p.gnd and p.inv==0
 for s in all(spikes) do
  if p.inv==0 and p.x+9>s.x+1
   and p.x+3<s.x+12 and p.y+15>s.y+1 then
   hurt()
   return
  end
  if p.x+12>s.x-20 and p.x<s.x+33 then
   safe=false
  end
 end
 if safe then safex=p.x safey=p.y end

 cam=mid(0,p.x-58,ww-128)
end

function carrot(c,x,y,big)
 local s=csrc[c]
 local k=big and 2 or 1
 sspr(s[1],s[2],7,4,x,y,7*k,4*k)
end

function bunny(x,y,ear,k)
 k=k or 1
 sspr(6,1,12,4,x,y-ear,12*k,(4+ear)*k)
 sspr(6,5,12,11,x,y+4*k,12*k,11*k)
end

function space(cx)
 cls(0)
 for s in all(stars) do
  pset((s.x-cx*s.p)%128,s.y,s.c)
 end
 -- far away planets
 local x=100-cx*0.04
 circfill(x,26,9,12)
 circfill(x-3,23,3,3)
 circfill(x+4,29,2,3)
 x=260-cx*0.2
 circfill(x,50,5,14)
 line(x-9,52,x+9,48,15)
end

function _draw()
 if state=="title" then
  space(0)
  rectfill(0,gy,127,127,6)
  line(0,gy,127,gy,7)
  bunny(52,gy-30,0,2)
  carrot("o",14,gy-10,true)
  carrot("y",90,gy-10,true)
  carrot("r",108,gy-10,true)
  sspr(22,16,4,4,8,34,8,8)
  sspr(22,16,4,4,112,34,8,8)
  print("carrot quest",40,10,9)
  print("by abel",50,18,6)
  print("find the hidden carrots",18,30,7)
  print("get all the diamonds",24,38,7)
  print("\139\145 move  \142 jump  \151 ears",12,50,10)
  print("press \142 to start",28,60,11)
  return
 end

 space(cam)
 camera(cam,0)
 -- the moon
 rectfill(0,gy,ww,127,6)
 line(0,gy,ww,gy,7)
 for i=0,40 do
  local x=i*29+(i*i*7)%13
  local y=gy+5+(i*5)%9
  ovalfill(x,y,x+6+i%4,y+2,5)
 end
 for q in all(plats) do
  rectfill(q[1],q[2],q[1]+q[3]-1,q[2]+5,13)
  line(q[1],q[2],q[1]+q[3]-1,q[2],7)
  line(q[1]+1,q[2]+6,q[1]+q[3]-2,q[2]+6,5)
 end
 for r in all(rocks) do
  local x=r.x+(r.sh>0 and (r.sh\2%2)*2-1 or 0)
  ovalfill(x,r.y-9,x+13,r.y+2,r.done and 5 or 13)
  ovalfill(x+2,r.y-8,x+8,r.y-5,r.done and 13 or 6)
 end
 for s in all(spikes) do
  sspr(90,10,13,4,s.x,s.y)
 end
 for g in all(gems) do
  if not g.got then
   sspr(22,16,4,4,g.x,g.y+sin(t/90+g.x/50)*1.5,8,8)
  end
 end
 for i in all(items) do
  carrot(i.c,i.x,i.y,true)
 end
 if p.inv\3%2==0 then
  bunny(p.x,p.y,p.ear)
 end
 camera()

 -- top bar
 for i=1,lives do
  print("\135",(i-1)*7+1,1,8)
 end
 sspr(22,16,4,4,92,1)
 print(got.."/"..#gems,98,1,7)
 if has_y then carrot("y",60,1) end
 if has_r then carrot("r",70,1) end
 if msgt>0 then
  print(msg,64-#msg*2,12,10)
 end

 if state=="over" then
  rectfill(14,48,113,78,1)
  print("ouch! the spikes got you",16,54,8)
  print("press \142 to try again",22,66,7)
 elseif state=="win" then
  rectfill(10,48,117,78,1)
  print("you got all the diamonds!",14,54,10)
  print("press \142 to play again",20,66,7)
 end
end
__gfx__
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077707770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077707770000000030999900000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077707770000000039949490000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077707770000000039949490000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000077777770000000030999900000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000777777770000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000007777777777000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000777777777777000000000000000000000000b0aaaa00000000000000000000000000000000000000000000000000000000000000000000000000000000
000000776777776777000000000000000000000000baafafa0000000000000000000000000000000000000000000000000000000000000000000000000000000
000000777777777777000000000000000000000000baafafa0000000000000000000000000000000000000000000600060006000000000000000000000000000
000000777777777777000000000000000000000000b0aaaa00000000000000000000000000000000000000000000600060006000000000000000000000000000
0000007777eee7777700000000000000000000000000000000000000000000000000000000000000000000000006660666066600000000000000000000000000
00000007777e77777000000000000000000000000000000000000000000000000000000000000000000000000066666666666660000000000000000000000000
00000000777777770000000000000000000000000000000000000000000000804444000000000000000000000000000000000000000000000000000000000000
00000000077777700000000000000000000000000000000000000000000000844a4a400000000000000000000000000000000000000000000000000000000000
000000000000000000000008f0000000000000000000000000000000000000844a4a400000000000000000000000000000000000000000000000000000000000
0000000000000000000000888f000000000000000000000000000000000000804444000000000000000000000000000000000000000000000000000000000000
0000000000000000000000f888000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000f80000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
00020000185401c540205302452000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000400003055034550375403c53000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00050000181501c1501f15024150281402b1300000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000400001864014640106300c62000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00080000181501c1501f150241501f150241502414024130000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300000c6300a620086100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0002000024320283202b3100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
