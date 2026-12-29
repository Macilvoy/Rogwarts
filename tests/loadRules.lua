local env = setmetatable({
	script = {Parent={WaitForChild=function() return "src/shared/GameConfig.lua" end}},
	require = dofile,
}, {__index=_G})
return assert(loadfile("src/shared/RunRules.lua","t",env))()
