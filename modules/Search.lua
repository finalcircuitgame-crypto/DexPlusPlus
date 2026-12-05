--[[
	Global Script Search
	Searches client-visible Lua source containers using Dex++'s configured decompiler.
]]
local Main, Lib, Apps, Settings
local Explorer, ScriptViewer
local env, service

local function initDeps(data)
	Main = data.Main
	Lib = data.Lib
	Apps = data.Apps
	Settings = data.Settings
	env = data.env
	service = data.service
end

local function initAfterMain()
	Explorer = Apps.Explorer
	ScriptViewer = Apps.ScriptViewer
end

local function getPath(instance)
	local ok, path = pcall(function()
		return instance:GetFullName()
	end)
	return ok and path or instance.Name
end

local function main()
	local Search = {}
	local window
	local queryBox
	local searchButton
	local cancelButton
	local statusLabel
	local resultsFrame
	local layout
	local activeSearch = false
	local cancelSearch = false
	local searchGeneration = 0
	local MAX_RESULTS = 250

	local function clearResults()
		for _, child in ipairs(resultsFrame:GetChildren()) do
			if child ~= layout and not child:IsA("UIPadding") then
				child:Destroy()
			end
		end
	end

	local function setStatus(message)
		statusLabel.Text = message
	end

	local function addResult(scriptObject, matchingLine, lineNumber)
		local button = Instance.new("TextButton")
		button.Name = "SearchResult"
		button.AutoButtonColor = true
		button.BackgroundColor3 = Color3.fromRGB(43, 43, 43)
		button.BorderSizePixel = 0
		button.Size = UDim2.new(1, -8, 0, 52)
		button.TextXAlignment = Enum.TextXAlignment.Left
		button.TextYAlignment = Enum.TextYAlignment.Center
		button.TextWrapped = true
		button.Font = Enum.Font.Code
		button.TextSize = 12
		button.TextColor3 = Color3.fromRGB(225, 225, 225)
		button.Text = getPath(scriptObject) .. "\n" .. ("Line %d: %s"):format(lineNumber, matchingLine:sub(1, 180))
		button.LayoutOrder = #resultsFrame:GetChildren()
		button.Parent = resultsFrame

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 3)
		corner.Parent = button

		button.MouseButton1Click:Connect(function()
			if scriptObject and scriptObject.Parent then
				ScriptViewer.ViewScript(scriptObject)
			end
		end)
	end

	local function findMatchingLine(source, query)
		local loweredQuery = string.lower(query)
		local lineNumber = 0
		for line in (source .. "\n"):gmatch("(.-)\n") do
			lineNumber += 1
			if string.find(string.lower(line), loweredQuery, 1, true) then
				return line, lineNumber
			end
		end
		return nil
	end

	local function getSearchableScripts()
		local candidates = {}
		for _, instance in ipairs(game:GetDescendants()) do
			if instance:IsA("LuaSourceContainer") and env.isViableDecompileScript(instance) then
				table.insert(candidates, instance)
			end
		end
		return candidates
	end

	local function runSearch()
		if activeSearch then return end
		local query = queryBox.Text
		if query == "" or query:match("^%s*$") then
			setStatus("Enter text to search for.")
			return
		end
		if type(env.decompile) ~= "function" then
			setStatus("No decompiler is available in this environment.")
			return
		end

		activeSearch = true
		cancelSearch = false
		searchGeneration += 1
		local generation = searchGeneration
		searchButton.Interactable = false
		cancelButton.Interactable = true
		clearResults()
		setStatus("Collecting client-visible scripts...")

		task.spawn(function()
			local ok, candidatesOrError = pcall(getSearchableScripts)
			if not ok then
				activeSearch = false
				searchButton.Interactable = true
				cancelButton.Interactable = false
				setStatus("Could not enumerate scripts: " .. tostring(candidatesOrError))
				return
			end

			local candidates = candidatesOrError
			local scanned, matched, failed = 0, 0, 0
			local total = #candidates
			for index, scriptObject in ipairs(candidates) do
				if cancelSearch or generation ~= searchGeneration then break end
				local success, source = pcall(env.decompile, scriptObject)
				scanned += 1
				if success and type(source) == "string" and source ~= "" then
					local line, lineNumber = findMatchingLine(source, query)
					if line then
						matched += 1
						if matched <= MAX_RESULTS then addResult(scriptObject, line, lineNumber) end
					end
				else
					failed += 1
				end
				if index % 3 == 0 then
					setStatus(("Searching %d/%d scripts | %d matches | %d failed"):format(scanned, total, matched, failed))
					task.wait()
				end
			end

			local wasCancelled = cancelSearch or generation ~= searchGeneration
			activeSearch = false
			searchButton.Interactable = true
			cancelButton.Interactable = false
			if wasCancelled then
				setStatus(("Cancelled: searched %d/%d scripts | %d matches | %d failed"):format(scanned, total, matched, failed))
			else
				local suffix = matched > MAX_RESULTS and (" (showing first %d)"):format(MAX_RESULTS) or ""
				setStatus(("Finished: searched %d scripts | %d matches%s | %d failed"):format(scanned, matched, suffix, failed))
			end
		end)
	end

	Search.Cancel = function()
		if activeSearch then
			cancelSearch = true
			setStatus("Cancelling after current script...")
		end
	end

	Search.Init = function()
		window = Lib.Window.new()
		window:SetTitle("Global Script Search")
		window:Resize(620, 430)
		Search.Window = window
		local content = window.GuiElems.Content

		local toolbar = Instance.new("Frame")
		toolbar.Name = "SearchToolbar"
		toolbar.BackgroundTransparency = 1
		toolbar.Size = UDim2.new(1, 0, 0, 30)
		toolbar.Parent = content

		queryBox = Instance.new("TextBox")
		queryBox.Name = "Query"
		queryBox.ClearTextOnFocus = false
		queryBox.PlaceholderText = "Search source code (case-insensitive)..."
		queryBox.Text = ""
		queryBox.Font = Enum.Font.Code
		queryBox.TextSize = 13
		queryBox.TextXAlignment = Enum.TextXAlignment.Left
		queryBox.TextColor3 = Color3.fromRGB(235, 235, 235)
		queryBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 130)
		queryBox.BackgroundColor3 = Color3.fromRGB(37, 37, 37)
		queryBox.BorderSizePixel = 0
		queryBox.Position = UDim2.new(0, 0, 0, 2)
		queryBox.Size = UDim2.new(1, -146, 0, 26)
		queryBox.Parent = toolbar

		local searchCorner = Instance.new("UICorner")
		searchCorner.CornerRadius = UDim.new(0, 3)
		searchCorner.Parent = queryBox

		searchButton = Instance.new("TextButton")
		searchButton.Name = "Search"
		searchButton.Text = "Search"
		searchButton.Font = Enum.Font.GothamSemibold
		searchButton.TextSize = 12
		searchButton.TextColor3 = Color3.new(1, 1, 1)
		searchButton.BackgroundColor3 = Color3.fromRGB(45, 105, 170)
		searchButton.BorderSizePixel = 0
		searchButton.Position = UDim2.new(1, -140, 0, 2)
		searchButton.Size = UDim2.new(0, 66, 0, 26)
		searchButton.Parent = toolbar
		searchButton.MouseButton1Click:Connect(runSearch)

		cancelButton = Instance.new("TextButton")
		cancelButton.Name = "Cancel"
		cancelButton.Text = "Cancel"
		cancelButton.Font = Enum.Font.Gotham
		cancelButton.TextSize = 12
		cancelButton.TextColor3 = Color3.new(1, 1, 1)
		cancelButton.BackgroundColor3 = Color3.fromRGB(75, 75, 75)
		cancelButton.BorderSizePixel = 0
		cancelButton.Position = UDim2.new(1, -68, 0, 2)
		cancelButton.Size = UDim2.new(0, 66, 0, 26)
		cancelButton.Interactable = false
		cancelButton.Parent = toolbar
		cancelButton.MouseButton1Click:Connect(Search.Cancel)

		statusLabel = Instance.new("TextLabel")
		statusLabel.Name = "Status"
		statusLabel.BackgroundTransparency = 1
		statusLabel.Position = UDim2.new(0, 2, 0, 32)
		statusLabel.Size = UDim2.new(1, -4, 0, 22)
		statusLabel.Font = Enum.Font.Gotham
		statusLabel.TextSize = 11
		statusLabel.TextXAlignment = Enum.TextXAlignment.Left
		statusLabel.TextColor3 = Color3.fromRGB(175, 175, 175)
		statusLabel.Text = "Search decompiled source in client-visible scripts. Runs only when you press Search."
		statusLabel.Parent = content

		resultsFrame = Instance.new("ScrollingFrame")
		resultsFrame.Name = "Results"
		resultsFrame.Active = true
		resultsFrame.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
		resultsFrame.BorderSizePixel = 0
		resultsFrame.Position = UDim2.new(0, 0, 0, 58)
		resultsFrame.Size = UDim2.new(1, 0, 1, -58)
		resultsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
		resultsFrame.ScrollBarThickness = 8
		resultsFrame.ScrollBarImageColor3 = Color3.fromRGB(90, 90, 90)
		resultsFrame.Parent = content

		layout = Instance.new("UIListLayout")
		layout.Padding = UDim.new(0, 4)
		layout.SortOrder = Enum.SortOrder.LayoutOrder
		layout.Parent = resultsFrame

		local padding = Instance.new("UIPadding")
		padding.PaddingTop = UDim.new(0, 4)
		padding.PaddingBottom = UDim.new(0, 4)
		padding.PaddingLeft = UDim.new(0, 4)
		padding.PaddingRight = UDim.new(0, 4)
		padding.Parent = resultsFrame

		layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			resultsFrame.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
		end)
		queryBox.FocusLost:Connect(function(enterPressed)
			if enterPressed then runSearch() end
		end)
	end

	return Search
end

return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
