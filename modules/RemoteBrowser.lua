--[[
	Remote Browser App Module

	Read-only inventory of client-visible RemoteEvent and RemoteFunction
	instances. This module does not listen for, intercept, invoke, or replay
	remote traffic.
]]

local Main, Lib, Apps, Settings
local Explorer, env

local function initDeps(data)
	Main = data.Main
	Lib = data.Lib
	Apps = data.Apps
	Settings = data.Settings
	env = data.env
end

local function initAfterMain()
	Explorer = Apps.Explorer
end

local function main()
	local RemoteBrowser = {}

	local window
	local searchBox
	local listFrame
	local listLayout
	local statusLabel
	local detailsTitle
	local detailsPath
	local detailsMeta
	local viewButton
	local copyButton
	local refreshButton

	local remoteSet = {}
	local selectedRemote
	local selectedPath = ""
	local activeFilter = "All"
	local filterButtons = {}
	local connections = {}
	local renderQueued = false
	local maxRows = 400

	local function themeColor(name, fallback)
		return (Settings.Theme and Settings.Theme[name]) or fallback
	end

	local function make(className, properties, parent)
		local object = Instance.new(className)
		for property, value in pairs(properties or {}) do
			object[property] = value
		end
		object.Parent = parent
		return object
	end

	local function styleButton(button)
		button.AutoButtonColor = false
		button.BackgroundColor3 = themeColor("Button", Color3.fromRGB(60, 60, 60))
		button.BorderColor3 = themeColor("Outline2", Color3.fromRGB(55, 55, 55))
		button.Font = Enum.Font.SourceSans
		button.TextColor3 = themeColor("Text", Color3.fromRGB(255, 255, 255))
		button.TextSize = 14
		button.MouseEnter:Connect(function()
			button.BackgroundColor3 = themeColor("ButtonHover", Color3.fromRGB(68, 68, 68))
		end)
		button.MouseLeave:Connect(function()
			button.BackgroundColor3 = themeColor("Button", Color3.fromRGB(60, 60, 60))
		end)
	end

	local function createButton(parent, text, position, size)
		local button = make("TextButton", {
			Text = text,
			Position = position,
			Size = size,
			BorderSizePixel = 1,
			ZIndex = 3
		}, parent)
		styleButton(button)
		return button
	end

	local function isRemote(object)
		if typeof(object) ~= "Instance" then
			return false
		end

		return object:IsA("RemoteEvent") or object:IsA("RemoteFunction")
	end

	local function getPath(object)
		local ok, path = pcall(Explorer.GetInstancePath, object)
		if ok and type(path) == "string" then
			return path
		end

		local fallbackOk, fallbackPath = pcall(object.GetFullName, object)
		if fallbackOk and type(fallbackPath) == "string" then
			return fallbackPath
		end

		return tostring(object)
	end

	local function getAttributeCount(object)
		local ok, attributes = pcall(object.GetAttributes, object)
		if not ok or type(attributes) ~= "table" then
			return 0
		end

		local count = 0
		for _ in pairs(attributes) do
			count += 1
		end
		return count
	end

	local function updateDetails()
		local object = selectedRemote
		local valid = object and remoteSet[object] and isRemote(object)

		if not valid then
			selectedRemote = nil
			selectedPath = ""
			detailsTitle.Text = "No remote selected"
			detailsPath.Text = "Select a remote from the list to view its metadata."
			detailsMeta.Text = ""
			viewButton.Active = false
			copyButton.Active = false
			viewButton.TextTransparency = 0.45
			copyButton.TextTransparency = 0.45
			return
		end

		selectedPath = getPath(object)
		detailsTitle.Text = object.Name .. "  [" .. object.ClassName .. "]"
		detailsPath.Text = selectedPath

		local parentClass = object.Parent and object.Parent.ClassName or "None (nil parent)"
		detailsMeta.Text = ("Parent: %s    Attributes: %d"):format(parentClass, getAttributeCount(object))
		viewButton.Active = true
		copyButton.Active = true
		viewButton.TextTransparency = 0
		copyButton.TextTransparency = 0
	end

	local function makeRow(entry, index)
		local isSelected = entry.Object == selectedRemote
		local row = make("TextButton", {
			Name = "RemoteEntry",
			AutoButtonColor = false,
			BackgroundColor3 = isSelected
				and themeColor("ListSelection", Color3.fromRGB(11, 90, 175))
				or themeColor("Main1", Color3.fromRGB(52, 52, 52)),
			BorderColor3 = themeColor("Outline1", Color3.fromRGB(33, 33, 33)),
			BorderSizePixel = 1,
			Size = UDim2.new(1, -6, 0, 42),
			LayoutOrder = index,
			Text = "",
			ZIndex = 2
		}, listFrame)

		make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 0, 2),
			Size = UDim2.new(0.67, -10, 0, 18),
			Font = Enum.Font.SourceSans,
			Text = entry.Object.Name,
			TextColor3 = themeColor("Text", Color3.fromRGB(255, 255, 255)),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3
		}, row)

		make("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -8, 0, 2),
			Size = UDim2.new(0.3, 0, 0, 18),
			Font = Enum.Font.SourceSans,
			Text = entry.ClassName,
			TextColor3 = entry.ClassName == "RemoteEvent"
				and Color3.fromRGB(125, 205, 255)
				or Color3.fromRGB(220, 180, 255),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3
		}, row)

		make("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 0, 20),
			Size = UDim2.new(1, -16, 0, 18),
			Font = Enum.Font.SourceSans,
			Text = entry.Path,
			TextColor3 = themeColor("PlaceholderText", Color3.fromRGB(150, 150, 150)),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 3
		}, row)

		row.MouseButton1Click:Connect(function()
			selectedRemote = entry.Object
			updateDetails()
			for _, child in ipairs(listFrame:GetChildren()) do
				if child:IsA("TextButton") and child.Name == "RemoteEntry" then
					child.BackgroundColor3 = child == row
						and themeColor("ListSelection", Color3.fromRGB(11, 90, 175))
						or themeColor("Main1", Color3.fromRGB(52, 52, 52))
				end
			end
		end)
	end

	local function render()
		if not listFrame then
			return
		end

		local query = searchBox.Text:lower()
		local entries = {}

		for object in pairs(remoteSet) do
			if isRemote(object) then
				local className = object.ClassName
				local filterMatches = activeFilter == "All" or activeFilter == className
				if filterMatches then
					local path = getPath(object)
					local name = object.Name
					local haystack = (name .. " " .. className .. " " .. path):lower()
					if query == "" or string.find(haystack, query, 1, true) then
						entries[#entries + 1] = {
							Object = object,
							Name = name,
							ClassName = className,
							Path = path
						}
					end
				end
			end
		end

		table.sort(entries, function(a, b)
				if a.Path == b.Path then
					return a.Name:lower() < b.Name:lower()
				end
				return a.Path:lower() < b.Path:lower()
			end)

			for _, child in ipairs(listFrame:GetChildren()) do
				if child ~= listLayout then
					child:Destroy()
				end
			end

			local totalMatches = #entries
			local shown = math.min(totalMatches, maxRows)

			for index = 1, shown do
				makeRow(entries[index], index)
			end

			if totalMatches == 0 then
				local empty = make("TextLabel", {
					Name = "EmptyState",
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -12, 0, 38),
					Font = Enum.Font.SourceSans,
					Text = "No remotes match this filter.",
					TextColor3 = themeColor("PlaceholderText", Color3.fromRGB(150, 150, 150)),
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Center,
					LayoutOrder = 1,
					ZIndex = 2
				}, listFrame)
			end

			local totalRemotes = 0
			for _ in pairs(remoteSet) do
				totalRemotes += 1
			end

			local summary = ("%d remotes found  |  %d match"):format(totalRemotes, totalMatches)
			if totalMatches ~= 1 then
				summary ..= "es"
			end
			if totalMatches > shown then
				summary ..= ("  |  showing first %d; narrow your search to see more"):format(shown)
			end
			statusLabel.Text = summary
			updateDetails()
	end

	local function queueRender()
		if renderQueued then
			return
		end

		renderQueued = true
		task.delay(0.08, function()
			renderQueued = false
			render()
		end)
	end

	local function refreshInventory()
		statusLabel.Text = "Scanning the game for remotes..."
		local ok, started = pcall(Explorer.ScanRemoteInstances,
			function(remotes, scannedCount)
				local refreshed = {}
				for _, object in ipairs(remotes) do
					if isRemote(object) and object.Parent then
						refreshed[object] = true
					end
				end

				-- Preserve remotes discovered by live DescendantAdded events while
				-- the scan was running, while dropping anything already removed.
				for object in pairs(remoteSet) do
					if object.Parent and isRemote(object) then
						refreshed[object] = true
					end
				end
				remoteSet = refreshed

				if selectedRemote and not remoteSet[selectedRemote] then
					selectedRemote = nil
				end
				statusLabel.Text = ("Scanned %d instances."):format(scannedCount)
				render()
			end,
			function(scannedCount)
				statusLabel.Text = ("Scanning... %d instances checked"):format(scannedCount)
			end
		)

		if not ok or not started then
			statusLabel.Text = "Could not start the remote inventory scan."
		end
	end

	local function setFilter(filterName)
		activeFilter = filterName
		for name, button in pairs(filterButtons) do
			button.BackgroundColor3 = name == activeFilter
				and themeColor("ListSelection", Color3.fromRGB(11, 90, 175))
				or themeColor("Button", Color3.fromRGB(60, 60, 60))
		end
		render()
	end

	RemoteBrowser.Init = function()
		window = Lib.Window.new()
		window:SetTitle("Remote Browser")
		window:Resize(590, 420)
		RemoteBrowser.Window = window

		local content = window.GuiElems.Content
		searchBox = make("TextBox", {
			Name = "Search",
			BackgroundColor3 = themeColor("TextBox", Color3.fromRGB(38, 38, 38)),
			BorderColor3 = themeColor("Outline3", Color3.fromRGB(30, 30, 30)),
			ClearTextOnFocus = false,
			Position = UDim2.new(0, 8, 0, 8),
			Size = UDim2.new(1, -100, 0, 24),
			Font = Enum.Font.SourceSans,
			PlaceholderText = "Search name, class, or path...",
			PlaceholderColor3 = themeColor("PlaceholderText", Color3.fromRGB(150, 150, 150)),
			Text = "",
			TextColor3 = themeColor("Text", Color3.fromRGB(255, 255, 255)),
			TextSize = 14,
			ZIndex = 3
		}, content)

		refreshButton = createButton(
			content,
			"Refresh",
			UDim2.new(1, -84, 0, 8),
			UDim2.new(0, 76, 0, 24)
		)
		refreshButton.MouseButton1Click:Connect(refreshInventory)

		local filterY = 38
		local filterSpecs = {
			{"All", 0, 54},
			{"RemoteEvent", 60, 108},
			{"RemoteFunction", 174, 126}
		}
		for _, spec in ipairs(filterSpecs) do
			local name, x, width = spec[1], spec[2], spec[3]
			local button = createButton(
				content,
				name,
				UDim2.new(0, 8 + x, 0, filterY),
				UDim2.new(0, width, 0, 22)
			)
			filterButtons[name] = button
			button.MouseButton1Click:Connect(function()
				setFilter(name)
			end)
		end

		statusLabel = make("TextLabel", {
			Name = "Summary",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 0, 64),
			Size = UDim2.new(1, -16, 0, 17),
			Font = Enum.Font.SourceSans,
			Text = "Building remote inventory...",
			TextColor3 = themeColor("PlaceholderText", Color3.fromRGB(150, 150, 150)),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2
		}, content)

		listFrame = make("ScrollingFrame", {
			Name = "RemoteList",
			BackgroundColor3 = themeColor("Main2", Color3.fromRGB(45, 45, 45)),
			BorderColor3 = themeColor("Outline1", Color3.fromRGB(33, 33, 33)),
			BorderSizePixel = 1,
			Position = UDim2.new(0, 8, 0, 84),
			Size = UDim2.new(1, -16, 1, -174),
			CanvasSize = UDim2.new(0, 0, 0, 0),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 7,
			ScrollBarImageColor3 = themeColor("Outline2", Color3.fromRGB(55, 55, 55)),
			ScrollingDirection = Enum.ScrollingDirection.Y,
			ZIndex = 1
		}, content)

		listLayout = make("UIListLayout", {
			Padding = UDim.new(0, 3),
			SortOrder = Enum.SortOrder.LayoutOrder
		}, listFrame)

		detailsTitle = make("TextLabel", {
			Name = "SelectedTitle",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 1, -82),
			Size = UDim2.new(1, -16, 0, 18),
			Font = Enum.Font.SourceSansBold,
			Text = "No remote selected",
			TextColor3 = themeColor("Text", Color3.fromRGB(255, 255, 255)),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2
		}, content)

		detailsPath = make("TextLabel", {
			Name = "SelectedPath",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 1, -62),
			Size = UDim2.new(1, -16, 0, 17),
			Font = Enum.Font.SourceSans,
			Text = "Select a remote from the list to view its metadata.",
			TextColor3 = themeColor("PlaceholderText", Color3.fromRGB(150, 150, 150)),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2
		}, content)

		detailsMeta = make("TextLabel", {
			Name = "SelectedMetadata",
			BackgroundTransparency = 1,
			Position = UDim2.new(0, 8, 1, -40),
			Size = UDim2.new(0.5, -12, 0, 18),
			Font = Enum.Font.SourceSans,
			Text = "",
			TextColor3 = themeColor("PlaceholderText", Color3.fromRGB(150, 150, 150)),
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
			ZIndex = 2
		}, content)

		viewButton = createButton(
			content,
			"Select in Explorer",
			UDim2.new(1, -188, 1, -42),
			UDim2.new(0, 122, 0, 24)
		)
		copyButton = createButton(
			content,
			"Copy Path",
			UDim2.new(1, -60, 1, -42),
			UDim2.new(0, 52, 0, 24)
		)

		viewButton.MouseButton1Click:Connect(function()
			if not selectedRemote then
				return
			end

			local ok, selected = pcall(Explorer.SelectObj, selectedRemote)
			if not ok then
				statusLabel.Text = "Explorer navigation failed: " .. tostring(selected)
			elseif selected then
				statusLabel.Text = "Selected " .. selectedRemote.Name .. " in Explorer."
			else
				statusLabel.Text = "That remote is no longer indexed by Explorer."
			end
		end)

		copyButton.MouseButton1Click:Connect(function()
			if not selectedRemote then
				return
			end

			if type(env.setclipboard) ~= "function" then
				statusLabel.Text = "Clipboard is not supported by this executor."
				return
			end

			local ok, err = pcall(env.setclipboard, selectedPath)
			statusLabel.Text = ok and "Remote path copied." or ("Clipboard failed: " .. tostring(err))
		end)

		searchBox:GetPropertyChangedSignal("Text"):Connect(render)

		for name, button in pairs(filterButtons) do
			button.MouseLeave:Connect(function()
				button.BackgroundColor3 = name == activeFilter
					and themeColor("ListSelection", Color3.fromRGB(11, 90, 175))
					or themeColor("Button", Color3.fromRGB(60, 60, 60))
			end)
		end
		setFilter("All")
		statusLabel.Text = "Press Refresh to scan the current game for remotes."

		table.insert(connections, game.DescendantAdded:Connect(function(object)
			if isRemote(object) then
				remoteSet[object] = true
				queueRender()
			end
		end))

		table.insert(connections, game.DescendantRemoving:Connect(function(object)
			if remoteSet[object] then
				remoteSet[object] = nil
				if selectedRemote == object then
					selectedRemote = nil
				end
				queueRender()
			end
		end))
	end

	RemoteBrowser.Refresh = refreshInventory

	return RemoteBrowser
end

return {InitDeps = initDeps, InitAfterMain = initAfterMain, Main = main}
