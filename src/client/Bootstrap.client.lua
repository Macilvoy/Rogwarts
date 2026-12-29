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
local wallet,ws=group(false)
wallet.AnchorPoint=Vector2.new(1,0)
wallet.Position=UDim2.fromScale(1,0)
local panelScale
local function resize()
	ts.Scale = math.clamp(math.min(screen.AbsoluteSize.X/420,screen.AbsoluteSize.Y/480),0.6,1.15)
	bs.Scale = ts.Scale
	ws.Scale=ts.Scale
	if panelScale then panelScale.Scale=ts.Scale end
end
screen:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
resize()
local title = label(top,"",pale,73,27,136,40,16)
local balance = label(top,"",gold,214,27,132,40,16)
local units = label(top,"",cyan,343,27,115,40,16)
local hint = label(top,"Loading courtyard…",cyan,200,73,390,36,15)
local squad=label(screen,"",cyan,0,0,128,32,16)
squad.Position=UDim2.new(0,79,1,-30)
local progress = Instance.new("Frame")
progress.AnchorPoint = Vector2.new(1,0.5)
progress.Position = UDim2.new(1,-18,0.47,0)
progress.Size = UDim2.new(0,12,0.43,0)
progress.BackgroundColor3 = ink
progress.BorderSizePixel = 0
progress.Parent = screen
Instance.new("UICorner",progress)
local fill = Instance.new("Frame")
fill.BackgroundColor3 = cyan
fill.BorderSizePixel = 0
fill.AnchorPoint = Vector2.new(0,1)
fill.Position = UDim2.fromScale(0,1)
fill.Size = UDim2.fromScale(1,0)
fill.Parent = progress
Instance.new("UICorner",fill)
local percent = label(progress,"0%",pale,-10,0,54,24,14)
percent.Position = UDim2.new(0,-10,1,17)
local best = label(progress,"BEST",gold,0,0,62,19,11)
for i=1,4 do
	local marker = label(progress,"◆",rgb(225,155,255),0,0,20,20,14)
	marker.Position = UDim2.fromScale(0.5,1-i/4)
end
local toast = label(top,"",gold,200,119,390,36,16)
toast.Visible = false
local gems = label(bottom,"",rgb(218,177,255),200,-35,142,36,16)
local earned = label(wallet,"",gold,159,27,180,30,18)
local edge=earned:FindFirstChildOfClass("UIStroke")
if edge then edge.Enabled=false end
local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1,1)
shade.BackgroundColor3 = rgb(24,13,43)
shade.BackgroundTransparency = 0.38
shade.Visible = false
shade.Parent = screen
local panel = label(shade,"",pale,0,0,258,234,18)
panel.Position = UDim2.fromScale(0.5,0.5)
panel.BackgroundColor3 = rgb(50,96,182)
panel.BackgroundTransparency = 0
panel.Visible = false
panelScale = Instance.new("UIScale",panel)
local results = label(panel,"",gold,129,40,232,54,25)
local headline = label(panel,"",gold,129,110,232,75,24)
local retry = label(panel,"TRY AGAIN",pale,129,190,216,55,24,true)
retry.BackgroundColor3=rgb(69,191,55)
for _,t in ipairs({results,headline,retry}) do
	t.Font=Enum.Font.GothamBlack
	t.TextStrokeTransparency=0.22
end
retry.Activated:Connect(function()
	if panel.Visible then channel:FireServer("Retry") end
end)
local left = label(screen,"◀",cyan,0,0,76,64,28,true)
local right = label(screen,"▶",cyan,0,0,76,64,28,true)
left.Position,right.Position = UDim2.new(0,58,1,-86),UDim2.new(1,-58,1,-86)
local session = label(bottom,"SESSION ONLY  •  Progress resets on exit",gold,200,-78,338,29,13)
local run,folder,crowd,view
local track, snapshotDistance
local axis,stick,inputs = 0,0,{}
local lastChange,clock,age,serverX,displayX = 0,0,0,0,0
local fieldOfView,touchEnabled,noticeUntil
local function message(text,seconds)
	if not text:find("MAGE") then
		toast.BackgroundTransparency=0.08
		toast.TextStrokeTransparency=1
		toast.TextColor3=gold
	end
	local border=toast:FindFirstChildOfClass("UIStroke")
	if border then border.Enabled=toast.BackgroundTransparency<1 end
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
	title.Visible=not run
	units.Visible=not run
	balance.Parent=run and wallet or top
	balance.Position=UDim2.fromOffset(run and 326 or 214,27)
	balance.BackgroundColor3=run and rgb(29,112,196) or ink
	gems.BackgroundColor3=balance.BackgroundColor3
	gems.Parent=run and wallet or bottom
	gems.Position=UDim2.fromOffset(run and 325 or 200,run and 71 or -35)
	earned.Parent=wallet
	earned.Position=UDim2.fromOffset(159,27)
	earned.BackgroundTransparency=1
	earned.TextStrokeTransparency=0.1
	balance.Text = compact(coins.Value).." GOLD"
	units.Text = (run and run.count or C.Army.StartingFollowers+rank).." MAGES"
	progress.Visible = run~=nil
	squad.Visible=run~=nil and not panel.Visible
	squad.Text=units.Text
	left.Visible = run~=nil and not panel.Visible and Input.TouchEnabled
	right.Visible = left.Visible
	session.Visible = not panel.Visible and not run and player:GetAttribute("Storage")=="Session"
	hint.Visible = not run
	
	gems.Visible = true
	gems.Text = "◆  "..(player:GetAttribute("Gems") or 0).." GEMS"
	earned.Visible = run~=nil
	if not run then
		local record = player:GetAttribute("Best") or 0
		if player:GetAttribute("Storage") then hint.Text = "Enter the arch   •   Best "..record.."%   •   Upgrade at kiosks" end
	end
