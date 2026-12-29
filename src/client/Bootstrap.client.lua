local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Actions = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Tween = game:GetService("TweenService")
local player = Players.LocalPlayer
local channel = Storage:WaitForChild("Runway")
local Rules = require(Storage:WaitForChild("Shared"):WaitForChild("RunRules"))
local C = require(Storage.Shared.GameConfig)
local Crowd = require(script.Parent:WaitForChild("Crowd"))
local View = require(script.Parent:WaitForChild("RunView"))
local stats = player:WaitForChild("leaderstats")
local coins,level = stats:WaitForChild("Coins"),stats:WaitForChild("Level")
local screen = Instance.new("ScreenGui")
screen.Name = "Starfall"
screen.ResetOnSpawn = false
screen.Parent = player:WaitForChild("PlayerGui")
local rgb = Color3.fromRGB
local ink, gold, cyan, pale = rgb(24,24,52),rgb(255,208,110),rgb(107,246,231),rgb(243,242,255)
local function label(parent,text,color,x,y,w,h,size,button)
	local t = Instance.new(button and "TextButton" or "TextLabel")
	t.AnchorPoint = Vector2.new(0.5,0.5)
	t.Position = UDim2.fromOffset(x,y)
	t.Size = UDim2.fromOffset(w,h)
	t.BackgroundColor3 = ink
	t.BackgroundTransparency = 0.08
	t.TextColor3 = color
	t.Text = text
	t.TextSize = size
	t.Font = Enum.Font.GothamBold
	t.BorderSizePixel = 0
	Instance.new("UICorner",t).CornerRadius = UDim.new(0,12)
	local edge = Instance.new("UIStroke",t)
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color,edge.Transparency = color,0.45
	t.Parent = parent
	return t
end

local function group(bottom)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(400,0)
	f.Position = UDim2.fromScale(0.5,bottom and 1 or 0)
	f.AnchorPoint = Vector2.new(0.5,0)
	f.BackgroundTransparency = 1
	f.Parent = screen
	return f,Instance.new("UIScale",f)
end
local top,ts = group(false)
local bottom,bs = group(true)
local function resize()
	ts.Scale = math.clamp(math.min(screen.AbsoluteSize.X/420,screen.AbsoluteSize.Y/480),0.6,1.15)
	bs.Scale = ts.Scale
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local title = label(top,"",pale,73,27,136,40,16)
local balance = label(top,"",gold,214,27,132,40,16)
local units = label(top,"",cyan,343,27,115,40,16)
local hint = label(top,"Loading courtyard…",cyan,200,73,390,36,15)
local progress = label(top,"",cyan,200,61,388,10,12)
local fill = Instance.new("Frame")
fill.BackgroundColor3 = cyan
fill.BorderSizePixel = 0
fill.Parent = progress
Instance.new("UICorner",fill)
local toast = label(top,"",gold,200,119,390,40,16)
toast.Visible = false
local shop = {}
for index,kind in ipairs({"Damage","Army"}) do
	local button = label(bottom,"",index==1 and cyan or gold,102+(index-1)*196,-53,186,68,15,true)
	button.Activated:Connect(function() channel:FireServer("Buy",kind) end)
	shop[kind] = button
end
local leave = label(bottom,"RETURN TO CAMP",pale,200,-28,166,38,14,true)
local left = label(screen,"◀",cyan,0,0,76,64,28,true)
local right = label(screen,"▶",cyan,0,0,76,64,28,true)
left.Position,right.Position = UDim2.new(0,58,1,-86),UDim2.new(1,-58,1,-86)
local session = label(bottom,"SESSION ONLY  •  Progress resets on exit",gold,200,-114,338,29,13)
local run,folder,crowd,view
local track, snapshotDistance
local axis,stick,inputs = 0,0,{}
local lastChange,clock,age,serverX,displayX = 0,0,0,0,0
local fieldOfView,touchEnabled,noticeUntil
local function message(text,seconds)
	toast.Text = text
	toast.Visible = true
	noticeUntil = os.clock()+(seconds or 1.25)
	toast.Position = UDim2.fromOffset(200,130)
	Tween:Create(toast,TweenInfo.new(0.15),{Position=UDim2.fromOffset(200,119)}):Play()
