pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- bearded basketball
-- idea and art: abel
-- code and sounds: claude

-- abel's notes:
-- 3 v 3 basketball
-- blue and pink hoops
-- the blue team shoots in the
-- pink hoop
-- the pink team shoots in the
-- blue hoop
-- the goal is to score 23 times
-- the players can pass the ball
-- and shoot
-- the defense can steal the pass
-- you can also steal the ball
-- shooting turns into a mini-game
-- where you have to guide the ball
-- into the hoop
-- dont forget to add the hoops
-- the ball is already drawn
-- there are three people on each
-- team

goal=23
-- team 1 blue (you), team 2 pink
-- hoop 1 blue (left), 2 pink
hoopx={8,119}
hoopy=62
tcol={12,14}
tname={"blue","pink"}
sprx={8,48}
hsx={11,52}
spots={{40,64},{26,34},{26,94}}

function _init()
 state="title"
 tt=0
 score={0,0}
 conf={}
 pops={}
 msgt=0
 nply=nply or 1
end

function dist(ax,ay,bx,by)
 local dx,dy=(ax-bx)/4,(ay-by)/4
 return sqrt(dx*dx+dy*dy)*4
end

function tp(t,i)
 return ps[(t-1)*3+i]
end

function dir(t)
 return t==1 and 1 or -1
end

function pop(s,x,y,c)
 add(pops,{s=s,x=x,y=y,c=c,t=30})
end

function newgame()
 score={0,0}
 -- who is played by a person
 human={true,nply==2}
 ctl={}
 pops={}
 ps={}
 for t=1,2 do
  for i=1,3 do
   add(ps,{team=t,i=i,x=64,y=64,
    jx=0,jy=0,jt=0,sw=0,cd=0,
    safe=0,hold=0,face=dir(t),
    mv=false})
  end
 end
 ball={x=64,y=64,vx=0,vy=0,
  st="held",t=0,team=0}
 setup(1)
 state="play"
 tt=0
 sfx(6)
end

-- team t gets the ball under
-- its own hoop
function setup(t)
 local o=3-t
 local d=dir(t)
 local ox=hoopx[t]
 local a={{18,62},{44,36},{44,92}}
 local b={{72,62},{84,40},{84,90}}
 for i=1,3 do
  local p=tp(t,i)
  p.x=ox+d*a[i][1]
  p.y=a[i][2]
  p.face=d
  local q=tp(o,i)
  q.x=ox+d*b[i][1]
  q.y=b[i][2]
  q.face=-d
 end
 for p in all(ps) do
  p.sw=0 p.cd=30 p.jt=0
  p.mv=false
 end
 ball.team=0
 give(tp(t,1))
 msg=tname[t].." ball"
 msgc=tcol[t]
 msgt=40
end

function nearest(t,x,y,ex)
 local best,bd=nil,999
 for i=1,3 do
  local p=tp(t,i)
  local d=dist(p.x,p.y,x,y)
  if p~=ex and d<bd then
   best=p bd=d
  end
 end
 return best
end

function give(p)
 ball.st="held"
 ball.own=p
 ball.t=0
 p.hold=0
 p.safe=45
 local t=p.team
 local o=3-t
 if human[t] then ctl[t]=p end
 if human[o] and ball.team~=t then
  ctl[o]=nearest(o,p.x,p.y)
 end
 ball.team=t
end

function loose(x,y,vx,vy)
 ball.st="loose"
 ball.own=nil
 ball.team=0
 ball.t=0
 ball.x=x ball.y=y
 ball.vx=vx ball.vy=vy
 for t=1,2 do
  if human[t] then
   ctl[t]=nearest(t,x,y)
  end
 end
end

function movep(p,vx,vy)
 p.x=mid(8,p.x+vx,120)
 p.y=mid(24,p.y+vy,122)
 p.mv=vx~=0 or vy~=0
 if abs(vx)>0.2 then
  p.face=sgn(vx)
 end
end

function goto_(p,tx,ty,sp)
 local d=dist(p.x,p.y,tx,ty)
 if d>2 then
  movep(p,(tx-p.x)/d*sp,
   (ty-p.y)/d*sp)
 else
  p.mv=false
 end
end

function jit(p)
 p.jt-=1
 if p.jt<=0 then
  p.jt=40+rnd(50)
  p.jx=rnd(24)-12
  p.jy=rnd(24)-12
 end
end

-- pink gets a bit better as
-- blue scores more
function pinksp()
 return 0.8+min(score[1],20)*0.012
end

function stealch()
 return 0.15+score[1]*0.008
end

function spot(p,sp)
 jit(p)
 local t=p.team
 local ax=hoopx[3-t]
 local s=spots[p.i]
 goto_(p,ax-dir(t)*s[1]+p.jx,
  s[2]+p.jy,sp*0.8)
end

-- pink player with the ball
function carrier(p,sp)
 jit(p)
 local ax=hoopx[1]
 local dh=dist(p.x,p.y,ax,hoopy)
 goto_(p,ax+30+p.jx,
  hoopy+p.jy*2,sp*0.9)
 if (dh<46 and p.hold>30
  and rnd()<0.04)
  or p.hold>240 then
  shoot(p)
  return
 end
 if p.hold>25 and p.hold%30==0
  and rnd()<0.3 then
  local q=tp(2,1+flr(rnd(3)))
  if q~=p then pass(p,q) end
 end
end

function ai(p)
 local t=p.team
 local sp=human[t] and 1 or pinksp()
 local own=ball.own
 if ball.st=="loose" then
  if nearest(t,ball.x,ball.y)==p then
   goto_(p,ball.x,ball.y+3,sp)
  else
   p.mv=false
  end
  return
 end
 if ball.team==t then
  if own==p then
   carrier(p,sp)
  elseif ball.st=="pass"
   and ball.to==p then
   goto_(p,ball.x,ball.y+6,sp*0.5)
  else
   spot(p,sp)
  end
  return
 end
 -- defense: stay between your
 -- player and your hoop
 local m=tp(3-t,p.i)
 local hx=hoopx[t]
 local d=max(dist(m.x,m.y,hx,hoopy),1)
 goto_(p,m.x+(hx-m.x)/d*10,
  m.y+(hoopy-m.y)/d*10,sp)
 -- pink tries to steal
 if not human[t] and own==m
  and m.safe==0 and p.cd==0
  and dist(p.x,p.y,m.x,m.y)<13
 then
  p.cd=40
  p.sw=10
  sfx(3)
  if rnd()<stealch() then
   sfx(4)
   pop("stolen!",p.x,p.y-16,14)
   give(p)
  end
 end