end

coins.Changed:Connect(hud)
level.Changed:Connect(hud)
local function updateStations()
	if run then return end
	local court = workspace:FindFirstChild("StarfallCourtyard")
	if not court then return end
	for kind,spec in pairs(C.Upgrades) do
		local part = court:FindFirstChild(kind)
		local prompt = part and part:FindFirstChild(kind.."Prompt")
		if prompt then
			local rank = player:GetAttribute(kind.."Rank") or 0
			local cost = player:GetAttribute(kind.."Cost") or Rules.cost(kind,rank)
			prompt.ObjectText = spec.name.."  •  Rank "..rank
			local tag = part:FindFirstChild("Station")
			if tag and tag:FindFirstChild("Rank") and tag:FindFirstChild("Title") then
				tag.Rank.Size = UDim2.fromScale(math.min(1,rank/spec.cap),0.08)
				local price = compact(cost)..(kind=="Army" and " gems" or " gold")
				tag.Title.Text = string.upper(spec.name).."\n"..(rank>=spec.cap and "MAX" or price)
			end
			prompt.ActionText = rank>=spec.cap and "Max rank" or "Upgrade  "..compact(cost)..(kind=="Army" and " gems" or " gold")
		end
	end
	local chest = court:FindFirstChild("Chest")
	local prompt = chest and chest:FindFirstChild("ChestPrompt")
	if prompt then
		local waitTime = (player:GetAttribute("ChestReady") or 0)-os.time()
		prompt.ActionText = waitTime>0 and string.format("%d:%02d",math.floor(waitTime/60),waitTime%60) or "Claim 100 gold"
	end
end
player.AttributeChanged:Connect(function() hud() updateStations() end)
local nextStationUpdate = 0
hud()

local function setInput()
	if panel.Visible then return end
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
		if run and not panel.Visible and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then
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


local function start(s)
	run = s
	panel.Visible = false
	earned.Text = "+0 GOLD"
	best.Text = "BEST "..s.previous.."%"
	best.Visible = s.previous>0
	best.Position = UDim2.new(0,-45,1-s.previous/100,0)
	percent.Text = "0%"
	fill.Size = UDim2.fromScale(1,0)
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
	view = View.new(folder,s.level)
	hud()
	message("Level "..s.level.."   •   "..view.title.."   •   "..(Input.TouchEnabled and "◀ / ▶" or "A / D"),1.8)
end
local function home()
	panel.Visible,shade.Visible=false,false
	GuiService.SelectedObject=nil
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
	toast.Visible = false
end
local function finish(reason,reward,kills,stage,score,record,crystals)
	if not run then return end
	if reason~="Defeat" and reason~="Clear" then home() return end
	Actions:UnbindAction("RunSteering")
	axis,stick,inputs=0,0,{}
	toast.Visible=false
	left.Visible,right.Visible=false,false
	percent.Text=score.."%"
	fill.Size=UDim2.fromScale(1,score/100)
	if reason=="Defeat" then
		crowd:update(0,displayX,0,clock,true)
		units.Text="0 MAGES"
	end
	results.Text="+"..compact(reward).." GOLD"..(crystals>0 and "   +"..crystals.." ◆" or "")
	headline.Text=(reason=="Clear" and "LEVEL CLEAR" or record and "NEW BEST!" or "DISTANCE").."\n"..score.."%"
	retry.Text=reason=="Clear" and "BACK TO CAMP" or "TRY AGAIN"
	panelScale.Scale=ts.Scale
	shade.Visible,panel.Visible=true,true
	squad.Visible=false
	if Input.GamepadEnabled then GuiService.SelectedObject=retry end
