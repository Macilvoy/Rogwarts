-- From the repository root: lua tests/run.lua (Lua 5.3+)
local R = dofile("tests/loadRules.lua")
local function step(s,x)
	R.step(s,math.max(-1,math.min(1,x-s.x)),1/30)
end
local function run(s,x)
	for i=1,2600 do
		step(s,s.distance>300 and 0 or x)
		assert(s.count>=0 and s.count<=250)
		if s.result then return s end
	end
	error("stuck run")
end
local a,b = R.new(1,0,0),R.new(1,0,0)
for i=1,75 do step(a,-11) end
assert(b.distance==0 and b.objects[1].hp==32 and #b.shots==0)
assert(a.x<0 and #a.shots>0)
local x = a.shots[1].x
local bolt = a.shots[1]
step(a,12)
assert(bolt.x==x)
assert(run(a,-14).result=="Clear" and a.distance==900)
assert(run(b,0).result=="Defeat" and b.coins>0)
local c = run(R.new(1,1,1),-14)
assert(c.result=="Clear" and c.kills>0)
local final = c.coins
step(c,0)
assert(c.coins==final)
assert(R.new(2,1,1).damage==8 and R.new(2,1,1).count==3)
assert(R.cost("Army",0)==1 and R.cost("Damage",1)==198)
for _,n in ipairs({1,4,10,36,250}) do
	for i=1,R.visible(n) do
		local dx,z = R.slot(i,n)
		assert(math.abs(dx)<12 and z>=0 and z<12)
	end
end
local function contact(kind,value,hp)
	local s = R.new(1,0,0)
	s.objects = {{kind=kind,at=0.5,x=10,width=20,value=value,hp=hp}}
	s.cooldown=1
	step(s,0)
	return s.count
end
assert(contact("mult",0)==0 and contact("mult",1.5)==3)
assert(contact("add",-1)==1 and contact("add",5)==7)
assert(contact("stone",nil,200)==1 and contact("wood",nil,16)==1)
local s = R.new(1,0,0)
s.objects = {{kind="add",at=35,x=0,width=20,value=-2,base=-2,charge=0}}
for i=1,40 do step(s,0) end
assert(s.objects[1].value<-2)
local blocked=R.new(1,0,0)
local gate={kind="mult",at=65,x=0,width=40,value=0.75,base=0.75,charge=0}
blocked.objects={{kind="stone",at=40,x=0,width=40,hp=10000},gate}
for i=1,40 do step(blocked,0) end
assert(gate.value==0.75)
blocked.objects[1].hp=1
for i=1,30 do step(blocked,0) end
assert(gate.value>0.75)
local fast=R.new(1,0,0,5,3)
assert(fast.interval<b.interval and fast.bounty==b.bounty+9)
fast.objects={{kind="rune",at=0.1,x=0,width=10}}
step(fast,0)
assert(fast.boost>100)
for n=1,12 do
	local course=R.new(n,0,0)
	local last=0
	for i,o in ipairs(course.objects) do
		assert(o.at>=last and o.id==i)
		last=o.at
	end
end
print("Run simulation passed")

local shapes={}
for _,o in ipairs(R.new(1,0,0).objects) do
	if o.value then shapes[o.at]=(shapes[o.at] or 0)+1 end
end
assert(shapes[126]==3 and shapes[294]==1 and shapes[629]==2)
local pursuit=R.new(1,2,0)
local attacker={at=21,x=7,width=4,hp=9999,kind="goblin"}
pursuit.objects={attacker}
for _=1,41 do step(pursuit,0) end
assert(attacker.x<7 and pursuit.count==3 and not pursuit.paused)
for _,kind in ipairs({"ogre","boss"}) do
	local fight=R.new(1,8,0)
	local giant={at=33,x=0,width=12,hp=100000,kind=kind}
	fight.objects={giant}
	for _=1,92 do step(fight,0) end
	assert(fight.paused and fight.distance==0 and fight.count>0 and fight.count<10)
	local after=fight.count
	for _=1,32 do step(fight,0) end
	assert(fight.count<after and fight.distance==0 and giant.hp<100000)
	giant.hp=1
	for _=1,20 do step(fight,0) end
	assert(giant.x==0 and giant.at==33 and fight.kills==1)
	if kind=="boss" then
		assert(fight.result=="Clear" and fight.distance==900 and not fight.strike)
	else
		assert(not fight.paused and fight.distance>0 and not fight.result)
	end
end
print("Gate widths, pursuit, repeated attacks, boss stops and resume passed")

local dodge=R.new(1,0,0)
dodge.objects={{kind="boss",at=30,x=0,width=10,hp=9000}}
step(dodge,0)
for _=1,50 do step(dodge,14) end
assert(dodge.count==2 and dodge.strike.fired and math.abs(dodge.strike.x)<0.0001)
local group=R.new(1,34,0)
local side=R.exposed(0,36,20/3,20)
assert(side>0 and side<36 and R.exposed(0,2,20/3,20)==0)
group.cooldown=1
group.objects={{kind="stone",at=0.3,x=40/3,width=40/3,hp=2000}}
step(group,0)
assert(group.count==36-side)
local flanked=R.new(1,34,0)
flanked.cooldown=1
flanked.objects={{kind="guard",at=0.2,x=8,width=4,hp=999}}
step(flanked,0)
assert(flanked.count==34)
local row={}
for i,v in ipairs({-3,2,1}) do row[i]={at=30,value=v} end
R.resizeGates(row)
local width=row[2].width
assert(row[2].width>row[3].width and row[3].width>row[1].width)
row[2].value=10
R.resizeGates(row)
assert(row[2].width>width)
local edge=-20
for _,o in ipairs(row) do
	assert(math.abs(o.x-o.width/2-edge)<0.0001)
	edge=edge+o.width
end
assert(math.abs(edge-20)<0.0001)
local late=R.new(8,0,0)
local early=R.new(1,0,0)
assert(late.speed>early.speed and #late.objects>#early.objects)
assert(late.objects[#late.objects].hp>early.objects[#early.objects].hp)
local instant=R.new(1,0,0)
instant.objects={{kind="boss",at=3,x=0,width=12,hp=1}}
step(instant,0)
assert(instant.result=="Clear" and instant.kills==1 and instant.distance==900)
print("Dodging, adjacent lanes, signed gate resizing, difficulty and immediate win passed")