end

function opn(q)
 local d=999
 for i=1,3 do
  local o=tp(3-q.team,i)
  d=min(d,dist(q.x,q.y,o.x,o.y))
 end
 return d
end

-- who to pass to: the way you
-- are pushing, or the most
-- open teammate
function pick(me,dx,dy)
 local best,bs=nil,-999
 for i=1,3 do
  local q=tp(me.team,i)
  if q~=me then
   local s
   if dx~=0 or dy~=0 then
    local d=max(dist(me.x,me.y,q.x,q.y),1)
    s=((q.x-me.x)*dx+(q.y-me.y)*dy)/d
   else
    s=opn(q)
   end
   if s>bs then best=q bs=s end
  end
 end
 return best
end

function pass(p,to)
 if not to or to==p then return end
 ball.st="pass"
 ball.own=nil
 ball.to=to
 ball.t=0
 ball.x=p.x
 ball.y=p.y-6
 sfx(3)
 if human[to.team] then
  ctl[to.team]=to
 end
end

function shoot(p)
 local t=p.team
 local hx=hoopx[3-t]
 local d=dist(p.x,p.y,hx,hoopy)
 local hs,hb=human[t],human[3-t]
 local g=hb
 for q in all(ps) do
  if q.team~=t and
   dist(q.x,q.y,p.x,p.y)<16 then
   g=true
  end
 end
 local side=rnd()<0.5 and -1 or 1
 sh={team=t,p=p,d=d,g=g,
  hs=hs,hb=hb,
  bx=64+side*(8+d*0.25),
  by=120,vx=0,vy=0,t=0,
  ph="aim",et=0,
  wait=45,
  wind=(rnd(2)-1)*(0.01+d*0.0003),
  err=(rnd(2)-1)*(6+d*0.2),
  kx=64-side*30,kt=rnd()}
 if hs then
  if g then sh.wait=90 end
  -- person against person:
  -- the blocker starts in the
  -- middle
  if hb then sh.kx=64 end
 else
  sh.wait=12+flr(rnd(14))
  sh.wind=0
 end
 state="shot"
end

function upd_play()
 if msgt>0 then
  msgt-=1
  return
 end
 tt+=1
 local inp={}
 for t=1,2 do
  if human[t] then
   local c,pl=ctl[t],t-1
   local dx,dy=0,0
   if btn(0,pl) then dx-=1 end
   if btn(1,pl) then dx+=1 end
   if btn(2,pl) then dy-=1 end
   if btn(3,pl) then dy+=1 end
   if dx~=0 and dy~=0 then
    dx*=0.7 dy*=0.7
   end
   local sp=1.3
   if ball.own==c then sp=1.15 end
   movep(c,dx*sp,dy*sp)
   inp[t]={dx,dy}
  end
 end
 for p in all(ps) do
  if p.sw>0 then p.sw-=1 end
  if p.cd>0 then p.cd-=1 end
  if p.safe>0 then p.safe-=1 end
  if p~=ctl[1] and p~=ctl[2]
   and state=="play" then
   ai(p)
  end
 end
 if state~="play" then return end
 if ball.own then
  ball.own.hold+=1
 end
 for t=1,2 do
  if human[t] then
   local me,pl=ctl[t],t-1
   local own=ball.own
   if own==me then
    if btnp(4,pl) then
     pass(me,pick(me,inp[t][1],
      inp[t][2]))
    elseif btnp(5,pl) then
     shoot(me)
     return
    end
   elseif ball.team~=t then
    if btnp(4,pl) then
     ctl[t]=nearest(t,ball.x,
      ball.y,me)
     me=ctl[t]
    end
    if btnp(5,pl) and me.cd==0 then
     me.sw=10
     me.cd=25
     sfx(3)
     if own and
      dist(me.x,me.y,own.x,own.y)<14
      and own.safe==0
      and rnd()<0.35 then
      sfx(4)
      pop("steal!",me.x,me.y-16,
       tcol[t])
      give(me)
     end
    end
   end
  end
 end
 upd_ball()
end

function upd_ball()
 local b=ball
 b.t+=1
 if b.st=="held" then
  local o=b.own
  b.x=o.x+o.face*6
  b.y=o.y-3
  if o.mv and tt%10==0 then
   sfx(2,3)
  end
 elseif b.st=="pass" then
  local to=b.to
  local d=dist(b.x,b.y,to.x,to.y-6)
  if d<4 then
   give(to)
   return
  end
  b.x+=(to.x-b.x)/d*3
  b.y+=(to.y-6-b.y)/d*3
  -- the defense can steal
  -- the pass
  if b.t>3 then
   for p in all(ps) do
    if p.team~=to.team and
     dist(p.x,p.y-6,b.x,b.y)<6
    then
     sfx(4)
     pop("steal!",p.x,p.y-16,
      tcol[p.team])
     give(p)
     return
    end
   end
  end
 else
  b.x+=b.vx b.y+=b.vy
  b.vx*=0.95 b.vy*=0.95
  if b.x<8 or b.x>120 then
   b.vx=-b.vx
   b.x=mid(8,b.x,120)
  end
  if b.y<22 or b.y>122 then
   b.vy=-b.vy
   b.y=mid(22,b.y,122)
  end
  if b.t>12 then
   -- closest player picks it up
   local best,bd=nil,7
   for p in all(ps) do
    local d=dist(p.x,p.y-3,b.x,b.y)
    if d<bd then best=p bd=d end
   end
   if best then
    sfx(2,3)
    give(best)
   end
  end
 end