end
local function frame(distance,x,count,objects,bolts,event,notice,gain,boost,movers,paused,strike)
	if not run or panel.Visible then return end
	serverX,age = x,0
	snapshotDistance = distance
	run.paused=paused
	run.strike=strike
	if paused then run.distance=distance end
	for i=1,#movers,4 do
		local o=track[movers[i]]
		o.nextX,o.nextAt,o.windup=movers[i+1],movers[i+2],movers[i+3]
	end
	run.count,run.objects,run.shots = count,{},{}
	for i=1,#objects,2 do
		local o = track[objects[i]]
		if o.value then o.value = objects[i+1] else o.hp = objects[i+1] end
		table.insert(run.objects,o)
	end
	for i=1,#bolts,6 do
		local id,bx,z = string.unpack("<I2i2i2",bolts,i)
		table.insert(run.shots,{id=id,x=bx/100,at=run.distance-z/100})
	end
	Rules.resizeGates(run.objects)
	run.boost = boost
	earned.Text = "+"..compact(gain).." GOLD"..(boost>distance and "   •   2× DMG" or "")
	percent.Text = math.floor(100*distance/C.Progression.LevelLength).."%"
	if event~=run.event then
		if notice:find("MAGE") then
			toast.BackgroundTransparency=1
			toast.TextStrokeTransparency=0.12
			toast.TextColor3=notice:sub(1,1)=="-" and rgb(255,87,61) or gold
			message(notice,0.55)
		else
			message(notice,1.2)
		end
	elseif distance>=202 and distance<205 and not run.taught then
		run.taught=true
		message("Clear a lane to charge the gate behind it",2)
	end
	run.event = event
	units.Text = count.." MAGES"
	squad.Text=units.Text
	if distance>=770 and distance<797 and not run.warned then
		run.warned = true
		message("WARDEN   •   Dodge the red lane",1.5)
	end
end
local handlers = {Start=start,Frame=frame,End=finish,Message=message,Home=home}
channel.OnClientEvent:Connect(function(cmd,...)
	handlers[cmd](...)
end)
RunService:BindToRenderStep("StarfallCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
	if not run and os.clock()>nextStationUpdate then
		updateStations()
		nextStationUpdate = os.clock()+1
	end
	if noticeUntil and os.clock()>noticeUntil then toast.Visible = false noticeUntil = nil end
	if not run or panel.Visible then return end
	local camera = workspace.CurrentCamera
	clock = clock+dt
	local step = math.min(dt,math.max(0,0.15-age))
	age = age+dt
	local speed = run.paused and 0 or run.speed
	local target = snapshotDistance+math.min(age,0.15)*speed
	local errorZ = target-(run.distance+step*speed)
	local advance = math.max(0,step*speed+errorZ*math.min(1,dt*14))
	run.distance = math.min(C.Progression.LevelLength,run.distance+advance)
	for _,b in ipairs(run.shots) do
		b.at = b.at+step*C.Combat.ProjectileSpeed+advance
	end
	displayX = Rules.steer(displayX,axis,dt)
	if axis==0 and os.clock()-lastChange>0.18 then
		displayX = displayX+(serverX-displayX)*(1-math.exp(-12*dt))
	end
	for _,o in ipairs(run.objects) do
		if o.nextX then
			local blend=1-math.exp(-dt*19)
			o.x=o.x+(o.nextX-o.x)*blend
			o.at=o.at+(o.nextAt-o.at)*blend
		end
	end
	crowd:update(dt,displayX,run.count,clock,run.paused)
	run.aimX = displayX
	view:update(dt,run)
	local aspect = camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
	local spread=math.max(0,math.sqrt(Rules.visible(run.count))-1.42)
	local zoom=math.clamp(1.23/aspect,1,2.6)
	local back=(14.4+2.8*spread)*zoom
	run.back=(run.back or back)+(back-(run.back or back))*(1-math.exp(-dt*6))
	local pan=displayX*0.40
	camera.FieldOfView=53
	camera.CFrame=CFrame.lookAt(Vector3.new(pan,600+run.back*0.54,run.back),Vector3.new(pan,600,-run.back*0.87))
	camera.Focus = CFrame.new(pan,600,-15)
	fill.Size = UDim2.fromScale(1,run.distance/C.Progression.LevelLength)
end)
channel:FireServer("Ready")
