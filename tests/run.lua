-- From the repository root: lua tests/run.lua (Lua 5.3+)
local R = dofile("tests/loadRules.lua")
local function step(s,x)
	R.step(s,math.max(-1,math.min(1,x-s.x)),1/30)
end
local function run(s,x)
	for i=1,1200 do
		step(s,s.distance>728 and 0 or x)
		assert(s.count>=0 and s.count<=250)
		if s.result then return s end
	end
	error("stuck run")
end
local a,b = R.new(1,0,0),R.new(1,0,0)
for i=1,75 do step(a,-11) end
assert(b.distance==0 and b.objects[1].value==3 and #b.shots==0)
assert(a.objects[1].value>3 and a.objects[2].value<1)
local x = a.shots[1].x
local bolt = a.shots[1]
step(a,12)
assert(bolt.x==x)
assert(run(a,-11).result=="Clear" and a.distance==900)
assert(run(b,0).result=="Defeat" and b.coins>0)
local c = run(R.new(1,0,0),10)
assert(c.result=="Clear" and c.kills>0)
local final = c.coins
step(c,0)
assert(c.coins==final)
assert(R.new(2,1,1).damage==10 and R.new(2,1,1).count==5)
assert(R.cost("Army",0)==200 and R.cost("Damage",1)==240)
for _,n in ipairs({1,4,10,36,250}) do
	for i=1,R.visible(n) do
		local dx,z = R.slot(i,n)
		assert(math.abs(dx)<7 and z>=0 and z<12)
	end
end
local function contact(kind,value,hp)
	local s = R.new(1,0,0)
	s.objects = {{kind=kind,at=0.5,x=10,width=20,value=value,hp=hp}}
	s.cooldown=1
	step(s,0)
	return s.count
end
assert(contact("mult",0)==0 and contact("mult",1.5)==6)
assert(contact("add",-3)==1 and contact("add",5)==9)
assert(contact("stone",nil,200)==0 and contact("wood",nil,16)==3)
local s = R.new(1,0,0)
s.objects = {{kind="add",at=35,x=0,width=20,value=-2,base=-2,charge=0}}
for i=1,40 do step(s,0) end
assert(s.objects[1].value>-2)
print("Run simulation passed")