end

-- the shooting mini-game
function upd_shot()
 local s=sh
 s.t+=1
 -- the defender
 if s.g and s.ph~="end" then
  if s.hb then
   local pl=2-s.team
   if btn(0,pl) then s.kx-=1 end
   if btn(1,pl) then s.kx+=1 end
   s.kx=mid(14,s.kx,114)
  else
   s.kt+=0.008+score[1]*0.0003
   s.kx=64+sin(s.kt)*36
  end
 end
 if s.ph=="aim" then
  if s.t>=s.wait or (s.hs
   and s.t>10
   and btnp(5,s.team-1)) then
   s.ph="fly"
   s.vy=-3.27
   sfx(9)
  end
  return
 end
 if s.ph=="fly" then
  local ax=0
  if s.hs then
   local pl=s.team-1
   if btn(0,pl) then ax-=0.07 end
   if btn(1,pl) then ax+=0.07 end
  elseif s.by<64 or s.vy>0 then
   local want=mid(-1.5,
    (64+s.err-s.bx)*0.06,1.5)
   ax=mid(-0.07,
    (want-s.vx)*0.5,0.07)
  end
  s.vx=(s.vx+ax+s.wind)*0.96
  s.bx=mid(6,s.bx+s.vx,122)
  s.vy+=0.0544
  local oy=s.by
  s.by+=s.vy
  if s.g and s.vy<0
   and s.by<86 and s.by>64
   and abs(s.bx-s.kx)<9 then
   s.ph="end" s.res="block"
   s.et=40
   s.vy=1
   s.vx=s.bx<s.kx and -1.5 or 1.5
   sfx(8)
  elseif s.vy>0 and oy<58
   and s.by>=58 then
   local dx=abs(s.bx-64)
   s.ph="end"
   s.et=50
   if dx<=7 then
    s.res="in"
    s.vx=(64-s.bx)*0.1
    s.vy=1.5
    sfx(0)
   elseif dx<=15 then
    s.res="rim"
    s.vy=-1.6
    s.vx=s.bx<64 and -1.2 or 1.2
    sfx(5)
   else
    s.res="air"
    sfx(1)
   end
  end
  return
 end
 -- the end of the shot
 s.vy+=0.1
 s.bx+=s.vx
 s.by+=s.vy
 if s.by>118 then
  s.by=118
  s.vy*=-0.5
  if s.vy<-0.5 then sfx(2,3) end
 end
 if s.res=="in" then
  s.vx*=0.8
  if s.et==38 then sfx(10) end
 end
 s.et-=1
 if s.et<=0 then endshot() end
end

function endshot()
 local s=sh
 local t=s.team
 local d=dir(t)
 state="play"
 if s.res=="in" then
  score[t]+=1
  if score[t]>=goal then
   state=t==1 and "win" or "over"
   tt=0
   conf={}
   sfx(1)
   return
  end
  setup(3-t)
 elseif s.res=="block" then
  loose(s.p.x,s.p.y-4,
   -d*(1.5+rnd(1.5)),rnd(3)-1.5)
 else
  loose(hoopx[3-t]-d*6,hoopy,
   -d*(1.5+rnd(2)),rnd(4)-2)
 end
end

function _update()
 if state=="title" then
  tt+=1
  if btnp(0) or btnp(1)
   or btnp(2) or btnp(3) then
   nply=3-nply
   sfx(2)
  end
  if btnp(4) or btnp(5) then
   newgame()
  end
 elseif state=="play" then
  upd_play()
  for q in all(pops) do
   q.t-=1
   q.y-=0.4
   if q.t<=0 then del(pops,q) end
  end
 elseif state=="shot" then
  upd_shot()
 else
  tt+=1
  if tt==40 and state=="win" then
   sfx(7)
  end
  if state=="win" and tt%2==0 then
   add(conf,{x=rnd(128),y=-2,
    vx=rnd(1)-0.5,vy=1+rnd(1.5),
    c=8+flr(rnd(7))})
  end
  for c in all(conf) do
   c.x+=c.vx c.y+=c.vy
   if c.y>130 then del(conf,c) end
  end
  if tt>60 and (btnp(4) or btnp(5))
  then
   state="title"
   tt=0
  end
 end
end

-- drawing

function cprint(s,y,c,bg)
 local w=print(s,0,-20)-1
 local x=64-w/2
 if bg then
  rectfill(x-2,y-2,x+w+1,y+6,bg)
 end
 print(s,x,y,c)
end

function bigprint(s,y,c)
 s="\^w\^t"..s
 local w=print(s,0,-20)
 local x=64-w/2
 print(s,x+1,y+1,1)
 print(s,x,y,c)
end

function draw_floor()
 map(0,0,0,0,16,9)
 map(0,0,0,72,16,7)
end

function draw_hoops()
 sspr(11,41,12,23,2,hoopy-21)
 sspr(52,41,12,23,114,hoopy-21)
end

function draw_court()
 draw_floor()
 rect(3,16,124,125,7)
 line(64,16,64,125,7)
 circ(64,70,12,7)
 clip(4,17,120,108)
 circ(4,hoopy,34,12)
 circ(123,hoopy,34,14)
 clip()
 draw_hoops()
end

function draw_ball(x,y)
 sspr(80,13,6,5,x-3,y-2)
end

function draw_guy(p)
 local bob=0
 if p.mv and tt%8<4 then bob=-1 end
 ovalfill(p.x-5,p.y-1,p.x+4,p.y+1,4)
 sspr(sprx[p.team],4,12,13,
  p.x-6,p.y-12+bob)
 if p.sw>0 then
  local x=p.x+p.face*8
  line(x-2,p.y-10,x+2,p.y-6,7)
  line(x+2,p.y-10,x-2,p.y-6,7)
 end
 if ball.own==p then
  local h=3
  if p.mv then
   h=abs(sin(tt/20))*7
  end
  draw_ball(p.x+p.face*6,p.y-1-h)
 end
 local mc=p==ctl[1] and 10
  or p==ctl[2] and 7
 if mc then
  local y=p.y-17+bob-(tt%16<8 and 1 or 0)
  line(p.x-3,y-2,p.x+2,y-2,mc)
  line(p.x-2,y-1,p.x+1,y-1,mc)
  line(p.x-1,y,p.x,y,mc)
 end
