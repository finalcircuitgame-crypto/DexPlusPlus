local oldgame = oldgame or game

cloneref = cloneref or function(ref)
	if not getreg then return ref end
	
	local InstanceList
	
	local a = Instance.new("Part")
	for _, c in pairs(getreg()) do
		if type(c) == "table" and #c then
			if rawget(c, "__mode") == "kvs" then
				for d, e in pairs(c) do
					if e == a then
						InstanceList = c
						break
					end
				end
			end
		end
	end
	local f = {}
	function f.invalidate(g)
		if not InstanceList then
			return
		end
		for b, c in pairs(InstanceList) do
			if c == g then
				InstanceList[b] = nil
				return g
			end
		end
	end
	return f.invalidate
end

local isFsSupported = readfile and writefile and isfile and isfolder and listfiles and delfile and delfolder

-- Main vars
local Main, Explorer, Properties, ScriptViewer, Console, SaveInstance, ModelViewer, SettingsWindow--[[, SecretServicePanel]], DefaultSettings, Notebook, Serializer, Lib local ggv = getgenv or nil
local API, RMD

-- Default Settings
DefaultSettings = (function()
	local rgb = Color3.fromRGB	
	
	return {
		Explorer = {
			_Recurse = true,
			Sorting = true,
			TeleportToOffset = Vector3.new(0,0,0),
			ClickToRename = true,
			AutoUpdateSearch = true,
			AutoUpdateMode = 0, -- 0 Default, 1 no tree update, 2 no descendant events, 3 frozen
			PartSelectionBox = true,
			GuiSelectionBox = true,
			CopyPathUseGetChildren = true
		},
		Properties = {
			_Recurse = true,
			MaxConflictCheck = 50,
			ShowDeprecated = true,
			ShowHidden = false,
			ClearOnFocus = false,
			LoadstringInput = true,
			NumberRounding = 3,
			ShowAttributes = true,
			MaxAttributes = 50,
			ScaleType = 0 -- 0 Full Name Shown, 1 Equal Halves
		},
		Theme = {
			_Recurse = true,
			Main1 = rgb(52,52,52),
			Main2 = rgb(45,45,45),
			Outline1 = rgb(33,33,33), -- Mainly frames
			Outline2 = rgb(55,55,55), -- Mainly button
			Outline3 = rgb(30,30,30), -- Mainly textbox
			TextBox = rgb(38,38,38),
			Menu = rgb(32,32,32),
			ListSelection = rgb(11,90,175),
			Button = rgb(60,60,60),
			ButtonHover = rgb(68,68,68),
			ButtonPress = rgb(40,40,40),
			Highlight = rgb(75,75,75),
			Text = rgb(255,255,255),
			PlaceholderText = rgb(100,100,100),
			Important = rgb(255,0,0),
			ExplorerIconMap = "",
			MiscIconMap = "",
			Syntax = {
				Text = rgb(204,204,204),
				Background = rgb(36,36,36),
				Selection = rgb(255,255,255),
				SelectionBack = rgb(11,90,175),
				Operator = rgb(204,204,204),
				Number = rgb(255,198,0),
				String = rgb(173,241,149),
				Comment = rgb(102,102,102),
				Keyword = rgb(248,109,124),
				Error = rgb(255,0,0),
				FindBackground = rgb(141,118,0),
				MatchingWord = rgb(85,85,85),
				BuiltIn = rgb(132,214,247),
				CurrentLine = rgb(45,50,65),
				LocalMethod = rgb(253,251,172),
				LocalProperty = rgb(97,161,241),
				Nil = rgb(255,198,0),
				Bool = rgb(255,198,0),
				Function = rgb(248,109,124),
				Local = rgb(248,109,124),
				Self = rgb(248,109,124),
				FunctionName = rgb(253,251,172),
				Bracket = rgb(204,204,204)
			},
		},
		ScriptViewer = {
			ShowMoreInfo = true;
		},
		Window = {
			TitleOnMiddle = false,
			Transparency = .2
		},
		Decompiler = {
			DecompilerFallback = "Konstant", -- Konstant, AdvancedDecompiler, Shiny, LuaExpert, Luacid
			PreferDecompilerFallback = false,
			ShinyDecompilerPort = 3000,
			EnableLuaExpertFallback = false, -- Sends script bytecode to lua.expert when enabled
			EnableLuacidFallback = false, -- Sends script bytecode to api.luacid.dev when enabled
		},
		
		RemoteBlockWriteAttribute = false, -- writes attribute to remote instance if remote is blocked/unblocked
		ClassIcon = "NewDark",
		
		-- What available icons:
		-- > Vanilla3
		-- > Old
		-- > NewDark
	}
end)()

-- Vars
local Settings = DefaultSettings or {}
local Apps = {}
local env = {}

local service = setmetatable({},{__index = function(self,name)
	local serv = cloneref(game:GetService(name))
	self[name] = serv
	return serv
end})
local plr = service.Players.LocalPlayer or service.Players.PlayerAdded:wait()

local function assignProperty(instance, property, value)
	-- Older Dex UI definitions store EnumItem.Value as a number.
	-- Convert it using the property's actual Enum type before assigning.
	if type(value) == "number" then
		local success, currentValue = pcall(function()
			return instance[property]
		end)
		if success and typeof(currentValue) == "EnumItem" then
			for _, enumItem in ipairs(currentValue.EnumType:GetEnumItems()) do
				if enumItem.Value == value then
					value = enumItem
					break
				end
			end
		end
	end

	instance[property] = value
end

local create = function(data)
	local insts = {}
	for i,v in pairs(data) do insts[v[1]] = Instance.new(v[2]) end

	for _,v in pairs(data) do
		for prop,val in pairs(v[3]) do
			if type(val) == "table" then
				insts[v[1]][prop] = insts[val[1]]
			else
				assignProperty(insts[v[1]], prop, val)
			end
		end
	end

	return insts[1]
end

local createSimple = function(class,props)
	local inst = Instance.new(class)
	for i,v in next,props do
		assignProperty(inst, i, v)
	end
	return inst
end