end
local function compact(v)
	if v>=1e6 then return string.format("%.1fM",v/1e6) end
	if v>=10000 then return string.format("%.1fK",v/1000) end
	return tostring(v)
end
local function hud()
	local rank = player:GetAttribute("ArmyRank") or 0
	title.Text = "LEVEL  "..level.Value
	balance.Text = compact(coins.Value).." GOLD"
	units.Text = (run and run.count or C.Army.StartingFollowers+rank).." MAGES"
	progress.Visible,leave.Visible = run~=nil,run~=nil
	left.Visible = run~=nil and Input.TouchEnabled
	right.Visible = left.Visible
	session.Visible = not run and player:GetAttribute("Storage")=="Session"
	hint.Visible = not run
	if not run and player:GetAttribute("Storage") then hint.Text = "Follow the arrows through the arch to run" end
	for kind,button in pairs(shop) do
		button.Visible = not run
		local cost = player:GetAttribute(kind.."Cost") or 0
		local n = player:GetAttribute(kind.."Rank") or 0
		local name = kind=="Army" and "STARTING ARMY" or "WAND POWER"
		button.Text = name.."  •  "..n.."\n"..(n>=50 and "MAX" or ((kind=="Army" and "+1 mage" or "+2 damage").."  ·  "..compact(cost).." gold"))
		button.BackgroundColor3 = coins.Value>=cost and rgb(47,61,91) or ink
	end
end
coins.Changed:Connect(hud)
level.Changed:Connect(hud)
player.AttributeChanged:Connect(hud)
hud()

local function setInput()
	local x = stick
	for _,dir in pairs(inputs) do x = x+dir end
	x = math.clamp(x,-1,1)
	if x~=axis and run then
		axis,lastChange = x,os.clock()
		channel:FireServer("Steer",x)
	end
end
local keys = {A=-1,Left=-1,DPadLeft=-1,D=1,Right=1,DPadRight=1}
local function steer(_,state,input)
	if Input:GetFocusedTextBox() then return Enum.ContextActionResult.Pass end
	local held = state==Enum.UserInputState.Begin or state==Enum.UserInputState.Change
	if input.KeyCode==Enum.KeyCode.Thumbstick1 then
		local x = input.Position.X
		stick = held and math.abs(x)>=0.14 and math.round(x*10)/10 or 0
	else
		inputs[input.KeyCode] = held and keys[input.KeyCode.Name] or nil
	end
	setInput()
	return Enum.ContextActionResult.Sink
end
for button,dir in pairs({[left]=-1,[right]=1}) do
	button.InputBegan:Connect(function(input)
		if run and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then
			inputs[input] = dir
			setInput()
		end
	end)
end
Input.InputEnded:Connect(function(input)
	inputs[input],inputs[input.KeyCode] = nil,nil
	if input.KeyCode==Enum.KeyCode.Thumbstick1 then stick = 0 end
	setInput()
end)
local function release()
	inputs,stick = {},0
	setInput()
end
Input.WindowFocusReleased:Connect(release)
Input.TextBoxFocused:Connect(release)
Input.GamepadDisconnected:Connect(release)
leave.Activated:Connect(function() channel:FireServer("Exit") end)