end

function draw_play()
 draw_court()
 -- back to front
 local l={}
 for p in all(ps) do
  local i=#l+1
  while i>1 and l[i-1].y>p.y do
   l[i]=l[i-1]
   i-=1
  end
  l[i]=p
 end
 for p in all(l) do draw_guy(p) end
 if ball.st~="held" then
  ovalfill(ball.x-2,ball.y+5,
   ball.x+2,ball.y+6,4)
  draw_ball(ball.x,ball.y)
 end
 for q in all(pops) do
  print(q.s,q.x-#q.s*2+1,q.y+1,1)
  print(q.s,q.x-#q.s*2,q.y,q.c)
 end
 draw_hud()
 if msgt>0 then
  bigprint(msg,56,msgc)
 end
end

function draw_hud()
 rectfill(0,0,127,8,1)
 print("blue "..score[1],2,2,12)
 local s="pink "..score[2]
 print(s,127-#s*4,2,14)
 local h="\142swap \151steal"
 if state=="play" and ball.team==1 then
  h="\142pass \151shoot"
 end
 if human[2] then
  h="first to 23"
 end
 local w=print(h,0,-20)
 print(h,64-w/2,2,7)
end

function draw_shot()
 local s=sh
 local ht=3-s.team
 cls(1)
 -- the crowd
 for i=0,15 do
  for j=0,3 do
   local c=(i*7+j*5)%3==0 and 13 or 5
   circfill(4+i*8+j%2*4,
    46+j*9,3,c)
  end
 end
 map(0,0,0,84,16,6)
 line(0,84,127,84,4)
 -- the hoop
 rectfill(68,50,87,84,tcol[ht])
 sspr(hsx[ht],41,12,13,40,6,48,52)
 oval(52,55,76,61,9)
 oval(52,56,76,62,9)
 for i=0,4 do
  line(53+i*5.5,60,57+i*3.5,73,7)
 end
 line(55,66,73,66,7)
 if s.g then
  ovalfill(s.kx-10,86,s.kx+9,89,4)
  sspr(sprx[ht],4,12,13,
   s.kx-12,62,24,26)
 end
 if s.by>100 then
  ovalfill(s.bx-5,121,s.bx+5,123,4)
 end
 sspr(80,13,6,5,s.bx-6,s.by-5,12,10)
 if s.res=="in" then
  for i=0,4 do
   line(53+i*5.5,60,57+i*3.5,73,7)
  end
  line(52,59,76,59,9)
 end
 rectfill(0,0,127,8,1)
 print("blue "..score[1],2,2,12)
 local t="pink "..score[2]
 print(t,127-#t*4,2,14)
 cprint(tname[s.team].." shoots",2,7)
 if s.ph=="end" then
  local r=s.res
  if r=="in" then
   bigprint("swish!",98,10)
  elseif r=="rim" then
   bigprint("off the rim",98,9)
  elseif r=="air" then
   bigprint("air ball",98,8)
  else
   bigprint("blocked!",98,8)
  end
 else
  if s.hs then
   local h="\139\145 guide the ball"
   if s.ph=="aim" then
    h="\151 shoot  \139\145 guide"
   end
   cprint(h,92,tcol[s.team],1)
   if abs(s.wind)>0.012 then
    print(s.wind<0 and "\139 wind"
     or "wind \145",2,12,6)
   end
  end
  if s.hb then
   cprint("\139\145 block the shot!",
    101,tcol[ht],1)
  end
 end
end

function draw_title()
 draw_court()
 sspr(8,4,12,13,34,82,24,26)
 sspr(48,4,12,13,70,82,24,26)
 sspr(80,13,6,5,58,
  94-abs(sin(tt/40))*10,12,10)
 rectfill(8,12,119,46,1)
 rect(8,12,119,46,10)
 bigprint("bearded",15,10)
 bigprint("basketball",26,9)
 cprint("3 v 3  by abel",39,7)
 cprint("blue shoots in the pink hoop",
  52,12,1)
 cprint("first to 23 wins",61,7,1)
 cprint("arrows move \142pass \151shoot",
  70,7,1)
 cprint("defense: \142swap \151steal",
  112,7,1)
 local s=nply==1 and "1 player"
  or "2 players"
 cprint("\139 "..s.." \145  \151 play",
  121,tt%30<20 and 10 or 9,1)
end

function draw_end()
 draw_court()
 local w=state=="win" and 1 or 2
 sspr(sprx[w],4,12,13,52,
  66-abs(sin(tt/30))*8,24,26)
 for c in all(conf) do
  rectfill(c.x,c.y,c.x+1,c.y+1,c.c)
 end
 bigprint(tname[w].." wins!",30,tcol[w])
 cprint(score[1].." to "..score[2],
  46,7,1)
 if human[2] then
  cprint(tname[w].." scored 23 times!",
   98,10,1)
 elseif state=="over" then
  cprint("so close! try again",98,7,1)
 else
  cprint("you scored 23 times!",98,10,1)
 end
 if tt>60 and tt%30<20 then
  cprint("press \151",110,7,1)
 end
end

function _draw()
 if state=="title" then
  draw_title()
 elseif state=="play" then
  draw_play()
 elseif state=="shot" then
  draw_shot()
 else
  draw_end()
 end
end
__gfx__
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00700700000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00077000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0007700000005555000000000000000000000000000000000000aaaa000000000000000000000000000000000000000000000000000000000000000000000000
00700700000074470000000000000000000000000000000000007ff7000000000000000000000000000000000000000000000000000000000000000000000000
0000000000004dd4000000000000000000000000000000000000f66f000000000000000000000000000000000000000000000000000000000000000000000000
0000000000004444000000000000000000000000000000000000ffff000000000000000000000000000000000000000000000000000000000000000000000000
000000004447cccc74440000000000000000000000000000fff7eeee7fff00000000000000000000000000000000000000000000000000000000000000000000
000000000007cccc700000000000000000000000000000000007eeee700000000000000000000000000000000000000000000000000000000000000000000000
000000000000cccc000000000000000000000000000000000000eeee000000000000000000000000000000000000000000000000000000000000000000000000
000000000000cccc000000000000000000000000000000000000eeee000000000000000000000000000000000000000000000000000000000000000000000000
00000000000077770000000000000000000000000000000000007777000000000000000000000000000000000000000000000000000000000000000000000000
000000000000c00c000000000000000000000000000000000000e00e0000000000000000000000000a7aa0000000000000000000000000000000000000000000
000000000000c00c000000000000000000000000000000000000e00e000000000000000000000000aa777a000000000000000000000000000000000000000000
00000000000070070000000000000000000000000000000000007007000000000000000000000000777777000000000000000000000000000000000000000000
00000000000880088000000000000000000000000000000000088008800000000000000000000000777aaa000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000000000000a7aa0000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000ffffffffffffffffffffffffffffffff000000000000000000000000
00000000000000cccccc00000000000000000000000000000000000eeeeee00000000000ffffffffffffffffffffffffffffffff000000000000000000000000
0000000000000cccccccc000000000000000000000000000000000eeeeeeee0000000000ffffffffffffffffffffffffffffffff000000000000000000000000
000000000000cccccccccc0000000000000000000000000000000eeeeeeeeee000000000ffffffffffffffffffffffffffffffff000000000000000000000000
00000000000cccccccccccc00000000000000000000000000000eeeeeeeeeeee00000000ffffffffffffffffffffffffffffffff000000000000000000000000
00000000000cccccccccccc00000000000000000000000000000eeeeeeeeeeee00000000fffffff999999fffffffffffff999999000000000000000000000000
00000000000cccccccccccc00000000000000000000000000000eeeeeeeeeeee00000000fffffff9fffffffffff9ffffff9fffff000000000000000000000000
00000000000cccccccccccc00000000000000000000000000000eeeeeeeeeeee00000000fffffff9fffffffffff9ffffff9fffff000000000000000000000000
000000000000cccccccccc000000000000000000000000000000eeeeeeeeeee00000000099999999fffffffffff99999999fffff000000000000000000000000
000000000000ccc7777ccc0000000000000000000000000000000eee7777eee000000000fffffff9999999999999ffffff999999000000000000000000000000
000000000000ccc777cccc0000000000000000000000000000000eee777eeee000000000fffffff9ffffff9ffff9ffffff9fffff000000000000000000000000
000000000000ccc7c77ccc0000000000000000000000000000000eee7e77eee000000000fffffff9999999fffff9ffffff9fffff000000000000000000000000
0000000000000cc7777ccc0000000000000000000000000000000eee7777eee000000000ffffff99ffff9ffffff9fffff99fffff000000000000000000000000
0000000000000ccccccc0000000000000000000000000000000000eeeeeee00000000000ffffff9fffff9fffff99fffff9ffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000ffffff9fffff9fffff9ffffff9ffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000ffffff9fffff9ffffff9fffff9ffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee000000000009999999fffff9fffff999ffff9ffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000ffffff9999999ffff9ff9fffffffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000ffffff9fffff9fff9ffff9ffffffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000ffffff9fffff9f99ffffff9fffffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000fffff99fffff99fffffffff99fffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000fffff9ffffff99ffffffffffffffffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000fffffffffffffffffffff9999999ffff000000000000000000000000
000000000000000ccccc000000000000000000000000000000000000eeeee00000000000ffffff9999999ffffffff9fffff9ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000ffffff9fffff9ffffffff9fffff9ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000ffffff9fffff9ff9999999fffff9ffff000000000000000000000000
0000000000000000000000000000000000000000000000000000000000000000000000009999999fffff9f9ffffff9999999ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000ffffff99999999fffffff9fffff9ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000ffffff9fffff9ffffffff9fffff9ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000ffffff9fffff9fffffff99fffff9ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000fffff99fffff9fffffff9ffffff9ffff000000000000000000000000
000000000000000000000000000000000000000000000000000000000000000000000000fffff9ffffff9ffffffffffff9fffff9000000000000000000000000
__label__
ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff
fffffff999999fffffffffffff999999fffffff999999fffffffffffff999999fffffff999999fffffffffffff999999fffffff999999fffffffffffff999999
fffffff9fffffffffff9ffffff9ffffffffffff9fffffffffff9ffffff9ffffffffffff9fffffffffff9ffffff9ffffffffffff9fffffffffff9ffffff9fffff
fffffff9fffffffffff9ffffff9ffffffffffff9fffffffffff9ffffff9ffffffffffff9fffffffffff9ffffff9ffffffffffff9fffffffffff9ffffff9fffff
99999999fffffffffffffffffffffffffffffffffffffffffff99999999fffff99999999fffffffffff99999999fffff99999999fffffffffff99999999fffff
fffffff9ffffffffffffffffffffffffffffffff999999999999ffffff999999fffffff9999999999999ffffff999999fffffff9999999999999ffffff999999
fffffff9ffffffffffffffffffffffffffffffffffffff9ffff9ffffff9ffffffffffff9ffffff9ffff9ffffff9ffffffffffff9ffffff9ffff9ffffff9fffff
fffffff9ffffffffffffffffffffffffffffffff999999fffff9ffffff9ffffffffffff9999999fffff9ffffff9ffffffffffff9999999fffff9ffffff9fffff
ffffff99aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaf99fffff
ffffff9fa11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111af9ffffff
ffffff9fa11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111af9ffffff
ffffff9fa111111111111111111111111111aaaaaa11aaaaaa11aaaaaa11aaaaaa11aaaa1111aaaaaa11aaaa1111111111111111111111111111111af9ffffff
fff77777a111111111111111111111111111aaaaaa11aaaaaa11aaaaaa11aaaaaa11aaaa1111aaaaaa11aaaa1111111111111111111111111111111a77777fff
fff7ffffa111111111111111111111111111aa11aa11aa111111aa11aa11aa11aa11aa11aa11aa111111aa11aa11111111111111111111111111111affff7fff
fff7ffffa111111111111111111111111111aa11aa11aa111111aa11aa11aa11aa11aa11aa11aa111111aa11aa11111111111111111111111111111affff7fff
fff7ffffa111111111111111111111111111aaaa1111aaaa1111aaaaaa11aaaa1111aa11aa11aaaa1111aa11aa11111111111111111111111111111affff7fff
fff7ffffa111111111111111111111111111aaaa1111aaaa1111aaaaaa11aaaa1111aa11aa11aaaa1111aa11aa11111111111111111111111111111a9fff7fff
fff7fff9a111111111111111111111111111aa11aa11aa111111aa11aa11aa11aa11aa11aa11aa111111aa11aa11111111111111111111111111111affff7fff
fff7fff9a111111111111111111111111111aa11aa11aa111111aa11aa11aa11aa11aa11aa11aa111111aa11aa11111111111111111111111111111a99997fff
fff7fff9a111111111111111111111111111aaaaaa11aaaaaa11aa11aa11aa11aa11aaaaaa11aaaaaa11aaaaaa11111111111111111111111111111afff97fff
99979999a111111111111111111111111111aaaaaa11aaaaaa11aa11aa11aa11aa11aaaaaa11aaaaaa11aaaaaa11111111111111111111111111111afff97fff
fff7fff9a11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111afff97fff
fff7fff9a11111111111111199999911999999111199991199119911999999119999991199999911999999119911111199111111111111111111111a99997fff
fff7fff9a11111111111111199999911999999111199991199119911999999119999991199999911999999119911111199111111111111111111111afff97fff
fff7cccca11111111111111199119911991199119911111199119911991111111199111199119911991199119911111199111111111111111111111aeeee7fff
fff7ff9fa11111111111111199119911991199119911111199119911991111111199111199119911991199119911111199111111111111111111111afff97fff
fff7ff9fa11111111111111199991111999999119999991199991111999911111199111199991111999999119911111199111111111111111111111afff97fff
fff7ff9fa11111111111111199991111999999119999991199991111999911111199111199991111999999119911111199111111111111111111111af9ff7ff9
9997999fa11111111111111199119911991199111111991199119911991111111199111199119911991199119911111199111111111111111111111affff7fff
fff7ff99a11111111111111199119911991199111111991199119911991111111199111199119911991199119911111199111111111111111111111affff7fff
fff7ff9fa11111111111111199999911991199119999111199119911999999111199111199999911991199119999991199999911111111111111111affff7fff
fff7ff9fa11111111111111199999911991199119999111199119911999999111199111199999911991199119999991199999911111111111111111affff7fff
fff7f99fa11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111affff7fff
fff7f9ffa11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111aff997999
fff7ffffa11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111aff9f7fff
fff7ff99a11111111111111111111111111177711111717111117771111111117771717111117771777177717111111111111111111111111111111aff9f7fff
fff7ff9fa11111111111111111111111111111711111717111111171111111117171717111117171717171117111111111111111111111111111111a999f7fff
fff7fccca11111111111111111111111111117711111717111111771111111117711777111117771771177117111111111111111111111111111111aeee97999
9997cccca11111111111111111111111111111711111777111111171111111117171117111117171717171117111111111111111111111111111111aeeee7fff
fffccccca11111111111111111111111111177711111171111117771111111117771777111117171777177717771111111111111111111111111111aeeeeefff
ffcccccca11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111aeeeeeeff
ffcccccca11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111aeeeeeeff
ffccccccaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaeeeeeeff
ffccccccccccccfffffffffff9fffff9fffcf9ffffff9fffffffff9fffff9fff7ff9fffff9fffffffffffffffff9efffffffff9fffff9fffffeeeeeeeeeeeeff
999ccccccccccfff9999999fffff9ffffffcffffffffffff9999999fffff9fff7f999ffff9fffffffffffffffff9e9999999999fffffffffffeeeeeeeeeeefff
fffccc7777ccc999ffffff9999999ffffffcffffffffffffffffff9999999fff79ff9fffffffffff999999999999efffffffff99fffffffffffeee7777eeefff
fffccc1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111eeeefff
fffccc11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111117eeefff
fff7cc11ccc1c111c1c1ccc111111cc1c1c11cc11cc1ccc11cc11111ccc1cc111111ccc1c1c1ccc11111ccc1ccc1cc11c1c11111c1c11cc11cc1ccc117eeefff
fff7cc11c1c1c111c1c1c1111111c111c1c1c1c1c1c11c11c11111111c11c1c111111c11c1c1c1111111c1c11c11c1c1c1c11111c1c1c1c1c1c1c1c11eef7fff
fff7ff11cc11c111c1c1cc111111ccc1ccc1c1c1c1c11c11ccc111111c11c1c111111c11ccc1cc111111ccc11c11c1c1cc111111ccc1c1c1c1c1ccc11ee97fff
fff7ff11c1c1c111c1c1c111111111c1c1c1c1c1c1c11c1111c111111c11c1c111111c11c1c1c1111111c1111c11c1c1c1c11111c1c1c1c1c1c1c1111ee97fff
99979911ccc1ccc11cc1ccc11111cc11c1c1cc11cc111c11cc111111ccc1c1c111111c11c1c1ccc11111c111ccc1c1c1c1c11111c1c1cc11cc11c1111ee97999
fff7ff1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ee97fff
fff7ff1111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ee97fff
fff7ffcccccf9f99ffffff999999991111111111111111111111111111111111111111111111111111111111111111111fffff99fffffff9999999eeeee97fff
fff7f9cccccf99ffffffff9fffff9f1111111111111111111111111111111111111111111111111111111111111111111fffff9fffffff99ffff9feeeee97fff
fff7f9cccccf99ffffffff9fffff9f1177717771777117717771111177711771111177717771111171717771771117711fffff9fffffff9fffff9feeeee97fff
fff7ffcccccffffffffff99fffff9f1171111711717171111711111117117171111111711171111171711711717171111ffff99fffffff9fffff9feeeeef7fff
fff7ffccccc99ffffffff9ffffff9f1177111711771177711711111117117171111177711771111171711711717177711ffff9ffffffff9fffff9feeeee97fff
fff7ff9fffff9ffffffff9fffff9ff1171111711717111711711111117117171111171111171111177711711717111711ff9ffff9999999fffff9fffff997fff
fff7ff9fffff9ff9999999fffff9ff1171117771717177111711111117117711111177717771111177717771717177111ff9ffffffffff9999999ffff9ff7fff
9997999fffff9f9ffffff9999999ff1111111111111111111111111111111111111111111111111111111111111111111999ffffffffff9fffff9fff9fff79ff
fff7ff99999999fffffff9fffff9ff1111111111111111111111111111111111111111111111111111111111111111111ff9ffffffffff9fffff9f99ffff7f9f
fff7ff9fff111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111119ffffff7ff9
fff7ff9fff111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111119ffffff7fff
fff7f99fff11777177717771177171711771111177711771717177711111177777117771777117711771111117777711177171711771177177711fffffff7999
fff7f9ffff11717171717171717171717111111177717171717171111111771117717171717171117111111177171771711171717171717117111fffffff79ff
fff7ffffff11777177117711717171717771111171717171717177111111771717717771777177717771111177717771777177717171717117111fffffff7fff
fff7ffffff11717171717171717177711171111171717171777171111111771117717111717111711171111177171771117171717171717117111fffffff7fff
fff7ffffff11717171717171771177717711111171717711171177711111177777117111717177117711111117777711771171717711771117111fffffff7fff
fff7ffffff11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111fffffff7fff
fff7ffffff11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111fffffff7fff
fff7fff999999fffffffffffff999999fffcfff999999fffffffff7fff9999997ffffff999799fffffffffffff99e999fffffff999999fffffffffffff997999
fff7fff9fffffffffff9ffffff9fffffffcffff9fffffffffff9fff7ff9fffff7ffffff9f7fffffffff9ffffff9ffefffffffff9fffffffffff9ffffff9f7fff
fff7fff9fffffffffff9ffffff9ffffffcfffff9fffffffffff9ffff7f9fffff7ffffff97ffffffffff9ffffff9fffeffffffff9fffffffffff9ffffff9f7fff
99979999fffffffffffffffffffffffffcfffffffffffffffff99999977fffff79999977fffffffffff99999999fffef99999999fffffffffff99999999f7fff
fff7fff9ffffffffffffffffffffffffcfffffff999999999999ffffff9779997fff77f9999999999999ffffff99999efffffff9999999999999ffffff997999
fff7fff9fffffffffffffffffffffffcffffffffff55555555f9ffffff9ff7777777fff9ffffffaaaaaaaaffff9fffffeffffff9ffffff9ffff9ffffff9f7fff
fff7fff9fffffffffffffffffffffffcffffffff9955555555f9ffffff9fffff7ffffff9999999aaaaaaaaffff9fffffeffffff9999999fffff9ffffff9f7fff
fff7ff99ffffffffffffffffffffffcfffffffffff77444477f9fffff99faa77aaaaff99ffff9f77ffff77fff99ffffffeffff99ffff9ffffff9fffff99f7fff
fff7ff9ffffffff999999ffffffffcffff999999ff7744447799fffff9ffaa77aaaaff9fffff9f77ffff77fff9ffffffffefff9fffff9fffff99fffff9ff7fff
fff7ff9ffffffff9fffffffffff9cfffff9fffffff44dddd449ffffff9aaaa777777aa9fffff9fff6666fffff9fffffffffeff9fffff9fffff9ffffff9ff7fff
fff7ff9ffffffff9fffffffffffcffffff9fffffff44dddd44f9fffff9aaaa777777aa9fffff9fff6666fffff9ffffffffffef9fffff9ffffff9fffff9ff7fff
fff7ffff99999999ffffffffffc99999999fffffff44444444ffffffff7777777777779fffff9ffffffffffff9ffffff99999e9fffff9fffff999ffff9ff7fff
fff7fffffffffff999999999cc99ffffff999999ff44444444ffffffff7777777777779999999fffffffffffffffffffffffffee99999ffff9ff9fffffff7fff
fff7fffffffffff9ffffff9cfff9ffffff44444477cccccccc77444444777777aaaaaaffffff77eeeeeeee77ffffffffffffff9fefff9fff9ffff9ffffff7fff
fff7fffffffffff999999ccffff9ffffff44444477cccccccc77444444777777aaaaaaffffff77eeeeeeee77ffffffffffffff9ffeef9f99ffffff9fffff7fff
fff7ffffffffff99ffffcffffff9fffff99fffff77cccccccc77ffffffffaa77aaaaf99fffff77eeeeeeee779ffffffffffff99ffffe99fffffffff99fff7fff
fff7fff9ffffff9ffccc9fffff99fffff9ffffff77cccccccc77ffffff99aa77aaaaf9ffffff77eeeeeeee77fffffffffffff9ffffffeeefffffffffffff7fff
fff7fff9ffffffcccfff9fffff9ffffff9ffffffffccccccccf9ffffff9fffff7fffffffffffffeeeeeeee999999fffffffffffffffffffeeefff99999997fff
fff7fff9ffcccc9fffff9ffffff9fffff9ffffffffccccccccf9ffffff9fffff7fffff9999999feeeeeeeefffff9ffffffffff9999999fffffeeeefffff97fff
9997cccccc99999fffff9fffff999ffff9ffffffffccccccccf99999999fffff7fffffffffffffeeeeeeeeffffffffffffffff9fffff9ffffffff9eeeeee7fff
fff7fff9ffffff9999999ffff9ff9fffffffffff99cccccccc99ffffff9999997fffffffffffffeeeeeeeeffffffffffffffff9fffff9ff9999999fffff97fff
fff7fff9ffffff9fffff9fff9ffff9ffffffffffff77777777f9ffffff9fffff7fffffffffffff77777777ffffffffff9999999fffff9f9ffffff99999997fff
fff7fff9ffffff9fffff9f99ffffff9fffffffff9977777777f9ffffff9fffff7fffffffffffff77777777ffffffffffffffff99999999fffffff9fffff97fff
fff7ff99fffff99fffff99fffffffff99fffffffffcc9fffccf9fffff99fffff7fffffffffffffeeffffeeffffffffffffffff9fffff9ffffffff9fffff97fff
fff7ff9ffffff9ffffff99ffffffffffffffffffffcc9fffcc99fffff9ffffff7ffffff999999feeffffeeffff999999ffffff9fffff9fffffff99fffff97fff
fff7ff9ffffffffffffffffffffff9999999ffffffcc9fffcc9ffffff9ffffff7ffffff9ffffffeefff9eeffff9ffffffffff99fffff9fffffff9ffffff97fff
fff7ff9fffffff9999999ffffffff9fffff9ffffffcc9fffccf9fffff9ffffff7ffffff9ffffffeefff9eeffff9ffffffffff9ffffff9ffffffffffff9ff7ff9
9997999fffffff9fffff9ffffffff9fffff9ffffff779fff77ffffffffffffff7fffffffffffff77fff97799999fffffffffffffffffffffffffffffffff7fff
fff7ff99ffffff9fffff9ff9999999fffff9ffff99779fff77ffffffffffffff7fffffffffffff77999977ffff999999ffffffffffffffffffffffffffff7fff
fff7ff9f9999999fffff9f9ffffff9999999ffff88889fff8888ffffffffffff7fffffffffff8888fff98888ff9fffffffffffffffffffffffffffffffff7fff
fff7ff9fffffff99999999fffffff9fffff9ffff88889f998888ffffffffffff7fffffffffff8888fff98888ff9fffffffffffffffffffffffffffffffff7fff
fff7f99fffffff9fffff9ffffffff9fffff9ffffffff99ffffffffffffffffff7ffffffffffffffffff9fffff99fffffffffffffffffffffffffffffffff7fff
fff7f9ffffffff9fffff9fffffff99fffff9ffffffff99fffffffff999999fff7fffffffff999999ff99fffff9fffffffffffff999999fffffffffffff997999
fff7fffffffff99f11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ffff9ffffff9f7fff
fff7ff99fffff9ff11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ffff9ffffff9f7fff
fff7ff9fffff9fff11771177717771777177111771777111111111177777111771717177717771111117777711177177717771777171111ffff99999999f7fff
fff7ff9fffff9ff91171717111711171117171711171111711111177111771711171717171717111117717177171111711711171717111199999ffffff997999
9997999fffff9f9f11717177117711771171717771771111111111771717717771717177717771111177717771777117117711777171111ffff9ffffff9f7fff
fff7ff99999999ff11717171117111711171711171711117111111771117711171777171717111111177171771117117117111717171111ffff9ffffff9f7fff
fff7ff9fffff9fff11777177717111777171717711777111111111177777117711777171717111111117777711771117117771717177711ffff9fffff99f7fff
fff7ff9fffff9fff11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111fff99fffff9ff7fff
fff7f99fffff9fff11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111fff9ffffff9ff7fff
fff7f9ffffff9f111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ff9fffff9ff7fff
99979999ffffff111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111fffffffffff7fff
fff7fff9999999111aaaaa111111aaa11111aaa1a111aaa1a1a1aaa1aaa11aa111111aaaaa11111111111aaaaa111111aaa1a111aaa1a1a11fffffffffff7fff
fff7fff9ffffff11aaa11aa1111111a11111a1a1a111a1a1a1a1a111a1a1a1111111aa11aaa111111111aa1a1aa11111a1a1a111a1a1a1a11fffffffffff7fff
fff7fff999999911aa111aa11111aaa11111aaa1a111aaa1aaa1aa11aa11aaa11111aa111aa111111111aaa1aaa11111aaa1a111aaa1aaa11fffffffffff7fff
fff7ff99ffff9f11aaa11aa11111a1111111a111a111a1a111a1a111a1a111a11111aa11aaa111111111aa1a1aa11111a111a111a1a111a11fffffffffff7fff
fff77777777777111aaaaa111111aaa11111a111aaa1a1a1aaa1aaa1a1a1aa1111111aaaaa11111111111aaaaa111111a111aaa1a1a1aaa11777777777777fff
ffffff9fffff9f111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ffffffffff9ffff
ffffff9fffff9f111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111ffffffffff9ffff

__map__
595a5b5c595a5b5c595a5b5c595a5b5c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
69595a5b5c6a6b6c696a6b6c696a6b6c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
59696a6b6c5a5b5c797a7b7c797a7b7c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
69797a7b7c6a6b6c595a5b5c898a8b8c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
79898a8b8c7a595a5b5c6b6c595a5b5c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
898a8b8c898a696a6b6c5a5b696a6b6c00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
696a797a595a797a7b7c6a6b79595a5b00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
797a898a696a898a8b8c7a7b89696a6b00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
898a8b8c797a7b7c8c898a8b8c797a7b00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
0003000034620306402c660296602c650306502d64028630246202061000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00080000092700a360092700a360092700a360092700a360092700a36009245000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200000c05307033000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000200001e620246302a6303062034610000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00040000243502b350303550000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300002d66028760277502874026730287202671000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
000300003735237352373523735237352373523735237335000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0009000024550285502b55030550000002b5503056030560305450000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00030000166700e3630e6500a63000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00030000180411d04122041270312c021000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
0005000026610286202563029640276402a6402664029630276302862026620276100000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