Main = (function()
	local Main = {}

	Main.ModuleList = {"Explorer","Properties","ScriptViewer","Console","SaveInstance","ModelViewer","SettingsWindow","RemoteBrowser"}
	Main.Elevated = false
	Main.AllowDraggableOnMobile = true
	Main.MissingEnv = {}
	Main.Version = "1.0.21"
	Main.Mouse = plr:GetMouse()
	Main.AppControls = {}
	Main.Apps = Apps
	Main.MenuApps = {}
	Main.GitName = "AZYsGithub"
	Main.RepoName = "DexPlusPlus"
	Main.GitRepoName = "finalcircuitgame-crypto/DexPlusPlus"

	Main.DisplayOrders = {
		SideWindow = 8,
		Window = 10,
		Menu = 100000,
		Core = 101000
	}
	
	Main.Plugins = {}
	
	--[[Main.LoadAdonisBypass = function()
		-- skidded off reddit :pensive:
		local getinfo = getinfo or debug.getinfo
		local DEBUG = false
		local Hooked = {}

		local Detected, Kill

		setthreadidentity(2)

		for i, v in getgc(true) do
			if typeof(v) == "table" then
				local DetectFunc = rawget(v, "Detected")
				local KillFunc = rawget(v, "Kill")

				if typeof(DetectFunc) == "function" and not Detected then
					Detected = DetectFunc

					local Old; Old = hookfunction(Detected, function(Action, Info, NoCrash)
						if Action ~= "_" then
							if DEBUG then
								warn(`Adonis AntiCheat flagged\nMethod: {Action}\nInfo: {Info}`)
							end
						end

						return true
					end)

					table.insert(Hooked, Detected)
				end

				if rawget(v, "Variables") and rawget(v, "Process") and typeof(KillFunc) == "function" and not Kill then
					Kill = KillFunc
					local Old; Old = hookfunction(Kill, function(Info)
						if DEBUG then
							warn(`Adonis AntiCheat tried to kill (fallback): {Info}`)
						end
					end)

					table.insert(Hooked, Kill)
				end
			end
		end

		local Old; Old = hookfunction(getrenv().debug.info, newcclosure(function(...)
			local LevelOrFunc, Info = ...

			if Detected and LevelOrFunc == Detected then
				if DEBUG then
					warn(`Adonis AntiCheat sanity check detected and broken`)
				end

				return coroutine.yield(coroutine.running())
			end

			return Old(...)
		end))
		-- setthreadidentity(9)
		setthreadidentity(7)
	end
	
	Main.LoadGCBypass = function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/secretisadev/Babyhamsta_Backup/refs/heads/main/Universal/Bypasses.lua", true))()
	end]]
	
	Main.GetRandomString = function()
		local output = ""
		for i = 2, 25 do
			output = output .. string.char(math.random(1,250))
		end
		
		return output
	end
	
	Main.GetSecureContainer = function()
		return
			syn and syn.protect_gui or
			gethui and gethui() or
			service.CoreGui or
			service.Players.LocalPlayer:WaitForChild("PlayerGui")
	end
	
	Main.SecureGui = function(gui)
		--warn("Secured: "..gui.Name)
		gui.Name = "_DPP_".. Main.GetRandomString()
		-- service already using cloneref
		if gethui then
			gui.Parent = gethui()
		elseif syn and syn.protect_gui then
			syn.protect_gui(gui)
			gui.Parent = service.CoreGui
		elseif protect_gui then
			protect_gui(gui)
			gui.Parent = service.CoreGui
		elseif protectgui then
			protectgui(gui)
			gui.Parent = service.CoreGui
		else
			if Main.Elevated then
				gui.Parent = service.CoreGui
			else
				gui.Parent = service.Players.LocalPlayer:WaitForChild("PlayerGui")
			end
		end
	end

	Main.GetInitDeps = function()
		return {
			Main = Main,
			Lib = Lib,
			Apps = Apps,
			Settings = Settings,

			API = API,
			RMD = RMD,
			env = env,
			service = service,
			plr = plr,
			create = create,
			createSimple = createSimple
		}
	end

	Main.Error = function(str)
		local message = "DEX ERROR: " .. tostring(str)
		if type(rconsoleprint) == "function" then
			pcall(rconsoleprint, message .. "\n")
		else
			warn(message)
		end
		error(message, 2)
	end

	Main.LoadModule = function(name)
		if Main.Elevated then -- If you don't have filesystem api then ur outta luck tbh
			local control
			local moduleStr

			if EmbeddedModules then -- Offline Modules
				local moduleLoader = EmbeddedModules[name]
				if type(moduleLoader) ~= "function" then
					error("Missing embedded module: " .. tostring(name), 2)
				end
				control = moduleLoader()

				-- TODO: Remove when open source
				if gethsfuncs then
					control = _G.moduleData
				end

				if not control then Main.Error("Missing Embedded Module: "..name) end
			else

				-- Modules are fetched from the live main branch, with GitHub Raw and
				-- jsDelivr fallback. Always try the network before using a cached copy.
				local moduleUrls = {
					"https://raw.githubusercontent.com/" .. Main.GitRepoName
						.. "/main/modules/" .. name .. ".lua",
					"https://cdn.jsdelivr.net/gh/" .. Main.GitRepoName
						.. "@main/modules/" .. name .. ".lua"
				}
				local cachePath = "dex/ModuleCache/main/" .. name .. ".lua"

				local function cacheToken()
					local ok, token = pcall(function()
						return service.HttpService:GenerateGUID(false)
					end)
					if ok and type(token) == "string" and token ~= "" then
						return token
					end
					return tostring(os.time()) .. "-" .. tostring(math.random(1, 1000000000))
				end

				local function validateModuleSource(source)
					if type(source) ~= "string" or #source < 1000 then
						return false, "Source too small or not a string"
					end

					local trimmed = source:match("^%s*(.*)$") or source
					if trimmed:sub(1, 1) == "<" then
						return false, "Received HTML instead of Luau"
					end

					if not source:find("InitDeps", 1, true)
						or not source:find("InitAfterMain", 1, true)
						or not source:find("return", 1, true) then
						return false, "Module controller markers missing"
					end

					return true
				end

				local function loadModuleSource(source)
					local valid, validationError = validateModuleSource(source)
					if not valid then
						return nil, validationError
					end
					if type(loadstring) ~= "function" then
						return nil, "loadstring is unavailable"
					end

					local chunk, compileError = loadstring(source, "@Dex++/" .. name)
					if type(chunk) ~= "function" then
						return nil, tostring(compileError or "module compilation failed")
					end

					local ok, result = pcall(chunk)
					if not ok then
						return nil, tostring(result)
					end
					if type(result) ~= "table"
						or type(result.InitDeps) ~= "function"
						or type(result.Main) ~= "function"
						or type(result.InitAfterMain) ~= "function" then
						return nil, "Module returned an invalid controller"
					end

					return result
				end

				local downloadErrors = {}
				for providerIndex, baseUrl in ipairs(moduleUrls) do
					local provider = providerIndex == 1 and "GitHub" or "jsDelivr"
					for attempt = 1, 3 do
						print(("[Dex++] %s %s attempt %d/3"):format(name, provider, attempt))

						local requestUrl = baseUrl .. "?_dexpp_nocache=" .. cacheToken()
						local requestOk, response = pcall(function()
							return oldgame:HttpGet(requestUrl, true)
						end)

						if requestOk then
							local downloadedControl, loadError = loadModuleSource(response)
							if downloadedControl then
								control = downloadedControl
								moduleStr = response
								print(("[Dex++] Loaded %s (%d bytes) from %s"):format(
									name,
									#moduleStr,
									provider
								))
								break
							end
							table.insert(downloadErrors, provider .. ": " .. tostring(loadError))
							warn("[Dex++] " .. name .. " " .. provider .. ": " .. tostring(loadError))
						else
							table.insert(downloadErrors, provider .. ": " .. tostring(response))
							warn("[Dex++] " .. name .. " " .. provider .. " HTTP error: " .. tostring(response))
						end

						if attempt < 3 then
							task.wait(attempt)
						end
					end

					if control then
						break
					end
				end

				-- A cached copy is a last-resort offline fallback, never the first choice.
				if not control and type(env.readfile) == "function" then
					local cacheOk, cachedSource = pcall(env.readfile, cachePath)
					if cacheOk then
						local cachedControl, cacheError = loadModuleSource(cachedSource)
						if cachedControl then
							control = cachedControl
							warn("[Dex++] Using cached " .. name .. " module because both providers failed.")
						else
							warn("[Dex++] Ignoring invalid cached " .. name .. " module: " .. tostring(cacheError))
						end
					end
				end

				if not control then
					error(
						"Failed to download/load module " .. name .. " from GitHub and jsDelivr: "
							.. table.concat(downloadErrors, " | "),
						2
					)
				end

				-- Cache only a source that compiled and returned a valid module controller.
				if moduleStr and type(env.writefile) == "function" then
					if type(env.makefolder) == "function" then
						pcall(env.makefolder, "dex")
						pcall(env.makefolder, "dex/ModuleCache")
						pcall(env.makefolder, "dex/ModuleCache/main")
					end
					local cacheWriteOk, cacheWriteError = pcall(env.writefile, cachePath, moduleStr)
					if not cacheWriteOk then
						warn("[Dex++] Could not cache " .. name .. " module: " .. tostring(cacheWriteError))
					end
				end
			end

			if type(control) ~= "table"
				or type(control.InitDeps) ~= "function"
				or type(control.Main) ~= "function"
				or type(control.InitAfterMain) ~= "function" then
				error("Invalid module controller for " .. tostring(name), 2)
			end

			Main.AppControls[name] = control
			control.InitDeps(Main.GetInitDeps())

			local moduleData = control.Main()
			if moduleData == nil then
				error("Module " .. tostring(name) .. " returned no app data", 2)
			end
			Apps[name] = moduleData
			return moduleData
		else
			local module = script:WaitForChild("Modules"):WaitForChild(name,2)
			if not module then Main.Error("CANNOT FIND MODULE "..name) end

			local control = require(module)
			if type(control) ~= "table"
				or type(control.InitDeps) ~= "function"
				or type(control.Main) ~= "function"
				or type(control.InitAfterMain) ~= "function" then
				error("Invalid module controller for " .. tostring(name), 2)
			end

			Main.AppControls[name] = control
			control.InitDeps(Main.GetInitDeps())

			local moduleData = control.Main()
			if moduleData == nil then
				error("Module " .. tostring(name) .. " returned no app data", 2)
			end
			Apps[name] = moduleData
			return moduleData
		end
	end
	
	Main.LoadPluginFile = function(pluginDir)
		if env.readfile then
			if isfile(pluginDir) then
				local preloadedPlugin = loadfile and loadfile(pluginDir) or loadstring(env.readfile(pluginDir))
				local loadedPlugin = preloadedPlugin()
				
				local control = loadedPlugin
				control.InitDeps(Main.GetInitDeps())

				local moduleData = control.Main()
				Apps[pluginDir] = moduleData
				Main.AppControls[pluginDir] = control
				
				moduleData.PluginData = control.PluginData
				
				return moduleData
			else
				Main.Error("CANNOT FIND FILE MODULE "..pluginDir)
			end
		end
	end

	Main.LoadModules = function(onProgress)
		local failures = {}
		local moduleCount = #Main.ModuleList
		Main.ModuleLoadTimings = {}

		local function addFailure(stage, name, reason)
			local message = ("%s %s failed: %s"):format(stage, tostring(name), tostring(reason))
			table.insert(failures, message)
			warn("[Dex++] " .. message)
		end

		local function reportProgress(stage, name, index, total)
			if type(onProgress) == "function" then
				local ok, err = pcall(onProgress, stage, name, index, total)
				if not ok then
					warn("[Dex++] Progress callback failed: " .. tostring(err))
				end
			end

			if Lib and type(Lib.FastWait) == "function" then
				Lib.FastWait()
			end
		end

		for index, name in ipairs(Main.ModuleList) do
			reportProgress("Loading", name, index, moduleCount)

			local startedAt = os.clock()
			local ok, result = pcall(Main.LoadModule, name)
			local elapsed = os.clock() - startedAt
			Main.ModuleLoadTimings[name] = elapsed

			if not ok then
				addFailure("Loading module", name, result)
			elseif elapsed >= 2 then
				warn(("[Dex++] Module %s took %.2fs to load"):format(name, elapsed))
			end
		end

		-- Init Major Apps and define them in modules.
		Explorer = Apps.Explorer
		Properties = Apps.Properties
		ScriptViewer = Apps.ScriptViewer
		Console = Apps.Console
		SaveInstance = Apps.SaveInstance
		ModelViewer = Apps.ModelViewer
		Notebook = Apps.Notebook
		SettingsWindow = Apps.SettingsWindow

		local appTable = {
			Explorer = Explorer,
			Properties = Properties,
			ScriptViewer = ScriptViewer,
			Console = Console,
			SaveInstance = SaveInstance,
			ModelViewer = ModelViewer,
			Notebook = Notebook,
			SettingsWindow = SettingsWindow,
			RemoteBrowser = Apps.RemoteBrowser
		}

		local totalLinkSteps = moduleCount + 1
		reportProgress("Linking", "Lib", 1, totalLinkSteps)

		local libControl = Main.AppControls.Lib
		if libControl and type(libControl.InitAfterMain) == "function" then
			local ok, err = pcall(libControl.InitAfterMain, appTable)
			if not ok then
				addFailure("Linking module", "Lib", err)
			end
		else
			addFailure("Linking module", "Lib", "missing InitAfterMain callback")
		end

		for index, name in ipairs(Main.ModuleList) do
			local control = Main.AppControls[name]
			if control then
				reportProgress("Linking", name, index + 1, totalLinkSteps)

				local ok, err = pcall(control.InitAfterMain, appTable)
				if not ok then
					addFailure("Linking module", name, err)
				end
			end
		end

		if #failures > 0 then
			error(
				"Dex++ startup failed while loading/linking modules:\n"
					.. table.concat(failures, "\n"),
				2
			)
		end
	end

	Main.InitEnv = function()
		setmetatable(env,{__newindex = function(self,name,func)
			if not func then Main.MissingEnv[#Main.MissingEnv+1] = name return end
			rawset(self,name,func)
		end})

		env.isonmobile = game:GetService("UserInputService").TouchEnabled
		
		env.loadstring = (pcall(loadstring,"local a = 1") and loadstring) or (game:GetService("RunService"):IsStudio() and script.Modules:FindFirstChild("Loadstring") and require(script.Modules:FindFirstChild("Loadstring")))

		-- file
		env.isfile = isfile
		env.isfolder = isfolder
		env.readfile = readfile
		env.writefile = writefile
		env.appendfile = appendfile
		env.makefolder = makefolder
		env.listfiles = listfiles
		env.loadfile = loadfile
		local function createSaveInstanceAdapter(saveFunction)
			if type(saveFunction) ~= "function" then
				error("USSI loader did not return a save function.", 2)
			end

			return function(obj, filepath, options)
				if typeof(obj) ~= "Instance" then
					error("SaveInstance expected an Instance as its first argument", 2)
				end

				local saveOptions = type(options) == "table" and table.clone(options) or {}
				if type(filepath) == "string" and filepath ~= "" then
					saveOptions.FilePath = filepath
				end

				-- The USSI engine accepts (Instance, options). Do not route through
				-- the executor's global saveinstance: its signature can differ.
				return saveFunction(obj, saveOptions)
			end
		end

		local function loadUSSIEngine()
			if type(loadstring) ~= "function" then
				error("Dex++ requires loadstring to load its USSI engine.", 2)
			end

			-- Always use the maintained Dex++ USSI fork, never the upstream repo
			-- or the executor's native saveinstance implementation.
			-- UniversalSynSaveInstance https://discord.gg/wx4ThpAsmw
			local baseUrls = {
				"https://raw.githubusercontent.com/finalcircuitgame-crypto/UniversalSynSaveInstance/main/saveinstance.luau",
				"https://cdn.jsdelivr.net/gh/finalcircuitgame-crypto/UniversalSynSaveInstance@main/saveinstance.luau",
			}
			local errors = {}

			for providerIndex, baseUrl in ipairs(baseUrls) do
				local provider = providerIndex == 1 and "GitHub Raw" or "jsDelivr"
				for attempt = 1, 3 do
					local token
					pcall(function()
						token = service.HttpService:GenerateGUID(false)
					end)
					token = token or (tostring(os.time()) .. "-" .. tostring(math.random(1, 1000000000)))

					local requestOk, source = pcall(function()
						return oldgame:HttpGet(baseUrl .. "?_dexpp_ussi=" .. token, true)
					end)

					if requestOk and type(source) == "string" and #source > 1000 then
						local trimmed = source:match("^%s*(.*)$") or source
						if trimmed:sub(1, 1) ~= "<"
							and source:find("local function synsaveinstance", 1, true)
							and source:find("return synsaveinstance", 1, true) then
							local compileOk, chunk, compileError = pcall(loadstring, source, "@Dex++/USSI")
							if compileOk and type(chunk) == "function" then
								local runOk, saveFunction = pcall(chunk)
								if runOk and type(saveFunction) == "function" then
									print(("[Dex++] Loaded USSI from %s (%d bytes)"):format(provider, #source))
									return saveFunction
								end
								table.insert(errors, provider .. " execution: " .. tostring(saveFunction))
							else
								table.insert(errors, provider .. " compile: " .. tostring(compileError or chunk))
							end
						else
							table.insert(errors, provider .. ": response was not the expected USSI source")
						end
					elseif requestOk then
						table.insert(errors, provider .. ": response was empty or incomplete")
					else
						table.insert(errors, provider .. " HTTP: " .. tostring(source))
					end

					if attempt < 3 then
						task.wait(0.4 * attempt)
					end
				end
			end

			error("Could not load Dex++'s USSI fork: " .. table.concat(errors, " | "), 2)
		end

		if game:GetService("RunService"):IsStudio() then
			env.saveinstance = function()
				error("No executor saveinstance is available in Roblox Studio.", 2)
			end
		else
			env.saveinstance = createSaveInstanceAdapter(loadUSSIEngine())
		end
		
		env.parsefile = function(name)
			return tostring(name):gsub("[*\\/:<>|\"?]+", ""):sub(1, 175)
		end

		-- debug
		env.getupvalues = debug.getupvalues or getupvalues or getupvals
		env.getconstants = debug.getconstants or getconstants or getconsts
		env.islclosure = islclosure or is_l_closure
		env.checkcaller = checkcaller
		env.getreg = getreg
		env.getgc = getgc
		
		-- hooks
		env.hookfunction = hookfunction
		env.hookmetamethod = hookmetamethod

		-- other
		env.getscriptbytecode = getscriptbytecode
		env.setfflag = setfflag
		env.protectgui = protect_gui or (syn and syn.protect_gui)
		env.gethui = gethui
		env.setclipboard = setclipboard
		env.getnilinstances = getnilinstances or get_nil_instances
		env.compareinstances = compareinstances
		env.getloadedmodules = getloadedmodules
		
		env.isViableDecompileScript = function(obj)
			if obj:IsA("ModuleScript") then
				return true
			elseif obj:IsA("LocalScript") and (obj.RunContext == Enum.RunContext.Client or obj.RunContext == Enum.RunContext.Legacy) then
				return true
			elseif obj:IsA("Script") and obj.RunContext == Enum.RunContext.Client then
				return true
			end
			return false
		end
		env.request = (syn and syn.request) or (http and http.request) or http_request or (fluxus and fluxus.request) or request
		
		-- Capture the executor implementation before Advanced Decompiler installs
		-- its own global decompile() function.
		local decompilerEnvironment
		if type(getgenv) == "function" then
			local ok, result = pcall(getgenv)
			if ok and type(result) == "table" then
				decompilerEnvironment = result
			end
		end
		if not decompilerEnvironment and type(getrenv) == "function" then
			local ok, result = pcall(getrenv)
			if ok and type(result) == "table" then
				decompilerEnvironment = result
			end
		end
		if not decompilerEnvironment and type(getfenv) == "function" then
			local ok, result = pcall(getfenv)
			if ok and type(result) == "table" then
				decompilerEnvironment = result
			end
		end
		decompilerEnvironment = decompilerEnvironment or _G

		local currentEnvironment
		if type(getfenv) == "function" then
			local ok, result = pcall(getfenv)
			if ok and type(result) == "table" then
				currentEnvironment = result
			end
		end

		local executorDecompiler = decompilerEnvironment.decompile
		if type(executorDecompiler) ~= "function" and type(decompile) == "function" then
			executorDecompiler = decompile
		end

		env.isdecompile = function()
			return type(executorDecompiler) == "function"
				or type(env.getscriptbytecode) == "function"
		end

		env.isdecompilefallback = function()
			return type(env.getscriptbytecode) == "function"
		end

		-- Decompiler providers -------------------------------------------------
		local function isDecompileFailure(result)
			if type(result) ~= "string" or result:match("^%s*$") then
				return true
			end

			local lowered = result:lower()
			local firstLine = lowered:match("^([^\r\n]*)") or lowered

			-- Treat the Advanced Decompiler/Xeno loadstring failure as a failed
			-- result, not as valid source code to display.
			if firstLine:find("advanced decompiler:", 1, true)
				or firstLine:find("invalid argument #1 to 'loadstring'", 1, true) then
				return true
			end

			-- Luacid may emit legitimate source comments such as:
			-- "-- Luacid: preserve fresh closures ..."
			-- Only classify our known Luacid error prefixes on the first line.
			local luacidErrorPrefixes = {
				"^%s*%-%-%s*luacid:%s*http%s+%d+",
				"^%s*%-%-%s*luacid:%s*bytecode",
				"^%s*%-%-%s*luacid:%s*api request",
				"^%s*%-%-%s*luacid:%s*getscriptbytecode",
				"^%s*%-%-%s*luacid:%s*disabled",
			}
			for _, pattern in ipairs(luacidErrorPrefixes) do
				if firstLine:match(pattern) then
					return true
				end
			end

			local failureMarkers = {
				"-- api request error",
				"api request failed",
				"-- konstant:",
				"-- konstant api",
				"-- shiny:",
				"-- shiny ",
				"luacid api returned an error",
				"decompiler api request failed",
				"advanced decompiler failed",
				"no response",
				"failed to load advanced decompiler",
				"error occurred while requesting konstant api",
				"error occured while requesting the api",
				"failed to get script bytecode",
				"decompile failed to grab script bytecode",
				"shiny decompiler is not active",
				"shiny decompiler request failed",
				"unsupported bytecode",
				"unsupported luau bytecode",
				"passed bytecode is too old",
				"script failed to compile",
				"invalid argument #1 to 'decompile'",
				"decompiler timed out",
				"decompiler timeout",
				"dex++ decompiler fallback chain failed",
			}

			for _, marker in ipairs(failureMarkers) do
				if lowered:find(marker, 1, true) then
					return true
				end
			end

			if lowered:match("^%s*<!doctype html") or lowered:match("^%s*<html") then
				return true
			end

			return false
		end

		-- Load Advanced Decompiler only if the fallback chain actually reaches it.
		-- This keeps remote HTTP/download/compile work out of Dex++ startup.
		local AdvancedDecompilerCache
		local advancedLoadAttempted = false
		local advancedLoadError

		local function loadAdvancedDecompiler()
			if advancedLoadAttempted then
				return AdvancedDecompilerCache, advancedLoadError
			end
			advancedLoadAttempted = true

			local advancedLoadResult
			local advancedLoadOk, loadError = pcall(function()
				local url = "https://raw.githubusercontent.com/"
					.. Main.GitName
					.. "/Advanced-Decompiler-V3/refs/heads/main/init.lua"

				local source = game:HttpGet(url, true)
				if type(source) ~= "string" or source == "" then
					error("Advanced Decompiler download returned no source")
				end
				if type(loadstring) ~= "function" then
					error("loadstring is unavailable in this environment")
				end

				local loader, compileError = loadstring(source)
				if type(loader) ~= "function" then
					error(compileError or "Advanced Decompiler did not compile")
				end

				advancedLoadResult = loader()
			end)

			-- Dex++'s Advanced Decompiler fork returns the provider function directly.
			-- Also accept compatible versions that install it into the shared environment.
			local advancedCandidate = advancedLoadResult
			if type(advancedCandidate) ~= "function" then
				advancedCandidate = decompilerEnvironment.decompile
			end
			if type(advancedCandidate) ~= "function"
				and currentEnvironment
				and currentEnvironment ~= decompilerEnvironment then
				advancedCandidate = currentEnvironment.decompile
			end

			if advancedLoadOk
				and type(advancedCandidate) == "function"
				and advancedCandidate ~= executorDecompiler then
				AdvancedDecompilerCache = advancedCandidate
			else
				advancedLoadError = advancedLoadOk
					and "Advanced Decompiler loaded but did not expose a decompile function"
					or tostring(loadError)
			end

			-- Do not let loading a fallback replace the executor's own decompile().
			decompilerEnvironment.decompile = executorDecompiler
			if currentEnvironment and currentEnvironment ~= decompilerEnvironment then
				currentEnvironment.decompile = executorDecompiler
			end

			if advancedLoadError then
				warn("[Dex++] Advanced Decompiler failed to load: " .. advancedLoadError)
			end

			return AdvancedDecompilerCache, advancedLoadError
		end

		local function AdvancedDecompilerDec(...)
			local provider, loadError = loadAdvancedDecompiler()
			if type(provider) ~= "function" then
				return "-- Advanced Decompiler: " .. tostring(loadError or "provider unavailable")
			end
			return provider(...)
		end

		-- Normalize executor HTTP responses. Executors differ in whether they use
		-- Body/body/Data and StatusCode/statusCode/Status fields.
		local function performDecompilerRequest(providerName, options)
			if type(env.request) ~= "function" then
				return nil, "executor HTTP request function is unavailable"
			end

			local requestOk, response = pcall(env.request, options)
			if not requestOk then
				return nil, "request threw: " .. tostring(response)
			end

			if type(response) == "string" then
				if response == "" then
					return nil, "request returned an empty string"
				end
				return response
			end

			if type(response) ~= "table" then
				return nil, "invalid response type: " .. typeof(response)
			end

			local statusCode = tonumber(
				response.StatusCode
				or response.statusCode
				or response.Status
				or response.status
			)
			local success = response.Success
			if success == nil then
				success = response.success
			end

			local body = response.Body
			if type(body) ~= "string" then
				body = response.body
			end
			if type(body) ~= "string" then
				body = response.Data or response.data
			end

			local metadata = ("HTTP %s, success=%s, body=%s bytes"):format(
				tostring(statusCode or "unknown"),
				tostring(success == nil and "unknown" or success),
				tostring(type(body) == "string" and #body or 0)
			)

			local statusHint
			if statusCode == 401 then
				statusHint = "unauthorized: the provider requires valid credentials or an authorized client"
			elseif statusCode == 403 then
				statusHint = "forbidden: the provider or an upstream access layer rejected this request; this does not identify the exact cause"
			elseif statusCode == 404 then
				statusHint = "not found: the endpoint or requested resource may not be available"
			elseif statusCode == 408 or statusCode == 504 then
				statusHint = "request timed out"
			elseif statusCode == 413 then
				statusHint = "payload too large: the bytecode may exceed the provider's request limit"
			elseif statusCode == 429 then
				statusHint = "rate limited: the provider is rejecting requests sent too frequently"
			elseif statusCode and statusCode >= 500 then
				statusHint = "provider-side server error"
			end

			local statusText = response.StatusMessage
				or response.statusMessage
				or response.StatusText
				or response.statusText

			if statusCode and (statusCode < 200 or statusCode >= 300) then
				local detail = type(body) == "string" and body:sub(1, 300) or "no response body"
				local explanation = statusHint and (" (" .. statusHint .. ")") or ""
				local statusDescription = type(statusText) == "string" and statusText ~= ""
					and (" [" .. statusText:sub(1, 120) .. "]") or ""
				return nil, metadata .. statusDescription .. explanation .. ": " .. detail
			end

			if success == false then
				local detail = type(body) == "string" and body:sub(1, 300) or "no response body"
				return nil, metadata .. ": " .. detail
			end

			if type(body) ~= "string" or body:match("^%s*$") then
				return nil, metadata .. " (empty response)"
			end

			-- Many HTTP services use JSON error envelopes even when the status
			-- code is 200. Successful decompiler responses are plain-text Luau.
			local firstCharacter = body:match("^%s*(.)")
			if firstCharacter == "{" then
				local decodeOk, decoded = pcall(
					service.HttpService.JSONDecode,
					service.HttpService,
					body
				)
				if decodeOk and type(decoded) == "table"
					and (decoded.error ~= nil or decoded.success == false) then
					return nil, metadata .. ": " .. tostring(decoded.error or decoded.message or "API error")
				end
			end

			return body
		end

		local function getScriptBytecode(scriptInstance)
			if type(env.getscriptbytecode) ~= "function" then
				return nil, "getscriptbytecode is unavailable"
			end

			local bytecodeOk, bytecode = pcall(env.getscriptbytecode, scriptInstance)
			if not bytecodeOk then
				return nil, "getscriptbytecode failed: " .. tostring(bytecode)
			end
			if type(bytecode) ~= "string" or #bytecode == 0 then
				return nil, "getscriptbytecode returned empty bytecode"
			end

			return bytecode
		end

		local function encodeBytecode(scriptInstance)
			local bytecode, bytecodeError = getScriptBytecode(scriptInstance)
			if not bytecode then
				return nil, bytecodeError
			end
			if type(crypt) ~= "table" or type(crypt.base64encode) ~= "function" then
				return nil, "crypt.base64encode is unavailable"
			end

			local encodeOk, encoded = pcall(crypt.base64encode, bytecode)
			if not encodeOk or type(encoded) ~= "string" or encoded == "" then
				return nil, "base64 encoding failed: " .. tostring(encoded)
			end

			return encoded
		end

		local konstant_last_call = 0

		local function KonstantDec(scriptInstance)
			local bytecode, bytecodeError = getScriptBytecode(scriptInstance)
			if not bytecode then
				return "-- Konstant: " .. bytecodeError
			end

			local elapsed = os.clock() - konstant_last_call
			if elapsed <= 0.5 then
				task.wait(0.5 - elapsed)
			end

			local body, requestError = performDecompilerRequest("Konstant", {
				Url = "http://api.plusgiant5.com/konstant/decompile",
				Body = bytecode,
				Method = "POST",
				Headers = {
					["Content-Type"] = "text/plain"
				}
			})
			konstant_last_call = os.clock()

			if not body then
				return "-- Konstant: " .. tostring(requestError)
			end
			if isDecompileFailure(body) then
				return "-- Konstant API returned an error: " .. body
			end

			return body
		end

		local function ShinyDec(scriptInstance)
			local encoded, bytecodeError = encodeBytecode(scriptInstance)
			if not encoded then
				return "-- Shiny: " .. bytecodeError
			end

			local port = tonumber(Settings.Decompiler.ShinyDecompilerPort) or 3000
			local body, requestError = performDecompilerRequest("Shiny", {
				Url = "http://127.0.0.1:" .. tostring(port) .. "/luau/decompile",
				Method = "POST",
				Headers = {
					["Content-Type"] = "text/plain"
				},
				Body = encoded
			})

			if not body then
				return "-- Shiny: " .. tostring(requestError)
			end
			if isDecompileFailure(body) then
				return "-- Shiny API returned an error: " .. body
			end

			return body
		end

		local function LuaExpertDec(scriptInstance)
			if Settings.Decompiler.EnableLuaExpertFallback ~= true then
				return "-- LuaExpert: disabled in Dex++ settings"
			end

			local encoded, bytecodeError = encodeBytecode(scriptInstance)
			if not encoded then
				return "-- LuaExpert: " .. bytecodeError
			end

			local jsonOk, requestBody = pcall(
				service.HttpService.JSONEncode,
				service.HttpService,
				{script = encoded}
			)
			if not jsonOk or type(requestBody) ~= "string" then
				return "-- LuaExpert: could not encode JSON request: " .. tostring(requestBody)
			end

			local body, requestError = performDecompilerRequest("LuaExpert", {
				Url = "https://api.lua.expert/v1/decompile",
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/json",
					["Accept"] = "text/plain"
				},
				Body = requestBody
			})

			if not body then
				return "-- LuaExpert: " .. tostring(requestError)
			end
			if isDecompileFailure(body) then
				return "-- LuaExpert API returned an error: " .. body
			end

			return body
		end



		local function LuacidDec(scriptInstance)
			if Settings.Decompiler.EnableLuacidFallback ~= true then
				return "-- Luacid: disabled in Dex++ settings"
			end

			local bytecode, bytecodeError = getScriptBytecode(scriptInstance)
			if not bytecode then
				return "-- Luacid: " .. bytecodeError
			end

			-- The unauthenticated Luacid tier accepts up to 512 KiB per request.
			if #bytecode > 512 * 1024 then
				return "-- Luacid: bytecode exceeds the keyless API limit (512 KB)"
			end

			local body, requestError = performDecompilerRequest("Luacid", {
				Url = "https://api.luacid.dev/decompile?type_annotations=useful&generated_names=readable&indent=4&interpolated_strings=true&math_constants=true&if_expressions=true&early_continue=true&early_return=true&uninline_local_functions=true&fold_single_use_temps=true&unfold_module_tables=true&keep_dead_functions=true&unicode_strings=true",
				Method = "POST",
				Headers = {
					["Content-Type"] = "application/octet-stream",
					["Accept"] = "text/plain"
				},
				Body = bytecode
			})

			if not body then
				return "-- Luacid: " .. tostring(requestError)
			end
			if isDecompileFailure(body) then
				return "-- Luacid API returned an error: " .. body
			end

			return body
		end

		local fallbackProviders = {
			Konstant = KonstantDec,
			AdvancedDecompiler = AdvancedDecompilerDec,
			Shiny = ShinyDec,
			LuaExpert = LuaExpertDec,
			Luacid = LuacidDec,
		}

		local fallbackProviderOrder = {
			"Konstant",
			"AdvancedDecompiler",
			"Shiny",
			"LuaExpert",
			"Luacid",
		}

		local function isFallbackEnabled(name)
			if name == "LuaExpert" then
				return Settings.Decompiler.EnableLuaExpertFallback == true
			elseif name == "Luacid" then
				return Settings.Decompiler.EnableLuacidFallback == true
			end
			return true
		end

		-- Remember the last fallback that returned valid source. This is scoped
		-- to the current Dex++ session and is re-validated on every script.
		local lastSuccessfulFallbackProvider

		local function getFallbackOrder()
			local order = {}
			local preferred = Settings.Decompiler.DecompilerFallback
			local remembered = lastSuccessfulFallbackProvider

			-- The user-selected provider always gets first try. A provider that
			-- worked earlier in this session is only a secondary fallback; it
			-- must never override the current preference.
			if preferred and fallbackProviders[preferred] and isFallbackEnabled(preferred) then
				table.insert(order, preferred)
			end

			if remembered ~= preferred
				and remembered
				and fallbackProviders[remembered]
				and isFallbackEnabled(remembered) then
				table.insert(order, remembered)
			end

			for _, name in ipairs(fallbackProviderOrder) do
				if name ~= preferred
					and name ~= remembered
					and isFallbackEnabled(name) then
					table.insert(order, name)
				end
			end

			return order
		end

		local function formatProviderError(reason)
			return tostring(reason or "provider returned no source")
				:gsub("[%c]+", " ")
				:sub(1, 500)
		end

		env.decompile = function(...)
			local arguments = table.pack(...)
			local failures = {}

			local function recordFailure(providerName, reason)
				local message = formatProviderError(reason)
				table.insert(failures, "-- " .. providerName .. ": " .. message)
				warn("[Dex++] " .. providerName .. " decompilation failed: " .. message)
			end

			local function tryExecutor()
				if type(executorDecompiler) ~= "function" then
					return false
				end

				local ok, result = pcall(
					executorDecompiler,
					table.unpack(arguments, 1, arguments.n)
				)

				if ok and not isDecompileFailure(result) then
					return true, result
				end

				recordFailure(
					"Executor decompiler",
					ok and result or result
				)
				return false
			end

			local function tryFallbacks()
				if type(env.getscriptbytecode) ~= "function" then
					recordFailure("Fallback providers", "getscriptbytecode is unavailable")
					return false
				end

				local preferred = Settings.Decompiler.DecompilerFallback
				if preferred and fallbackProviders[preferred] and not isFallbackEnabled(preferred) then
					local reason = preferred == "Luacid"
						and "preferred provider is disabled; enable Luacid in Dex++ settings to upload bytecode to the service"
						or "preferred provider is disabled in Dex++ settings"
					recordFailure(preferred, reason)
				end

				for _, providerName in ipairs(getFallbackOrder()) do
					local provider = fallbackProviders[providerName]
					if type(provider) ~= "function" then
						recordFailure(providerName, "provider did not load")
						continue
					end

					local ok, result = pcall(
						provider,
						table.unpack(arguments, 1, arguments.n)
					)

					if ok and not isDecompileFailure(result) then
						lastSuccessfulFallbackProvider = providerName
						warn("[Dex++] Decompilation succeeded with " .. providerName)
						return true, result
					end

					recordFailure(providerName, ok and result or result)
				end

				return false
			end

			if Settings.Decompiler.PreferDecompilerFallback ~= true then
				local ok, result = tryExecutor()
				if ok then
					return result
				end
			end

			local fallbackOk, fallbackResult = tryFallbacks()
			if fallbackOk then
				return fallbackResult
			end

			if Settings.Decompiler.PreferDecompilerFallback == true then
				local ok, result = tryExecutor()
				if ok then
					return result
				end
			end

			if #failures == 0 then
				table.insert(failures, "-- No supported decompiler was detected.")
			end

			return "-- Dex++ decompiler fallback chain failed.\n"
				.. table.concat(failures, "\n")
		end

		--[[if Main.Elevated then
			getgenv().decompile = env.decompile
		end]]
		

		if identifyexecutor then
			Main.Executor = identifyexecutor()
		end

		Main.GuiHolder = Main.Elevated and service.CoreGui or plr:FindFirstChildOfClass("PlayerGui")

		setmetatable(env,nil)
	end

	Main.IncompatibleTest = function()
		--[[local function incompatibleMessage(reason, tolerated)
			local msg = Instance.new("ScreenGui")
			msg.IgnoreGuiInset = true
			local t = Instance.new("TextLabel",msg)
			t.BackgroundColor3 = Color3.fromRGB(50,50,50)
			t.Position = UDim2.new(0,0,0,0)
			t.Size = UDim2.new(1,0,1,0)
			t.TextColor3 = Color3.new(1,1,1)
			t.TextWrapped = true
			t.TextScaled = true
			t.Text = "\n\n\n\n\n\n\n\nHello Skidsploit user,\nZinnia, Chillz and the Secret Service does not approve of Dex being used on your skidsploit.\nPlease consider getting something better.\n\nIncompatible Reason: "..reason.."\n\n\n\n\n\n\n\n"
			
			-- This sound wont work!!!
			local sound = Instance.new("Sound",msg)
			sound.SoundId = "rbxassetid://175964948"
			sound.Volume = 1
			sound.Looped = true
			sound.Playing = true
			
			if not tolerated then
				Lib.ShowGui(msg)
				
				if os and os.execute then pcall(os.execute,'explorer "https://weao.xyz"') end
				if pcall(game.GetService, game,"MessageBusService") and game:GetService("MessageBusService").Publish then pcall(game:GetService("MessageBusService").Publish, game:GetService("MessageBusService"), game:GetService("MessageBusService"):GetMessageId("Linking", "openURLRequest"), {url = 'explorer "https://weao.xyz"'}) end
			else
				warn(msg)
			end			
		end
		
																																													local yummy, evilList = "\105\100\101\110\116\105\102\121\101\120\101\99\117\116\111\114", { "\120\101\110\111", "\115\111\108\97\114\97", "\119\97\118\101" }
																																													if ggv and ggv()[yummy] then local wow = ggv()[yummy] if table.find(evilList, string.lower(wow)) then incompatibleMessage("\83\72\73\84\84\89\32\69\88\69\67\85\84\79\82") end end
																																													
		local t = {}
		t[1] = t
		local x = unpack(t) or incompatibleMessage("WRAPPER FAILED TO CYCLIC #1")
		if x[1] ~= t then incompatibleMessage("WRAPPER FAILED TO CYCLIC #2") end
		
		if game ~= workspace.Parent then
			incompatibleMessage("WRAPPER NO CACHE (game ≠ workspace.Parent)", true)
			game = workspace.Parent
		end
		
		if Main.Elevated and not loadstring("for i = 1,1 do continue end") then incompatibleMessage("CAN'T CONTINUE OR NO LOADSTRING")end
		
		local obj = newproxy(true)
		local mt = getmetatable(obj)
		mt.__index = function() incompatibleMessage("CAN'T NAMECALL (__index triggered instead of __namecall)") end
		mt.__namecall = function() end
		obj:No()
		
		local fEnv = setmetatable({zin = 5},{__index = getfenv()})
		local caller = function(f) f() end
		setfenv(caller,fEnv)
		caller(function() if not getfenv(2).zin then incompatibleMessage("RERU WILL BE FILING A LAWSUIT AGAINST YOU SOON") end end)
		
		local second = false
		coroutine.wrap(function() local start = tick() wait(5) if tick() - start < 0.1 or not second then incompatibleMessage("SKIDDED YIELDING") end end)()
		second = true]]
	end
	
	local function serialize(val)
		if typeof(val) == "Color3" then
			local serializedColor = {}
			serializedColor.R = val.R
			serializedColor.G = val.G
			serializedColor.B = val.B
			return serializedColor
		else
			return val
		end
	end
	
	local function deserialize(val)
		if typeof(val) == "table" then
			if val.R and val.G and val.B then
				return Color3.new(val.R, val.G, val.B)
			else
				return val
			end
		else
			return val
		end
	end
	
	Main.ExportSettings = function()
		local rawData = Settings or DefaultSettings

		local function recur(tbl)
			local newTbl = {}
			for i, v in pairs(tbl) do
				if typeof(v) == "table" then
					newTbl[i] = recur(v)
				else
					newTbl[i] = serialize(v)
				end
			end
			return newTbl
		end

		-- serialize color3 sebelum encode
		local serializedData = recur(rawData)

		local s, json = pcall(service.HttpService.JSONEncode, service.HttpService, serializedData)
		if s and json then
			return json
		end
	end


	--warn(Main.ExportSettings())

	Main.LoadSettings = function()
		local settingsPath = "DexPlusPlusSettings.json"
		local fileExists = false

		if type(env.isfile) == "function" then
			local existsOk, exists = pcall(env.isfile, settingsPath)
			fileExists = existsOk and exists == true
		end

		local readOk, data = pcall(env.readfile or error, settingsPath)
		if readOk and type(data) == "string" then
			fileExists = true
		end

		if not readOk or type(data) ~= "string" or data == "" then
			Main.ResetSettings()
			return false, fileExists
		end

		local decodeOk, decoded = pcall(
			service.HttpService.JSONDecode,
			service.HttpService,
			data
		)
		if not decodeOk or type(decoded) ~= "table" then
			warn("[Dex++] Settings file could not be decoded; using defaults.")
			Main.ResetSettings()
			return false, true
		end

		local function deserializeTree(tbl)
			local newTbl = {}
			for key, value in pairs(tbl) do
				if typeof(value) == "table" then
					newTbl[key] = deserialize(deserializeTree(value))
				else
					newTbl[key] = deserialize(value)
				end
			end
			return newTbl
		end

		local savedSettings = deserializeTree(decoded)
		Main.ResetSettings()

		-- Merge saved values into the current defaults instead of replacing whole
		-- sections. This keeps newly-added settings initialized after an update.
		local function mergeSettings(target, saved)
			for key, value in pairs(saved) do
				if type(value) == "table" and type(target[key]) == "table" then
					mergeSettings(target[key], value)
				else
					target[key] = value
				end
			end
		end

		mergeSettings(Settings, savedSettings)
		return true, true
	end

	Main.ResetSettings = function()
		local function recur(t,res)
			for set,val in pairs(t) do
				if type(val) == "table" and val._Recurse then
					if type(res[set]) ~= "table" then
						res[set] = {}
					end
					recur(val,res[set])
				else
					res[set] = val
				end
			end
			return res
		end
		recur(DefaultSettings,Settings)
	end

	Main.FetchAPI = function(callbackiflong, callbackiftoolong, XD)
		local downloaded = false
		local api,rawAPI
		if Main.Elevated then
			if Main.LocalDepsUpToDate() then
				local localAPI = Lib.ReadFile("dex/rbx_api.dat")
				if localAPI then 
					rawAPI = localAPI
				else
					Main.DepsVersionData[1] = ""
				end
			end
			task.spawn(function()
				task.wait(10)
				if not downloaded and callbackiflong then callbackiflong() end

				task.wait(20) -- 30
				if not downloaded and callbackiftoolong then callbackiftoolong() end

				task.wait(30) -- 60
				if not downloaded and XD then XD() end
			end)
			-- lmfao async makes it work to load big file
			rawAPI = rawAPI or game:HttpGet("http://setup.roblox.com/"..Main.RobloxVersion.."-API-Dump.json")
		else
			if script:FindFirstChild("API") then
				rawAPI = require(script.API)
			else
				error("NO API EXISTS")
			end
		end
		downloaded = true
		
		Main.RawAPI = rawAPI
		api = service.HttpService:JSONDecode(rawAPI)

		local classes,enums = {},{}
		local categoryOrder,seenCategories = {},{}

		local function insertAbove(t,item,aboveItem)
			local findPos = table.find(t,item)
			if not findPos then return end
			table.remove(t,findPos)

			local pos = table.find(t,aboveItem)
			if not pos then return end
			table.insert(t,pos,item)
		end

		local apiClassCount, apiMemberCount = 0, 0
		for _,class in pairs(api.Classes) do
			local newClass = {}
			newClass.Name = class.Name
			newClass.Superclass = class.Superclass
			newClass.Properties = {}
			newClass.Functions = {}
			newClass.Events = {}
			newClass.Callbacks = {}
			newClass.Tags = {}

			if class.Tags then for c,tag in pairs(class.Tags) do newClass.Tags[tag] = true end end
			for __,member in pairs(class.Members) do
				apiMemberCount += 1
				if apiMemberCount % 500 == 0 then
					task.wait()
				end
				local newMember = {}
				newMember.Name = member.Name
				newMember.Class = class.Name
				newMember.Security = member.Security
				newMember.Tags ={}
				if member.Tags then for c,tag in pairs(member.Tags) do newMember.Tags[tag] = true end end

				local mType = member.MemberType
				if mType == "Property" then
					local propCategory = member.Category or "Other"
					propCategory = propCategory:match("^%s*(.-)%s*$")
					if not seenCategories[propCategory] then
						categoryOrder[#categoryOrder+1] = propCategory
						seenCategories[propCategory] = true
					end
					newMember.ValueType = member.ValueType
					newMember.Category = propCategory
					newMember.Serialization = member.Serialization
					table.insert(newClass.Properties,newMember)
				elseif mType == "Function" then
					newMember.Parameters = {}
					newMember.ReturnType = member.ReturnType.Name
					for c,param in pairs(member.Parameters) do
						table.insert(newMember.Parameters,{Name = param.Name, Type = param.Type.Name})
					end
					table.insert(newClass.Functions,newMember)
				elseif mType == "Event" then
					newMember.Parameters = {}
					for c,param in pairs(member.Parameters) do
						table.insert(newMember.Parameters,{Name = param.Name, Type = param.Type.Name})
					end
					table.insert(newClass.Events,newMember)
				end
			end

			classes[class.Name] = newClass
			apiClassCount += 1
			if apiClassCount % 20 == 0 then
				task.wait()
			end
		end
		api.Classes = nil

		local linkedClassCount = 0
		for _,class in pairs(classes) do
			class.Superclass = classes[class.Superclass]
			linkedClassCount += 1
			if linkedClassCount % 100 == 0 then
				task.wait()
			end
		end

		local enumCount = 0
		for _,enum in pairs(api.Enums) do
			local newEnum = {}
			newEnum.Name = enum.Name
			newEnum.Items = {}
			newEnum.Tags = {}

			if enum.Tags then for c,tag in pairs(enum.Tags) do newEnum.Tags[tag] = true end end
			for __,item in pairs(enum.Items) do
				local newItem = {}
				newItem.Name = item.Name
				newItem.Value = item.Value
				table.insert(newEnum.Items,newItem)
			end

			enums[enum.Name] = newEnum
			enumCount += 1
			if enumCount % 50 == 0 then
				task.wait()
			end
		end

		-- The transformed class/enum tables are now sufficient; release the
		-- decoded source tables before parsing ReflectionMetadata.
		api.Enums = nil
		api = nil

		local function getMember(class,member)
			if not classes[class] or not classes[class][member] then return end
			local result = {}

			local currentClass = classes[class]
			while currentClass do
				for _,entry in pairs(currentClass[member]) do
					result[#result+1] = entry
				end
				currentClass = currentClass.Superclass
			end

			table.sort(result,function(a,b) return a.Name < b.Name end)
			return result
		end

		insertAbove(categoryOrder,"Behavior","Tuning")
		insertAbove(categoryOrder,"Appearance","Data")
		insertAbove(categoryOrder,"Attachments","Axes")
		insertAbove(categoryOrder,"Cylinder","Slider")
		insertAbove(categoryOrder,"Localization","Jump Settings")
		insertAbove(categoryOrder,"Surface","Motion")
		insertAbove(categoryOrder,"Surface Inputs","Surface")
		insertAbove(categoryOrder,"Part","Surface Inputs")
		insertAbove(categoryOrder,"Assembly","Surface Inputs")
		insertAbove(categoryOrder,"Character","Controls")
		categoryOrder[#categoryOrder+1] = "Unscriptable"
		categoryOrder[#categoryOrder+1] = "Attributes"

		local categoryOrderMap = {}
		for i = 1,#categoryOrder do
			categoryOrderMap[categoryOrder[i]] = i
		end

		return {
			Classes = classes,
			Enums = enums,
			CategoryOrder = categoryOrderMap,
			GetMember = getMember
		}
	end

	Main.FetchRMD = function()
		local rawXML
		if Main.Elevated then
			if Main.LocalDepsUpToDate() then
				local localRMD = Lib.ReadFile("dex/rbx_rmd.dat")
				if localRMD then 
					rawXML = localRMD
				else
					Main.DepsVersionData[1] = ""
				end
			end
			rawXML = rawXML or game:HttpGet("https://raw.githubusercontent.com/CloneTrooper1019/Roblox-Client-Tracker/roblox/ReflectionMetadata.xml")
		else
			if script:FindFirstChild("RMD") then
				rawXML = require(script.RMD)
			else
				error("NO RMD EXISTS")
			end
		end
		Main.RawRMD = rawXML
		local parsed = Lib.ParseXML(rawXML)
		local classList = parsed.children[1].children[1].children
		local enumList = parsed.children[1].children[2].children
		local propertyOrders = {}

		local classes,enums = {},{}
		local rmdClassCount, rmdMemberCount = 0, 0
		for _,class in pairs(classList) do
			local className = ""
			for _,child in pairs(class.children) do
				if child.tag == "Properties" then
					local data = {Properties = {}, Functions = {}}
					local props = child.children
					for _,prop in pairs(props) do
						local name = prop.attrs.name
						name = name:sub(1,1):upper()..name:sub(2)
						data[name] = prop.children[1].text
					end
					className = data.Name
					classes[className] = data
				elseif child.attrs.class == "ReflectionMetadataProperties" then
					local members = child.children
					for _,member in pairs(members) do
						rmdMemberCount += 1
						if rmdMemberCount % 400 == 0 then
							task.wait()
						end
						if member.attrs.class == "ReflectionMetadataMember" then
							local data = {}
							if member.children[1].tag == "Properties" then
								local props = member.children[1].children
								for _,prop in pairs(props) do
									if prop.attrs then
										local name = prop.attrs.name
										name = name:sub(1,1):upper()..name:sub(2)
										data[name] = prop.children[1].text
									end
								end
								if data.PropertyOrder then
									local orders = propertyOrders[className]
									if not orders then orders = {} propertyOrders[className] = orders end
									orders[data.Name] = tonumber(data.PropertyOrder)
								end
								classes[className].Properties[data.Name] = data
							end
						end
					end
				elseif child.attrs.class == "ReflectionMetadataFunctions" then
					local members = child.children
					for _,member in pairs(members) do
						rmdMemberCount += 1
						if rmdMemberCount % 400 == 0 then
							task.wait()
						end
						if member.attrs.class == "ReflectionMetadataMember" then
							local data = {}
							if member.children[1].tag == "Properties" then
								local props = member.children[1].children
								for _,prop in pairs(props) do
									if prop.attrs then
										local name = prop.attrs.name
										name = name:sub(1,1):upper()..name:sub(2)
										data[name] = prop.children[1].text
									end
								end
								classes[className].Functions[data.Name] = data
							end
						end
					end
				end
			end
			rmdClassCount += 1
			if rmdClassCount % 20 == 0 then
				task.wait()
			end
		end

		local rmdEnumCount, rmdEnumItemCount = 0, 0
		for _,enum in pairs(enumList) do
			local enumName = ""
			for _,child in pairs(enum.children) do
				if child.tag == "Properties" then
					local data = {Items = {}}
					local props = child.children
					for _,prop in pairs(props) do
						local name = prop.attrs.name
						name = name:sub(1,1):upper()..name:sub(2)
						data[name] = prop.children[1].text
					end
					enumName = data.Name
					enums[enumName] = data
				elseif child.attrs.class == "ReflectionMetadataEnumItem" then
					rmdEnumItemCount += 1
					if rmdEnumItemCount % 400 == 0 then
						task.wait()
					end
					local data = {}
					if child.children[1].tag == "Properties" then
						local props = child.children[1].children
						for _,prop in pairs(props) do
							local name = prop.attrs.name
							name = name:sub(1,1):upper()..name:sub(2)
							data[name] = prop.children[1].text
						end
						enums[enumName].Items[data.Name] = data
					end
				end
			end
			rmdEnumCount += 1
			if rmdEnumCount % 30 == 0 then
				task.wait()
			end
		end

		-- Drop the XML DOM and source references after building the compact
		-- metadata tables. Keeping both representations needlessly multiplies
		-- peak memory during startup in already memory-heavy places.
		parsed = nil
		classList = nil
		enumList = nil

		return {Classes = classes, Enums = enums, PropertyOrders = propertyOrders}
	end

	Main.ShowGui = Main.SecureGui

	Main.CreateIntro = function(initStatus) -- TODO: Must theme and show errors
		local gui = create({
			{1,"ScreenGui",{Name="Intro",}},
			{2,"Frame",{Active=true,BackgroundColor3=Color3.new(0.20392157137394,0.20392157137394,0.20392157137394),BorderSizePixel=0,Name="Main",Parent={1},Position=UDim2.new(0.5,-175,0.5,-100),Size=UDim2.new(0,350,0,200),}},
			{3,"Frame",{BackgroundColor3=Color3.new(0.17647059261799,0.17647059261799,0.17647059261799),BorderSizePixel=0,ClipsDescendants=true,Name="Holder",Parent={2},Size=UDim2.new(1,0,1,0),}},
			{4,"UIGradient",{Parent={3},Rotation=30,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1,0),NumberSequenceKeypoint.new(1,1,0),}),}},
			{5,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=4,Name="Title",Parent={3},Position=UDim2.new(0,-190,0,15),Size=UDim2.new(0,100,0,50),Text="Dex++",TextColor3=Color3.new(1,1,1),TextSize=50,TextTransparency=1,}},
			{6,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="Desc",Parent={3},Position=UDim2.new(0,-230,0,60),Size=UDim2.new(0,180,0,25),Text="Ultimate Debugging Suite",TextColor3=Color3.new(1,1,1),TextSize=18,TextTransparency=1,}},
			{7,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="StatusText",Parent={3},Position=UDim2.new(0,20,0,110),Size=UDim2.new(0,180,0,25),Text="Fetching API",TextColor3=Color3.new(1,1,1),TextSize=14,TextTransparency=1,}},
			{8,"Frame",{BackgroundColor3=Color3.new(0.20392157137394,0.20392157137394,0.20392157137394),BorderSizePixel=0,Name="ProgressBar",Parent={3},Position=UDim2.new(0,110,0,145),Size=UDim2.new(0,0,0,4),}},
			{9,"Frame",{BackgroundColor3=Color3.new(0.2392156869173,0.56078433990479,0.86274510622025),BorderSizePixel=0,Name="Bar",Parent={8},Size=UDim2.new(0,0,1,0),}},
			{10,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image="rbxassetid://2764171053",ImageColor3=Color3.new(0.17647059261799,0.17647059261799,0.17647059261799),Parent={8},ScaleType=1,Size=UDim2.new(1,0,1,0),SliceCenter=Rect.new(2,2,254,254),}},
			{11,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="Creator",Parent={2},Position=UDim2.new(1,-110,1,-20),Size=UDim2.new(0,105,0,20),Text="Developed by MasterDevelopments.",TextColor3=Color3.new(1,1,1),TextSize=14,TextXAlignment=1,}},
			{12,"UIGradient",{Parent={11},Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1,0),NumberSequenceKeypoint.new(1,1,0),}),}},
			{13,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="Version",Parent={2},Position=UDim2.new(1,-110,1,-35),Size=UDim2.new(0,105,0,20),Text=Main.Version,TextColor3=Color3.new(1,1,1),TextSize=14,TextXAlignment=1,}},
			{14,"UIGradient",{Parent={13},Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1,0),NumberSequenceKeypoint.new(1,1,0),}),}},
			{15,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,BorderSizePixel=0,Image="rbxassetid://1427967925",Name="Outlines",Parent={2},Position=UDim2.new(0,-5,0,-5),ScaleType=1,Size=UDim2.new(1,10,1,10),SliceCenter=Rect.new(6,6,25,25),TileSize=UDim2.new(0,20,0,20),}},
			{16,"UIGradient",{Parent={15},Rotation=-30,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1,0),NumberSequenceKeypoint.new(1,1,0),}),}},
			{17,"UIGradient",{Parent={2},Rotation=-30,Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1,0),NumberSequenceKeypoint.new(1,1,0),}),}},
			{18,"UIDragDetector", {Parent={2}}}
		})
		Main.ShowGui(gui)
		local backGradient = gui.Main.UIGradient
		local outlinesGradient = gui.Main.Outlines.UIGradient
		local holderGradient = gui.Main.Holder.UIGradient
		local titleText = gui.Main.Holder.Title
		local descText = gui.Main.Holder.Desc
		local versionText = gui.Main.Version
		local versionGradient = versionText.UIGradient
		local creatorText = gui.Main.Creator
		local creatorGradient = creatorText.UIGradient
		local statusText = gui.Main.Holder.StatusText
		local progressBar = gui.Main.Holder.ProgressBar
		local tweenS = service.TweenService

		local renderStepped = service.RunService.RenderStepped
		local signalWait = renderStepped.wait
		local fastwait = function(s)
			if not s then return signalWait(renderStepped) end
			local start = tick()
			while tick() - start < s do signalWait(renderStepped) end
		end

		statusText.Text = initStatus

		local function tweenNumber(n,ti,func)
			local tweenVal = Instance.new("IntValue")
			tweenVal.Value = 0
			tweenVal.Changed:Connect(func)
			local tween = tweenS:Create(tweenVal,ti,{Value = n})
			tween:Play()
			tween.Completed:Connect(function()
				tweenVal:Destroy()
			end)
		end

		local ti = TweenInfo.new(0.4,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)
		tweenNumber(100,ti,function(val)
			val = val/200
			local start = NumberSequenceKeypoint.new(0,0)
			local a1 = NumberSequenceKeypoint.new(val,0)
			local a2 = NumberSequenceKeypoint.new(math.min(0.5,val+math.min(0.05,val)),1)
			if a1.Time == a2.Time then a2 = a1 end
			local b1 = NumberSequenceKeypoint.new(1-val,0)
			local b2 = NumberSequenceKeypoint.new(math.max(0.5,1-val-math.min(0.05,val)),1)
			if b1.Time == b2.Time then b2 = b1 end
			local goal = NumberSequenceKeypoint.new(1,0)
			backGradient.Transparency = NumberSequence.new({start,a1,a2,b2,b1,goal})
			outlinesGradient.Transparency = NumberSequence.new({start,a1,a2,b2,b1,goal})
		end)

		fastwait(0.4)

		tweenNumber(100,ti,function(val)
			val = val/166.66
			local start = NumberSequenceKeypoint.new(0,0)
			local a1 = NumberSequenceKeypoint.new(val,0)
			local a2 = NumberSequenceKeypoint.new(val+0.01,1)
			local goal = NumberSequenceKeypoint.new(1,1)
			holderGradient.Transparency = NumberSequence.new({start,a1,a2,goal})
		end)

		tweenS:Create(titleText,ti,{Position = UDim2.new(0,60,0,15), TextTransparency = 0}):Play()
		tweenS:Create(descText,ti,{Position = UDim2.new(0,20,0,60), TextTransparency = 0}):Play()

		local function rightTextTransparency(obj)
			tweenNumber(100,ti,function(val)
				val = val/100
				local a1 = NumberSequenceKeypoint.new(1-val,0)
				local a2 = NumberSequenceKeypoint.new(math.max(0,1-val-0.01),1)
				if a1.Time == a2.Time then a2 = a1 end
				local start = NumberSequenceKeypoint.new(0,a1 == a2 and 0 or 1)
				local goal = NumberSequenceKeypoint.new(1,0)
				obj.Transparency = NumberSequence.new({start,a2,a1,goal})
			end)
		end
		rightTextTransparency(versionGradient)
		rightTextTransparency(creatorGradient)

		fastwait(0.9)

		local progressTI = TweenInfo.new(0.25,Enum.EasingStyle.Quad,Enum.EasingDirection.Out)

		tweenS:Create(statusText,progressTI,{Position = UDim2.new(0,20,0,120), TextTransparency = 0}):Play()
		tweenS:Create(progressBar,progressTI,{Position = UDim2.new(0,60,0,145), Size = UDim2.new(0,100,0,4)}):Play()

		fastwait(0.25)

		local function setProgress(text,n)
			statusText.Text = text
			tweenS:Create(progressBar.Bar,progressTI,{Size = UDim2.new(n,0,1,0)}):Play()
		end

		local function close()
			tweenS:Create(titleText,progressTI,{TextTransparency = 1}):Play()
			tweenS:Create(descText,progressTI,{TextTransparency = 1}):Play()
			tweenS:Create(versionText,progressTI,{TextTransparency = 1}):Play()
			tweenS:Create(creatorText,progressTI,{TextTransparency = 1}):Play()
			tweenS:Create(statusText,progressTI,{TextTransparency = 1}):Play()
			tweenS:Create(progressBar,progressTI,{BackgroundTransparency = 1}):Play()
			tweenS:Create(progressBar.Bar,progressTI,{BackgroundTransparency = 1}):Play()
			tweenS:Create(progressBar.ImageLabel,progressTI,{ImageTransparency = 1}):Play()

			tweenNumber(100,TweenInfo.new(0.4,Enum.EasingStyle.Back,Enum.EasingDirection.In),function(val)
				val = val/250
				local start = NumberSequenceKeypoint.new(0,0)
				local a1 = NumberSequenceKeypoint.new(0.6+val,0)
				local a2 = NumberSequenceKeypoint.new(math.min(1,0.601+val),1)
				if a1.Time == a2.Time then a2 = a1 end
				local goal = NumberSequenceKeypoint.new(1,a1 == a2 and 0 or 1)
				holderGradient.Transparency = NumberSequence.new({start,a1,a2,goal})
			end)

			fastwait(0.5)
			gui.Main.BackgroundTransparency = 1
			outlinesGradient.Rotation = 30

			tweenNumber(100,ti,function(val)
				val = val/100
				local start = NumberSequenceKeypoint.new(0,1)
				local a1 = NumberSequenceKeypoint.new(val,1)
				local a2 = NumberSequenceKeypoint.new(math.min(1,val+math.min(0.05,val)),0)
				if a1.Time == a2.Time then a2 = a1 end
				local goal = NumberSequenceKeypoint.new(1,a1 == a2 and 1 or 0)
				outlinesGradient.Transparency = NumberSequence.new({start,a1,a2,goal})
				holderGradient.Transparency = NumberSequence.new({start,a1,a2,goal})
			end)

			fastwait(0.45)
			gui:Destroy()
		end

		return {SetProgress = setProgress, Close = close, Object = gui}
	end

	Main.CreateApp = function(data)
		if Main.MenuApps[data.Name] then return end -- TODO: Handle conflict
		local control = {}

		local app = Main.AppTemplate:Clone()

		local iconIndex = data.Icon
		if data.IconMap and iconIndex then
			if type(iconIndex) == "number" then
				data.IconMap:Display(app.Main.Icon,iconIndex)
			elseif type(iconIndex) == "string" then
				data.IconMap:DisplayByKey(app.Main.Icon,iconIndex)
			end
		elseif type(iconIndex) == "string" then
			app.Main.Icon.Image = iconIndex
		else
			app.Main.Icon.Image = ""
		end

		local function updateState()
			app.Main.BackgroundTransparency = data.Open and 0 or (Lib.CheckMouseInGui(app.Main) and 0 or 1)
			app.Main.Highlight.Visible = data.Open
		end

		local function enable(silent)
			if data.Open then return end
			data.Open = true
			updateState()
			if not silent then
				if data.Window then data.Window:Show() end
				if data.OnClick then data.OnClick(data.Open) end
			end
		end

		local function disable(silent)
			if not data.Open then return end
			data.Open = false
			updateState()
			if not silent then
				if data.Window then data.Window:Hide() end
				if data.OnClick then data.OnClick(data.Open) end
			end
		end

		updateState()

		local ySize = service.TextService:GetTextSize(data.Name,11,Enum.Font.GothamMedium,Vector2.new(70,999999)).Y
		app.Main.Size = UDim2.new(1,0,0,72)
		app.Main.AppName.Font = Enum.Font.GothamMedium
		app.Main.AppName.TextSize = 11
		app.Main.AppName.Text = data.Name

		app.Main.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				app.Main.BackgroundTransparency = 0
				app.Main.BackgroundColor3 = Color3.fromRGB(43,55,77)
			end
		end)
		

		app.Main.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				app.Main.BackgroundTransparency = data.Open and 0 or 1
				app.Main.BackgroundColor3 = Color3.fromRGB(31,39,55)
			end
		end)

		app.Main.MouseButton1Click:Connect(function()
			if data.Open then disable() else enable() end
		end)

		local window = data.Window
		if window then
			window.OnActivate:Connect(function() enable(true) end)
			window.OnDeactivate:Connect(function() disable(true) end)
		end

		app.Visible = true
		app.Parent = Main.AppsContainer
		Main.AppsFrame.CanvasSize = UDim2.new(0,0,0,Main.AppsContainerGrid.AbsoluteCellCount.Y*82 + 8)

		control.Enable = enable
		control.Disable = disable
		Main.MenuApps[data.Name] = control
		return control
	end

	Main.SetMainGuiOpen = function(val)
		Main.MainGuiOpen = val

		Main.MainGui.OpenButton.Text = val and "Close" or "Dex++"
		if val then Main.MainGui.OpenButton.MainFrame.Visible = true end
		Main.MainGui.OpenButton.MainFrame:TweenSize(val and UDim2.new(0,252,0,260) or UDim2.new(0,0,0,0),Enum.EasingDirection.Out,Enum.EasingStyle.Back,0.34,true)
		--Main.MainGui.OpenButton.BackgroundTransparency = val and 0 or (Lib.CheckMouseInGui(Main.MainGui.OpenButton) and 0 or 0.2)
		service.TweenService:Create(Main.MainGui.OpenButton,TweenInfo.new(0.2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency = val and 0 or (Lib.CheckMouseInGui(Main.MainGui.OpenButton) and 0 or 0.2)}):Play()

		if Main.MainGuiMouseEvent then Main.MainGuiMouseEvent:Disconnect() end

		if not val then
			local startTime = tick()
			Main.MainGuiCloseTime = startTime
			coroutine.wrap(function()
				Lib.FastWait(0.2)
				if not Main.MainGuiOpen and startTime == Main.MainGuiCloseTime then Main.MainGui.OpenButton.MainFrame.Visible = false end
			end)()
		else
			Main.MainGuiMouseEvent = service.UserInputService.InputBegan:Connect(function(input)
				if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and not Lib.CheckMouseInGui(Main.MainGui.OpenButton) and not Lib.CheckMouseInGui(Main.MainGui.OpenButton.MainFrame) then

					Main.SetMainGuiOpen(false)
				end
			end)
		end
	end

	Main.CreateMainGui = function()
		local gui = create({
			{1,"ScreenGui",{IgnoreGuiInset=true,Name="MainMenu",}},
			{2,"TextButton",{AnchorPoint=Vector2.new(0.5,0),AutoButtonColor=false,BackgroundColor3=Color3.new(0.17647059261799,0.17647059261799,0.17647059261799),BorderSizePixel=0,Font=4,Name="OpenButton",Parent={1},Position=UDim2.new(0.5,0,0,2),Size=UDim2.new(0,55,0,32),Text="Dex++",TextColor3=Color3.new(1,1,1),TextSize=16,TextTransparency=0.20000000298023,}},
			{3,"UICorner",{CornerRadius=UDim.new(0,4),Parent={2},}},
			{4,"Frame",{AnchorPoint=Vector2.new(0.5,0),BackgroundColor3=Color3.new(0.17647059261799,0.17647059261799,0.17647059261799),ClipsDescendants=true,Name="MainFrame",Parent={2},Position=UDim2.new(0.5,0,1,-4),Size=UDim2.new(0,224,0,200),}},
			{5,"UICorner",{CornerRadius=UDim.new(0,4),Parent={4},}},
			{6,"Frame",{BackgroundColor3=Color3.new(0.20392157137394,0.20392157137394,0.20392157137394),Name="BottomFrame",Parent={4},Position=UDim2.new(0,0,1,-24),Size=UDim2.new(1,0,0,24),}},
			{7,"UICorner",{CornerRadius=UDim.new(0,4),Parent={6},}},
			{8,"Frame",{BackgroundColor3=Color3.new(0.20392157137394,0.20392157137394,0.20392157137394),BorderSizePixel=0,Name="CoverFrame",Parent={6},Size=UDim2.new(1,0,0,4),}},
			{9,"Frame",{BackgroundColor3=Color3.new(0.1294117718935,0.1294117718935,0.1294117718935),BorderSizePixel=0,Name="Line",Parent={8},Position=UDim2.new(0,0,0,-1),Size=UDim2.new(1,0,0,1),}},
			{10,"TextButton",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="Settings",Parent={6},Position=UDim2.new(1,-48,0,0),Size=UDim2.new(0,24,1,0),Text="",TextColor3=Color3.new(1,1,1),TextSize=14,}},
			{11,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image="rbxassetid://6578871732",ImageTransparency=0.20000000298023,Name="Icon",Parent={10},Position=UDim2.new(0,4,0,4),Size=UDim2.new(0,16,0,16),}},
			{12,"TextButton",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Font=3,Name="Information",Parent={6},Position=UDim2.new(1,-24,0,0),Size=UDim2.new(0,24,1,0),Text="",TextColor3=Color3.new(1,1,1),TextSize=14,}},
			{13,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image="rbxassetid://6578933307",ImageTransparency=0.20000000298023,Name="Icon",Parent={12},Position=UDim2.new(0,4,0,4),Size=UDim2.new(0,16,0,16),}},
			{14,"ScrollingFrame",{Active=true,AnchorPoint=Vector2.new(0.5,0),BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,BorderColor3=Color3.new(0.1294117718935,0.1294117718935,0.1294117718935),BorderSizePixel=0,Name="AppsFrame",Parent={4},Position=UDim2.new(0.5,0,0,0),ScrollBarImageColor3=Color3.new(0,0,0),ScrollBarThickness=4,Size=UDim2.new(0,222,1,-25),}},
			{15,"Frame",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Name="Container",Parent={14},Position=UDim2.new(0,7,0,8),Size=UDim2.new(1,-14,0,2),}},
			{16,"UIGridLayout",{CellSize=UDim2.new(0,66,0,74),Parent={15},SortOrder=2,}},
			{17,"Frame",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Name="App",Parent={1},Size=UDim2.new(0,100,0,100),Visible=false,}},
			{18,"TextButton",{AutoButtonColor=false,BackgroundColor3=Color3.new(0.2352941185236,0.2352941185236,0.2352941185236),BorderSizePixel=0,Font=3,Name="Main",Parent={17},Size=UDim2.new(1,0,0,60),Text="",TextColor3=Color3.new(0,0,0),TextSize=14,}},
			{19,"ImageLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,Image="rbxassetid://129589545519436",ImageRectSize=Vector2.new(32,32),Name="Icon",Parent={18},Position=UDim2.new(0.5,-16,0,4),ScaleType=4,Size=UDim2.new(0,32,0,32),}},
			{20,"TextLabel",{BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=1,BorderSizePixel=0,Font=3,Name="AppName",Parent={18},Position=UDim2.new(0,2,0,38),Size=UDim2.new(1,-4,1,-40),Text="Explorer",TextColor3=Color3.new(1,1,1),TextSize=14,TextTransparency=0.10000000149012,TextTruncate=1,TextWrapped=true,TextYAlignment=0,}},
			{21,"Frame",{BackgroundColor3=Color3.new(0,0.66666668653488,1),BorderSizePixel=0,Name="Highlight",Parent={18},Position=UDim2.new(0,0,1,-2),Size=UDim2.new(1,0,0,2),}},
		})
		local openButton = gui.OpenButton
		local menuFrame = openButton.MainFrame
		openButton.Size = UDim2.new(0,76,0,32)
		openButton.Position = UDim2.new(0.5,0,0,8)
		openButton.BackgroundColor3 = Color3.fromRGB(25,31,44)
		openButton.Font = Enum.Font.GothamSemibold
		openButton.TextSize = 13
		openButton.TextColor3 = Color3.fromRGB(239,245,255)
		openButton.TextTransparency = 0
		local openCorner = openButton:FindFirstChildOfClass("UICorner")
		if openCorner then openCorner.CornerRadius = UDim.new(0,10) end
		local openStroke = Instance.new("UIStroke")
		openStroke.Color = Color3.fromRGB(87,137,220)
		openStroke.Transparency = 0.25
		openStroke.Thickness = 1
		openStroke.Parent = openButton
		menuFrame.BackgroundColor3 = Color3.fromRGB(19,24,35)
		menuFrame.Size = UDim2.new(0,252,0,260)
		local menuCorner = menuFrame:FindFirstChildOfClass("UICorner")
		if menuCorner then menuCorner.CornerRadius = UDim.new(0,12) end
		local menuStroke = Instance.new("UIStroke")
		menuStroke.Color = Color3.fromRGB(57,72,99)
		menuStroke.Transparency = 0.08
		menuStroke.Thickness = 1
		menuStroke.Parent = menuFrame
		local bottomFrame = menuFrame.BottomFrame
		bottomFrame.BackgroundColor3 = Color3.fromRGB(25,31,44)
		bottomFrame.Position = UDim2.new(0,0,1,-30)
		bottomFrame.Size = UDim2.new(1,0,0,30)
		bottomFrame.Settings.Position = UDim2.new(1,-54,0,0)
		bottomFrame.Information.Position = UDim2.new(1,-28,0,0)
		local appsFrame = menuFrame.AppsFrame
		appsFrame.Size = UDim2.new(0,250,1,-31)
		appsFrame.Position = UDim2.new(0.5,0,0,0)
		appsFrame.ScrollBarImageColor3 = Color3.fromRGB(93,128,185)
		appsFrame.ScrollBarThickness = 3
		local appContainer = appsFrame.Container
		appContainer.Position = UDim2.new(0,7,0,8)
		appContainer.Size = UDim2.new(1,-14,0,2)
		local appGrid = appContainer.UIGridLayout
		appGrid.CellSize = UDim2.new(0,76,0,72)
		appGrid.CellPadding = UDim2.new(0,2,0,5)
		local appTemplate = gui.App
		appTemplate.Main.BackgroundColor3 = Color3.fromRGB(31,39,55)
		appTemplate.Main.Size = UDim2.new(1,0,0,72)
		appTemplate.Main.Position = UDim2.new(0,0,0,0)
		appTemplate.Main.AutoButtonColor = false
		appTemplate.Main.Font = Enum.Font.Gotham
		appTemplate.Main.Icon.Position = UDim2.new(0.5,-17,0,6)
		appTemplate.Main.Icon.Size = UDim2.new(0,34,0,34)
		appTemplate.Main.AppName.Font = Enum.Font.GothamMedium
		appTemplate.Main.AppName.TextSize = 11
		appTemplate.Main.AppName.Position = UDim2.new(0,3,0,43)
		appTemplate.Main.AppName.Size = UDim2.new(1,-6,0,23)
		appTemplate.Main.AppName.TextColor3 = Color3.fromRGB(218,228,244)
		local appCorner = Instance.new("UICorner")
		appCorner.CornerRadius = UDim.new(0,8)
		appCorner.Parent = appTemplate.Main
		local appStroke = Instance.new("UIStroke")
		appStroke.Color = Color3.fromRGB(62,78,105)
		appStroke.Transparency = 0.55
		appStroke.Thickness = 1
		appStroke.Parent = appTemplate.Main
		appTemplate.Main.Highlight.BackgroundColor3 = Color3.fromRGB(98,166,255)
		appTemplate.Main.Highlight.Size = UDim2.new(1,-18,0,2)
		appTemplate.Main.Highlight.Position = UDim2.new(0,9,1,-3)
		Main.MainGui = gui
		Main.AppsFrame = gui.OpenButton.MainFrame.AppsFrame
		Main.AppsContainer = Main.AppsFrame.Container
		Main.AppsContainerGrid = Main.AppsContainer.UIGridLayout
		Main.AppTemplate = gui.App
		Main.MainGuiOpen = false

		local openButton = gui.OpenButton
		openButton.BackgroundTransparency = 0.2
		openButton.MainFrame.Size = UDim2.new(0,0,0,0)
		openButton.MainFrame.Visible = false
		openButton.MouseButton1Click:Connect(function()
			Main.SetMainGuiOpen(not Main.MainGuiOpen)
		end)

		openButton.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				service.TweenService:Create(Main.MainGui.OpenButton,TweenInfo.new(0,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency = 0}):Play()
			end
		end)

		openButton.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				service.TweenService:Create(Main.MainGui.OpenButton,TweenInfo.new(0,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{BackgroundTransparency = Main.MainGuiOpen and 0 or 0.2}):Play()
			end
		end)
		
		local infoDexIntro, isInfoCD
		
		--openButton.MainFrame.BottomFrame.Settings.Visible = false
		
		openButton.MainFrame.BottomFrame.Settings.MouseButton1Click:Connect(function()
			if not SettingsWindow.Window.Closed then
				SettingsWindow.Window:Hide()
			else
				SettingsWindow.Window:Show()
			end		
		end)
		
		openButton.MainFrame.BottomFrame.Information.MouseButton1Click:Connect(function()
			local duration = 1
			local Infos = {
				"Contributors >>",
				"Toon (IY Dex and PRs)",
				"Moon (Dex)",
				"Cazan (3D Preview)",
			}
			
			if isInfoCD then return end
			isInfoCD = true
			if not infoDexIntro then
				infoDexIntro = Main.CreateIntro("Running")
				--Main.AppControls ~= {}
				coroutine.wrap(function()
					while infoDexIntro and openButton.Parent ~= nil do
						for i,text in Infos do
							if not infoDexIntro or openButton.Parent == nil then break end
							infoDexIntro.SetProgress(text,(1 / #Infos) * i)
							task.wait(duration)
						end
					end
				end)()
				
				Lib.FastWait(1.5)
				isInfoCD = false
			else
				coroutine.wrap(function()
					infoDexIntro.Close()
					infoDexIntro = nil
					
					Lib.FastWait(1.5)
					isInfoCD = false
				end)()
			end
		end)

		-- Create Main Apps
		Main.CreateApp({Name = "Explorer", IconMap = Main.LargeIcons, Icon = "Explorer", Open = true, Window = Explorer.Window})

		Main.CreateApp({Name = "Properties", IconMap = Main.LargeIcons, Icon = "Properties", Open = true, Window = Properties.Window})

		local cptsOnMouseClick = nil
		Main.CreateApp({Name = "Click part to select", IconMap = Explorer.ClassIcons, Icon = "SelectionBox", OnClick = function(callback)
			if callback then
				local mouse = Main.Mouse
				cptsOnMouseClick = mouse.Button1Down:Connect(function()
					pcall(function()
						local object = mouse.Target
						if nodes[object] then
							selection:Set(nodes[object])
							Explorer.ViewNode(nodes[object])
						end
					end)
				end)
			else if cptsOnMouseClick ~= nil then cptsOnMouseClick:Disconnect() cptsOnMouseClick = nil end end
		end})

		Main.CreateApp({Name = "Notepad", IconMap = Main.LargeIcons, Icon = "Script_Viewer", Window = ScriptViewer.Window})
		
		Main.CreateApp({Name = "Console", IconMap = Main.LargeIcons, Icon = "Executor", Window = Console.Window})
		
		Main.CreateApp({Name = "Save Instance", IconMap = Main.LargeIcons, Icon = "Book", Window = SaveInstance.Window})
		
		Main.CreateApp({Name = "3D Viewer", IconMap = Main.LargeIcons, Icon = "Object", Window = ModelViewer.Window})

		Main.CreateApp({Name = "Remote Browser", IconMap = Main.LargeIcons, Icon = "Watcher", Window = Apps.RemoteBrowser.Window})

		--Main.CreateApp({Name = "Secret Service Panel", IconMap = Main.LargeIcons, Icon = "Output", Window = SecretServicePanel.Window})
		
		for _, loadedplugin in pairs(Main.Plugins) do
			Main.CreateApp({Name = loadedplugin.PluginData.FriendlyName, IconMap = Explorer.ClassIcons, Icon = "Attachment", Window = loadedplugin.Window})
		end
		
		Lib.ShowGui(gui)
	end

	Main.SetupFilesystem = function()
		if not env.writefile or not env.makefolder then return end

		local writefile,makefolder = env.writefile,env.makefolder

		makefolder("dex")
		makefolder("dex/assets")
		makefolder("dex/saved")
		makefolder("dex/plugins")
		makefolder("dex/ModuleCache")
	end

	Main.SaveCurrentSettings = function()
		local writer = env.writefile or writefile
		if type(writer) ~= "function" then
			if not Main.SettingsSaveWarningShown then
				warn("[Dex++] Settings cannot be saved: this environment does not provide writefile.")
				Main.SettingsSaveWarningShown = true
			end
			return false, "writefile is unavailable"
		end

		local serialized = Main.ExportSettings()
		if type(serialized) ~= "string" then
			return false, "could not serialize settings"
		end

		local saveOk, saveError = pcall(writer, "DexPlusPlusSettings.json", serialized)
		if not saveOk then
			if not Main.SettingsSaveWarningShown then
				warn("[Dex++] Failed to save settings: " .. tostring(saveError))
				Main.SettingsSaveWarningShown = true
			end
			return false, saveError
		end

		Main.SettingsSaveWarningShown = false
		return true
	end

	Main.LocalDepsUpToDate = function()
		return Main.DepsVersionData and Main.ClientVersion == Main.DepsVersionData[1]
	end

	Main.Init = function()
		Main.Elevated = pcall(function() local a = game:GetService("CoreGui"):GetFullName() end)
		
		Main.InitEnv()

		-- Load saved preferences before any module initializes, then create the
		-- first settings file only when one does not already exist.
		local _, settingsFileExists = Main.LoadSettings()
		Main.SetupFilesystem()
		if not settingsFileExists then
			Main.SaveCurrentSettings()
		end

		-- Load Lib
		local intro = Main.CreateIntro("Initializing Library")
		Lib = Main.LoadModule("Lib")
		Lib.FastWait()

		-- Init other stuff
		Main.IncompatibleTest()

		-- Init icons
		Main.MiscIcons = Lib.IconMap.new("rbxassetid://6511490623",256,256,16,16)
		Main.MiscIcons:SetDict({
			Reference = 0,             Cut = 1,                         Cut_Disabled = 2,      Copy = 3,               Copy_Disabled = 4,    Paste = 5,                Paste_Disabled = 6,
			Delete = 7,                Delete_Disabled = 8,             Group = 9,             Group_Disabled = 10,    Ungroup = 11,         Ungroup_Disabled = 12,    TeleportTo = 13,
			Rename = 14,               JumpToParent = 15,               ExploreData = 16,      Save = 17,              CallFunction = 18,    CallRemote = 19,          Undo = 20,
			Undo_Disabled = 21,        Redo = 22,                       Redo_Disabled = 23,    Expand_Over = 24,       Expand = 25,          Collapse_Over = 26,       Collapse = 27,
			SelectChildren = 28,       SelectChildren_Disabled = 29,    InsertObject = 30,     ViewScript = 31,        AddStar = 32,         RemoveStar = 33,          Script_Disabled = 34,
			LocalScript_Disabled = 35, Play = 36,                       Pause = 37,            Rename_Disabled = 38,   Empty = 1000
		})
		Main.LargeIcons = Lib.IconMap.new("rbxassetid://129589545519436",256,256,32,32)
		Main.LargeIcons:SetDict({
			Explorer = 0, Properties = 1, Script_Viewer = 2, Watcher = 3, Output = 4, ScriptEdit = 5, Book = 6, Executor = 7, Object = 8, Honey = 9
		})
		
		--[[ Loading bypasses
		intro.SetProgress("Loading Adonis Bypass",0.1)
		pcall(Main.LoadAdonisBypass)
		
		intro.SetProgress("Loading GC Bypass",0.2)
		pcall(Main.LoadGCBypass)]]

		-- Fetch version if needed
		intro.SetProgress("Fetching Roblox Version",0.3)
		if Main.Elevated then
			local fileVer = Lib.ReadFile("dex/deps_version.dat")
			Main.ClientVersion = Version()
			if fileVer then
				Main.DepsVersionData = string.split(fileVer,"\n")
				if Main.LocalDepsUpToDate() then
					Main.RobloxVersion = Main.DepsVersionData[2]
				end
			end
			
			Main.RobloxVersion = Main.RobloxVersion or oldgame:HttpGet("https://clientsettings.roblox.com/v2/client-version/WindowsStudio64/channel/LIVE"):match("(version%-[%w]+)")
		end

		-- Fetch external deps
		intro.SetProgress("Fetching API",0.35)
		API = Main.FetchAPI(
			function()
				intro.SetProgress("Fetching API, Please Wait.",0.4)
			end,
			function()
				intro.SetProgress("Fetching API, Please Wait Due To Huge API File To Download.",0.45)
			end,
			function()
				intro.SetProgress("Fetching API, LOL STILL DOWNlOADING? bad wifi xD",0.475)
			end
		)
		-- Persist the API cache before parsing RMD, then drop the large source
		-- string so both raw dependency documents are not resident together.
		if Main.Elevated and env.writefile and not Main.LocalDepsUpToDate() then
			env.writefile("dex/rbx_api.dat", Main.RawAPI)
		end
		Main.RawAPI = nil
		Lib.FastWait()
		intro.SetProgress("Fetching RMD",0.5)
		RMD = Main.FetchRMD()
		Lib.FastWait()

		-- Save external deps locally if needed
		if Main.Elevated and env.writefile and not Main.LocalDepsUpToDate() then
			env.writefile("dex/deps_version.dat",Main.ClientVersion.."\n"..Main.RobloxVersion)
			env.writefile("dex/rbx_rmd.dat",Main.RawRMD)
		end
		Main.RawRMD = nil

		-- Load other modules
		intro.SetProgress("Loading Modules",0.75)
		Main.AppControls.Lib.InitDeps(Main.GetInitDeps()) -- Missing deps now available
		Main.LoadModules(function(stage, name, index, total)
			local fraction = index / math.max(total, 1)
			local progress
			if stage == "Loading" then
				progress = 0.75 + fraction * 0.03
			else
				progress = 0.78 + fraction * 0.015
			end

			intro.SetProgress(
				("%s Module (%d/%d): %s"):format(stage, index, total, name),
				progress
			)
		end)
		Lib.FastWait()

		-- Initialize app modules with per-module progress and timing.
		local initSteps = {
			{"Explorer", function()
				Explorer.Init(function(indexedCount, done)
					intro.SetProgress(
						("Indexing workspace roots: %d top-level objects%s"):format(indexedCount, done and " ready" or "..."),
						0.812
					)
				end)
			end},
			{"Properties", function() Properties.Init() end},
			{"ScriptViewer", function() ScriptViewer.Init() end},
			{"Console", function() Console.Init() end},
			{"SaveInstance", function() SaveInstance.Init() end},
			{"ModelViewer", function() ModelViewer.Init() end},
			{"SettingsWindow", function() SettingsWindow.Init() end},
			{"RemoteBrowser", function() Apps.RemoteBrowser.Init() end},
		}

		for index, step in ipairs(initSteps) do
			local name, initializer = step[1], step[2]
			local progress = 0.8 + ((index - 1) / #initSteps) * 0.1
			intro.SetProgress(
				("Initializing %s (%d/%d)"):format(name, index, #initSteps),
				progress
			)

			local startedAt = os.clock()
			local ok, err = pcall(initializer)
			local elapsed = os.clock() - startedAt

			if not ok then
				Main.Error(("Failed to initialize %s: %s"):format(name, tostring(err)))
			end
			if elapsed >= 2 then
				warn(("[Dex++] Initializing %s took %.2fs"):format(name, elapsed))
			end

			task.wait()
		end
		
		
		if env.readfile and listfiles then
			if #listfiles("dex/plugins") > 0 then
				intro.SetProgress("Loading Plugin Files",0.8)
				for _, pluginDir in pairs(listfiles("dex/plugins")) do
					local moduleData = Main.LoadPluginFile(pluginDir)
					moduleData.PluginData = moduleData.PluginData or {}

					moduleData.Init()

					local pluginFriendlyName = moduleData.PluginData.FriendlyName or moduleData.Window.GuiElems.Title.Text or "Unnamed Plugin"
					local pluginName = moduleData.PluginData.Name or moduleData.Window.GuiElems.Title.Text:gsub(" ", "") or "unnamedPlugin"

					intro.SetProgress("Initializing Plugin: ".. pluginFriendlyName,0.9)

					moduleData.PluginData.Name = pluginName
					moduleData.PluginData.FriendlyName = pluginFriendlyName

					table.insert(Main.Plugins, moduleData)
				end
			end	
		end
		
		
		Lib.FastWait()

		-- Done
		intro.SetProgress("Complete",1)
		coroutine.wrap(function()
			Lib.FastWait(1.25)
			intro.Close()
		end)()

		-- Init window system, create main menu, show explorer and properties
		Lib.Window.Init()
		Main.CreateMainGui()
		Explorer.Window:Show({Align = "right", Pos = 1, Size = 0.5, Silent = true})
		Properties.Window:Show({Align = "right", Pos = 2, Size = 0.5, Silent = true})
		
		Lib.DeferFunc(function() Lib.Window.ToggleSide("right") end)
	end
	
	Main.Uninit = function()
		Main.MenuApps = {}
		Main.AppControls = {}
		Main.Plugins = {}
		for _, gui in pairs(Main.GetSecureContainer():GetChildren()) do
			if string.sub(gui.Name,1,5) == "_DPP_" then -- DPP stands for DexPlusPlus
				gui:Destroy()
			end
		end
	end

	Main.Reinit = function()
		Main.Uninit()
		task.wait()
		Main.Init()
	end

	return Main
end)()

-- Start
Main.Init()

--for i,v in pairs(Main.MissingEnv) do print(i,v) end