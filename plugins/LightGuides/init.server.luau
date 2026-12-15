--!strict
--[[
    Rustudio Built-in Suite: Light Guides
    Draws 3D WireframeHandleAdornment range & cone guides for selected
    PointLight, SpotLight, and SurfaceLight instances.
]]

local CoreGui = game:GetService("CoreGui")
local Selection = game:GetService("Selection")

local CIRCLE_SEGMENTS = 36

local toolbar = plugin:CreateToolbar("lightGuides")
local toggleButton = toolbar:CreateButton(
	"LightGuides",
	"Show 3D range and cone guides for selected lights",
	"",
	"Light Guides"
)
toggleButton.ClickableWhenViewportHidden = true

local enabled = true
toggleButton:SetActive(true)

local container = Instance.new("Folder")
container.Name = "RustudioLightGuides"
container.Parent = CoreGui

local propConns: { RBXScriptConnection } = {}

local function clearGuides()
	for _, cn in propConns do
		cn:Disconnect()
	end
	table.clear(propConns)
	container:ClearAllChildren()
end

local function basisForNormal(normal: Vector3): (Vector3, Vector3)
	local up = if math.abs(normal.Y) > 0.99 then Vector3.zAxis else Vector3.yAxis
	local right = normal:Cross(up).Unit
	local orthoUp = right:Cross(normal).Unit
	return right, orthoUp
end

local function addCircle(wf: WireframeHandleAdornment, center: Vector3, uAxis: Vector3, vAxis: Vector3, radius: number)
	if radius <= 0.001 then
		return
	end
	local pts = table.create(CIRCLE_SEGMENTS)
	for i = 0, CIRCLE_SEGMENTS - 1 do
		local a = (i / CIRCLE_SEGMENTS) * math.pi * 2
		pts[i + 1] = center + uAxis * (math.cos(a) * radius) + vAxis * (math.sin(a) * radius)
	end
	wf:AddPath(pts, true)
end

local function resolveAdornee(light: Light): (BasePart?, CFrame)
	local parent = light.Parent
	if not parent then
		return nil, CFrame.new()
	end
	if parent:IsA("BasePart") then
		return parent, CFrame.new()
	end
	if parent:IsA("Attachment") then
		local part = parent.Parent
		if part and part:IsA("BasePart") then
			return part, parent.CFrame
		end
	end
	return nil, CFrame.new()
end

local function buildLightGuide(light: Light)
	local adornee, localCf = resolveAdornee(light)
	if not adornee then
		return
	end

	local range = math.max(0, light.Range)
	if range <= 0.01 then
		return
	end

	local wf = Instance.new("WireframeHandleAdornment")
	wf.Name = light.Name .. "_Guide"
	wf.Adornee = adornee
	wf.CFrame = localCf
	wf.Color3 = light.Color
	wf.Transparency = if light.Enabled then 0.25 else 0.7
	wf.AlwaysOnTop = false
	wf.Parent = container

	if light:IsA("PointLight") then
		addCircle(wf, Vector3.zero, Vector3.xAxis, Vector3.yAxis, range)
		addCircle(wf, Vector3.zero, Vector3.xAxis, Vector3.zAxis, range)
		addCircle(wf, Vector3.zero, Vector3.yAxis, Vector3.zAxis, range)
	elseif light:IsA("SpotLight") then
		local dir = Vector3.fromNormalId(light.Face)
		local right, up = basisForNormal(dir)
		local halfRad = math.rad(math.clamp(light.Angle, 1, 179) * 0.5)
		local dist = range * math.cos(halfRad)
		local rad = range * math.sin(halfRad)
		local capCenter = dir * dist

		addCircle(wf, capCenter, right, up, rad)
		addCircle(wf, capCenter * 0.5, right, up, rad * 0.5)

		local lines = {}
		for i = 0, 7 do
			local a = (i / 8) * math.pi * 2
			local p = capCenter + right * (math.cos(a) * rad) + up * (math.sin(a) * rad)
			table.insert(lines, Vector3.zero)
			table.insert(lines, p)
		end
		wf:AddLines(lines)
	elseif light:IsA("SurfaceLight") then
		local dir = Vector3.fromNormalId(light.Face)
		local right, up = basisForNormal(dir)
		local halfRad = math.rad(math.clamp(light.Angle, 0, 178) * 0.5)
		local spread = range * math.tan(halfRad)

		local hx, hy, hz = 0.5, 0.5, 0.5
		if localCf == CFrame.new() then
			local sz = adornee.Size
			hx = math.abs(right:Dot(sz)) * 0.5
			hy = math.abs(up:Dot(sz)) * 0.5
			hz = math.abs(dir:Dot(sz)) * 0.5
		else
			hx, hy, hz = 0.5, 0.5, 0
		end

		local c0 = dir * hz
		local c1 = dir * (hz + range)
		local ox, oy = hx + spread, hy + spread

		local nearPts = {
			c0 + right * hx + up * hy,
			c0 - right * hx + up * hy,
			c0 - right * hx - up * hy,
			c0 + right * hx - up * hy,
		}
		local farPts = {
			c1 + right * ox + up * oy,
			c1 - right * ox + up * oy,
			c1 - right * ox - up * oy,
			c1 + right * ox - up * oy,
		}

		wf:AddPath(nearPts, true)
		wf:AddPath(farPts, true)
		wf:AddLines({
			nearPts[1], farPts[1],
			nearPts[2], farPts[2],
			nearPts[3], farPts[3],
			nearPts[4], farPts[4],
		})
	end
end

local refreshQueued = false
local refresh: () -> ()

local function scheduleRefresh()
	if refreshQueued then
		return
	end
	refreshQueued = true
	task.defer(function()
		refreshQueued = false
		refresh()
	end)
end

function refresh()
	clearGuides()
	if not enabled then
		return
	end

	local seen: { [Light]: boolean } = {}
	local lights: { Light } = {}

	local function collect(inst: Instance)
		if inst:IsA("Light") and not seen[inst] then
			seen[inst] = true
			table.insert(lights, inst)
		end
	end

	for _, inst in Selection:Get() do
		collect(inst)
		if inst:IsA("Attachment") then
			for _, child in inst:GetChildren() do
				collect(child)
			end
		end
	end

	for _, light in lights do
		buildLightGuide(light)
		table.insert(propConns, light.Changed:Connect(scheduleRefresh))
		local parent = light.Parent
		if parent then
			table.insert(propConns, parent.Changed:Connect(scheduleRefresh))
		end
	end
end

toggleButton.Click:Connect(function()
	enabled = not enabled
	toggleButton:SetActive(enabled)
	refresh()
end)

local selCn = Selection.SelectionChanged:Connect(scheduleRefresh)
refresh()

plugin.Unloading:Connect(function()
	selCn:Disconnect()
	clearGuides()
	container:Destroy()
end)