local function start(s)
	run = s
	track,snapshotDistance = s.objects,0
	age,clock,displayX,serverX,axis = 0,0,0,0,0
	local camera = workspace.CurrentCamera
	fieldOfView,touchEnabled = camera.FieldOfView,GuiService.TouchControlsEnabled
	GuiService.TouchControlsEnabled = false
	Actions:BindActionAtPriority("RunSteering",steer,false,3001,
		Enum.KeyCode.A,Enum.KeyCode.D,Enum.KeyCode.Left,Enum.KeyCode.Right,
		Enum.KeyCode.DPadLeft,Enum.KeyCode.DPadRight,Enum.KeyCode.Thumbstick1,
		Enum.KeyCode.W,Enum.KeyCode.S,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
	camera.CameraType = Enum.CameraType.Scriptable
	folder = Instance.new("Folder")
	folder.Name = "PersonalRun"
	folder.Parent = workspace
	crowd = Crowd.new(folder,player.Character)
	view = View.new(folder)
	hud()
	message(Input.TouchEnabled and "Hold ◀ or ▶  •  Shoot gates to charge them" or "A / D   •   Line up shots to charge gates",2.5)
end
local function finish(reason,reward,kills,stage)
	if not run then return end
	Actions:UnbindAction("RunSteering")
	run = nil
	release()
	crowd:destroy()
	view:destroy()
	folder:Destroy()
	local camera = workspace.CurrentCamera
	camera.FieldOfView = fieldOfView
	camera.CameraType = Enum.CameraType.Custom
	local human = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if human then camera.CameraSubject = human end
	GuiService.TouchControlsEnabled = touchEnabled
	hud()
	local result = reason=="Clear" and ("Level "..stage.." clear") or (reason=="Defeat" and "Army fallen" or "Back at camp")
	message(result.."   •   "..kills.." kills   •   +"..reward.." gold",4)
end
local function frame(distance,x,count,objects,bolts,event,notice)
	if not run then return end
	serverX,age = x,0
	snapshotDistance = distance
	run.count,run.objects,run.shots = count,{},{}
	for i=1,#objects,2 do
		local o = track[objects[i]]
		if o.value then o.value = objects[i+1] else o.hp = objects[i+1] end
		table.insert(run.objects,o)
	end
	for i=1,#bolts,3 do
		table.insert(run.shots,{id=bolts[i],x=bolts[i+1],at=bolts[i+2]+run.distance-distance})
	end
	if event~=run.event then message(notice) end
	run.event = event
	units.Text = count.." MAGES"
	if distance>=728 and distance<750 and not run.warned then
		run.warned = true
		message("WARDEN   •   Focus fire down the center",2.25)
	end
end
local handlers = {Start=start,Frame=frame,End=finish,Message=message}
channel.OnClientEvent:Connect(function(cmd,...)
	handlers[cmd](...)
end)
RunService:BindToRenderStep("StarfallCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
	if noticeUntil and os.clock()>noticeUntil then toast.Visible = false noticeUntil = nil end
	if not run then return end
	local camera = workspace.CurrentCamera
	clock = clock+dt
	local step = math.min(dt,math.max(0,0.15-age))
	age = age+dt
	local target = snapshotDistance+math.min(age,0.15)*C.Movement.ForwardSpeed
	local errorZ = target-(run.distance+step*C.Movement.ForwardSpeed)
	local advance = math.max(0,step*C.Movement.ForwardSpeed+errorZ*math.min(1,dt*14))
	run.distance = math.min(C.Progression.LevelLength,run.distance+advance)
	for _,b in ipairs(run.shots) do
		b.at = b.at+step*C.Combat.ProjectileSpeed+advance
	end
	displayX = Rules.steer(displayX,axis,dt)
	if axis==0 and os.clock()-lastChange>0.18 then
		displayX = displayX+(serverX-displayX)*(1-math.exp(-12*dt))
	end
	crowd:update(dt,displayX,run.count,clock)
	view:update(dt,run)
	local aspect = camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
	local zoom = math.clamp(0.95/aspect,1,2.3)
	local pan = displayX*0.16
	camera.FieldOfView = 60
	camera.CFrame = CFrame.lookAt(Vector3.new(pan,600+28*zoom,34*zoom),Vector3.new(pan,600,-19*zoom))
	camera.Focus = CFrame.new(pan,600,-15)
	fill.Size = UDim2.fromScale(run.distance/C.Progression.LevelLength,1)
end)
channel:FireServer("Ready")
