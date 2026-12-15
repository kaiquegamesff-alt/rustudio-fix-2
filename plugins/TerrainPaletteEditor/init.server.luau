--!strict
--[[
    Rustudio Built-in Suite: Terrain Palette Editor (Luau / Vide)
    Edits Terrain.MaterialColors per material with RGB, Hex, and Reset.
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")

local Vide = require(script.Parent.Packages.Vide)
local StudioTheme = require(script.Parent.Packages.StudioTheme)

local create = Vide.create
local source = Vide.source
local show = Vide.show
local values = Vide.values
local changed = Vide.changed
local effect = Vide.effect

type MaterialEntry = {
	name: string,
	mat: Enum.Material,
	defaultColor: Color3,
}

local MATERIALS: { MaterialEntry } = {
	{ name = "Grass", mat = Enum.Material.Grass, defaultColor = Color3.fromRGB(106, 127, 63) },
	{ name = "LeafyGrass", mat = Enum.Material.LeafyGrass, defaultColor = Color3.fromRGB(115, 132, 74) },
	{ name = "Sand", mat = Enum.Material.Sand, defaultColor = Color3.fromRGB(143, 126, 95) },
	{ name = "Rock", mat = Enum.Material.Rock, defaultColor = Color3.fromRGB(102, 108, 111) },
	{ name = "Ground", mat = Enum.Material.Ground, defaultColor = Color3.fromRGB(102, 92, 59) },
	{ name = "Mud", mat = Enum.Material.Mud, defaultColor = Color3.fromRGB(58, 46, 36) },
	{ name = "Snow", mat = Enum.Material.Snow, defaultColor = Color3.fromRGB(195, 199, 218) },
	{ name = "Ice", mat = Enum.Material.Ice, defaultColor = Color3.fromRGB(129, 194, 224) },
	{ name = "Glacier", mat = Enum.Material.Glacier, defaultColor = Color3.fromRGB(101, 176, 234) },
	{ name = "Slate", mat = Enum.Material.Slate, defaultColor = Color3.fromRGB(63, 127, 107) },
	{ name = "Basalt", mat = Enum.Material.Basalt, defaultColor = Color3.fromRGB(30, 30, 37) },
	{ name = "Limestone", mat = Enum.Material.Limestone, defaultColor = Color3.fromRGB(206, 173, 148) },
	{ name = "Sandstone", mat = Enum.Material.Sandstone, defaultColor = Color3.fromRGB(137, 90, 71) },
	{ name = "Asphalt", mat = Enum.Material.Asphalt, defaultColor = Color3.fromRGB(115, 123, 107) },
	{ name = "Pavement", mat = Enum.Material.Pavement, defaultColor = Color3.fromRGB(148, 148, 140) },
	{ name = "Cobblestone", mat = Enum.Material.Cobblestone, defaultColor = Color3.fromRGB(132, 123, 90) },
	{ name = "Brick", mat = Enum.Material.Brick, defaultColor = Color3.fromRGB(138, 86, 62) },
	{ name = "Concrete", mat = Enum.Material.Concrete, defaultColor = Color3.fromRGB(127, 102, 63) },
	{ name = "WoodPlanks", mat = Enum.Material.WoodPlanks, defaultColor = Color3.fromRGB(139, 109, 79) },
	{ name = "CrackedLava", mat = Enum.Material.CrackedLava, defaultColor = Color3.fromRGB(232, 156, 74) },
	{ name = "Salt", mat = Enum.Material.Salt, defaultColor = Color3.fromRGB(198, 189, 181) },
}

local toolbar = plugin:CreateToolbar("terrainPalette")
local toggleButton = toolbar:CreateButton(
	"TerrainPalette",
	"Edit Terrain MaterialColors",
	"",
	"Terrain Palette"
)
toggleButton.ClickableWhenViewportHidden = true

local widget = plugin:CreateDockWidgetPluginGui(
	"TerrainPaletteEditor",
	DockWidgetPluginGuiInfo.new(Enum.InitialDockState.Right, false, false, 320, 480, 240, 300)
)
widget.Title = "Terrain Palette"
widget.Name = "RustudioTerrainPaletteEditor"

local C_BG = StudioTheme.color(Enum.StudioStyleGuideColor.MainBackground)
local C_HEADER = StudioTheme.color(Enum.StudioStyleGuideColor.Titlebar)
local C_INPUT = StudioTheme.color(Enum.StudioStyleGuideColor.InputFieldBackground)
local C_BORDER = StudioTheme.color(Enum.StudioStyleGuideColor.Border)
local C_TEXT = StudioTheme.color(Enum.StudioStyleGuideColor.MainText)
local C_DIM = StudioTheme.color(Enum.StudioStyleGuideColor.DimmedText)
local C_BUTTON = StudioTheme.color(Enum.StudioStyleGuideColor.Button)
local C_SELECTED = StudioTheme.color(Enum.StudioStyleGuideColor.TableItem, Enum.StudioStyleGuideModifier.Selected)
local C_BLUE = Color3.fromRGB(0, 162, 255)
local C_SCROLL = StudioTheme.color(Enum.StudioStyleGuideColor.ScrollBar)

local searchQuery = source("")
local selectedName = source("Grass")
local currentColor = source(Color3.fromRGB(106, 127, 63))
local hexText = source("#6A7F3F")
local refreshTick = source(0)

local function toHex(c: Color3): string
	local r = math.clamp(math.round(c.R * 255), 0, 255)
	local g = math.clamp(math.round(c.G * 255), 0, 255)
	local b = math.clamp(math.round(c.B * 255), 0, 255)
	return string.format("#%02X%02X%02X", r, g, b)
end

local function findEntry(name: string): MaterialEntry
	for _, entry in MATERIALS do
		if entry.name == name then
			return entry
		end
	end
	return MATERIALS[1]
end

local function readTerrainColor(entry: MaterialEntry): Color3
	local terrain = workspace.Terrain
	if terrain then
		local ok, col = pcall(function()
			return terrain:GetMaterialColor(entry.mat)
		end)
		if ok and typeof(col) == "Color3" then
			return col
		end
	end
	return entry.defaultColor
end

local function applyColor(entry: MaterialEntry, col: Color3)
	local terrain = workspace.Terrain
	if not terrain then
		return
	end
	pcall(function()
		terrain:SetMaterialColor(entry.mat, col)
		ChangeHistoryService:SetWaypoint("Terrain Material Color: " .. entry.name)
	end)
	currentColor(col)
	hexText(toHex(col))
	refreshTick(refreshTick() + 1)
end

local function syncSelectedColor()
	local entry = findEntry(selectedName())
	local col = readTerrainColor(entry)
	currentColor(col)
	hexText(toHex(col))
end

local function adjustChannel(channel: "R" | "G" | "B", delta: number)
	local entry = findEntry(selectedName())
	local c = currentColor()
	local r = math.clamp(math.round(c.R * 255) + (if channel == "R" then delta else 0), 0, 255)
	local g = math.clamp(math.round(c.G * 255) + (if channel == "G" then delta else 0), 0, 255)
	local b = math.clamp(math.round(c.B * 255) + (if channel == "B" then delta else 0), 0, 255)
	applyColor(entry, Color3.fromRGB(r, g, b))
end

local function resetSelected()
	local entry = findEntry(selectedName())
	applyColor(entry, entry.defaultColor)
end

local function resetAll()
	local terrain = workspace.Terrain
	if not terrain then
		return
	end
	for _, entry in MATERIALS do
		pcall(function()
			terrain:SetMaterialColor(entry.mat, entry.defaultColor)
		end)
	end
	pcall(function()
		ChangeHistoryService:SetWaypoint("Reset All Terrain Material Colors")
	end)
	syncSelectedColor()
	refreshTick(refreshTick() + 1)
end

local filteredMaterials = function(): { MaterialEntry }
	local _ = refreshTick()
	local q = string.lower(searchQuery())
	if q == "" then
		return MATERIALS
	end
	local out = {}
	for _, entry in MATERIALS do
		if string.find(string.lower(entry.name), q, 1, true) then
			table.insert(out, entry)
		end
	end
	return out
end

local function channelRow(channel: "R" | "G" | "B", labelText: string)
	local function makeStepBtn(text: string, delta: number, order: number)
		return create("TextButton")({
			Size = UDim2.new(0, 34, 0, 24),
			BackgroundColor3 = C_BUTTON,
			BorderColor3 = C_BORDER,
			TextColor3 = C_TEXT,
			Font = Enum.Font.SourceSansBold,
			TextSize = 13,
			Text = text,
			LayoutOrder = order,
			MouseButton1Click = function()
				adjustChannel(channel, delta)
			end,
			create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
		})
	end

	return create("Frame")({
		Size = UDim2.new(1, 0, 0, 26),
		BackgroundTransparency = 1,
		create("UIListLayout")({
			FillDirection = Enum.FillDirection.Horizontal,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 4),
		}),
		create("TextLabel")({
			Size = UDim2.new(0, 20, 1, 0),
			BackgroundTransparency = 1,
			TextColor3 = C_TEXT,
			Font = Enum.Font.SourceSansBold,
			TextSize = 14,
			Text = labelText,
			LayoutOrder = 1,
		}),
		makeStepBtn("-10", -10, 2),
		makeStepBtn("-1", -1, 3),
		create("TextLabel")({
			Size = UDim2.new(0, 38, 1, 0),
			BackgroundColor3 = C_INPUT,
			TextColor3 = C_TEXT,
			Font = Enum.Font.SourceSansBold,
			TextSize = 14,
			LayoutOrder = 4,
			Text = function()
				local c = currentColor()
				local v = if channel == "R" then c.R elseif channel == "G" then c.G else c.B
				return tostring(math.clamp(math.round(v * 255), 0, 255))
			end,
			create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
		}),
		makeStepBtn("+1", 1, 5),
		makeStepBtn("+10", 10, 6),
	})
end

local rootUnmount: (() -> ())? = nil

local function mountUI()
	if rootUnmount then
		return
	end
	syncSelectedColor()
	rootUnmount = Vide.mount(function()
		return create("Frame")({
			Size = UDim2.fromScale(1, 1),
			BackgroundColor3 = C_BG,
			BorderSizePixel = 0,
			create("UIPadding")({
				PaddingTop = UDim.new(0, 8),
				PaddingBottom = UDim.new(0, 8),
				PaddingLeft = UDim.new(0, 8),
				PaddingRight = UDim.new(0, 8),
			}),
			create("UIListLayout")({
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),

			-- Top search + Reset All
			create("Frame")({
				Size = UDim2.new(1, 0, 0, 28),
				BackgroundTransparency = 1,
				LayoutOrder = 1,
				create("UIListLayout")({
					FillDirection = Enum.FillDirection.Horizontal,
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
				create("TextBox")({
					Size = UDim2.new(1, -86, 1, 0),
					BackgroundColor3 = C_INPUT,
					BorderColor3 = C_BORDER,
					TextColor3 = C_TEXT,
					PlaceholderColor3 = C_DIM,
					PlaceholderText = "Search material...",
					Text = "",
					ClearTextOnFocus = false,
					Font = Enum.Font.SourceSans,
					TextSize = 14,
					TextXAlignment = Enum.TextXAlignment.Left,
					LayoutOrder = 1,
					changed("Text", function(t)
						searchQuery(t)
					end),
					create("UIPadding")({ PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
					create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
				}),
				create("TextButton")({
					Size = UDim2.new(0, 80, 1, 0),
					BackgroundColor3 = C_BUTTON,
					BorderColor3 = C_BORDER,
					TextColor3 = C_TEXT,
					Font = Enum.Font.SourceSansBold,
					TextSize = 13,
					Text = "Reset All",
					LayoutOrder = 2,
					MouseButton1Click = resetAll,
					create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
				}),
			}),

			-- Material list
			create("ScrollingFrame")({
				Size = UDim2.new(1, 0, 1, -210),
				BackgroundColor3 = C_HEADER,
				BorderColor3 = C_BORDER,
				ScrollBarThickness = 6,
				ScrollBarImageColor3 = C_SCROLL,
				CanvasSize = UDim2.fromOffset(0, 0),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				LayoutOrder = 2,
				create("UIListLayout")({
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 2),
				}),
				create("UIPadding")({
					PaddingTop = UDim.new(0, 4),
					PaddingBottom = UDim.new(0, 4),
					PaddingLeft = UDim.new(0, 4),
					PaddingRight = UDim.new(0, 4),
				}),
				values(filteredMaterials, function(entry: MaterialEntry)
					return create("TextButton")({
						Size = UDim2.new(1, 0, 0, 30),
						BorderSizePixel = 0,
						Text = "",
						BackgroundColor3 = function()
							return if selectedName() == entry.name then C_SELECTED() else C_BG()
						end,
						MouseButton1Click = function()
							selectedName(entry.name)
							syncSelectedColor()
						end,
						create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
						create("Frame")({
							Size = UDim2.new(0, 20, 0, 20),
							Position = UDim2.new(0, 6, 0.5, -10),
							BorderColor3 = C_BORDER,
							BackgroundColor3 = function()
								local _ = refreshTick()
								return readTerrainColor(entry)
							end,
							create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
						}),
						create("TextLabel")({
							Size = UDim2.new(1, -34, 1, 0),
							Position = UDim2.new(0, 34, 0, 0),
							BackgroundTransparency = 1,
							TextColor3 = C_TEXT,
							Font = Enum.Font.SourceSansSemibold,
							TextSize = 14,
							TextXAlignment = Enum.TextXAlignment.Left,
							Text = entry.name,
						}),
					})
				end),
			}),

			-- Editor panel for selected material
			create("Frame")({
				Size = UDim2.new(1, 0, 0, 168),
				BackgroundColor3 = C_HEADER,
				BorderColor3 = C_BORDER,
				LayoutOrder = 3,
				create("UICorner")({ CornerRadius = UDim.new(0, 6) }),
				create("UIPadding")({
					PaddingTop = UDim.new(0, 8),
					PaddingBottom = UDim.new(0, 8),
					PaddingLeft = UDim.new(0, 8),
					PaddingRight = UDim.new(0, 8),
				}),
				create("UIListLayout")({
					SortOrder = Enum.SortOrder.LayoutOrder,
					Padding = UDim.new(0, 6),
				}),
				create("Frame")({
					Size = UDim2.new(1, 0, 0, 28),
					BackgroundTransparency = 1,
					LayoutOrder = 1,
					create("Frame")({
						Size = UDim2.new(0, 28, 0, 28),
						BackgroundColor3 = currentColor,
						BorderColor3 = C_BORDER,
						create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
					}),
					create("TextLabel")({
						Size = UDim2.new(1, -120, 1, 0),
						Position = UDim2.new(0, 36, 0, 0),
						BackgroundTransparency = 1,
						TextColor3 = C_TEXT,
						Font = Enum.Font.SourceSansBold,
						TextSize = 15,
						TextXAlignment = Enum.TextXAlignment.Left,
						Text = selectedName,
					}),
					create("TextButton")({
						Size = UDim2.new(0, 80, 0, 26),
						Position = UDim2.new(1, -80, 0, 1),
						BackgroundColor3 = C_BLUE,
						BorderSizePixel = 0,
						TextColor3 = Color3.new(1, 1, 1),
						Font = Enum.Font.SourceSansBold,
						TextSize = 13,
						Text = "Reset",
						MouseButton1Click = resetSelected,
						create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
					}),
				}),
				channelRow("R", "R"),
				channelRow("G", "G"),
				channelRow("B", "B"),
				create("Frame")({
					Size = UDim2.new(1, 0, 0, 26),
					BackgroundTransparency = 1,
					LayoutOrder = 5,
					create("TextLabel")({
						Size = UDim2.new(0, 40, 1, 0),
						BackgroundTransparency = 1,
						TextColor3 = C_DIM,
						Font = Enum.Font.SourceSansBold,
						TextSize = 13,
						TextXAlignment = Enum.TextXAlignment.Left,
						Text = "Hex",
					}),
					create("TextBox")({
						Size = UDim2.new(1, -44, 1, 0),
						Position = UDim2.new(0, 44, 0, 0),
						BackgroundColor3 = C_INPUT,
						BorderColor3 = C_BORDER,
						TextColor3 = C_TEXT,
						Font = Enum.Font.Code,
						TextSize = 13,
						ClearTextOnFocus = false,
						Text = hexText,
						FocusLost = function(enterPressed)
							if not enterPressed then
								return
							end
							local ok, col = pcall(Color3.fromHex, hexText())
							if ok and typeof(col) == "Color3" then
								applyColor(findEntry(selectedName()), col)
							else
								hexText(toHex(currentColor()))
							end
						end,
						changed("Text", function(t)
							hexText(t)
						end),
						create("UIPadding")({ PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }),
						create("UICorner")({ CornerRadius = UDim.new(0, 4) }),
					}),
				}),
			}),
		})
	end, widget)
end

toggleButton.Click:Connect(function()
	widget.Enabled = not widget.Enabled
	if widget.Enabled then
		mountUI()
		syncSelectedColor()
	end
end)

widget:GetPropertyChangedSignal("Enabled"):Connect(function()
	toggleButton:SetActive(widget.Enabled)
	if widget.Enabled then
		mountUI()
		syncSelectedColor()
	end
end)

if widget.Enabled then
	mountUI()
end
