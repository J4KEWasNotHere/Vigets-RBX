--!strict
-- Adaptive property discovery: hand-written lists + ReflectionService.
-- Place in Modules/files/ next to vide-reader.lua.

local ReflectionService = game:GetService("ReflectionService")

local Known = require("../external/instance-properties") :: { [string]: { string } }

-- Not useful in generated code. Extend as you find noisy ones.
local EXCLUDE = { Name = true, Parent = true, Archivable = true }

-- Types that serializeValue() in vide-reader can write out correctly.
-- Only filters properties found by reflection, not your hand-written ones.
local SUPPORTED: { [string]: boolean } = {}
for _, t in
	string.split(
		"string number boolean EnumItem UDim UDim2 Vector2 Vector3 Color3 "
			.. "ColorSequence NumberSequence NumberRange Rect Font Instance CFrame BrickColor",
		" "
	)
do
	SUPPORTED[t] = true
end

local Resolver = {}
local cache: { [string]: { string } } = {}

function Resolver.getProperties(className: string): { string }
	if cache[className] then
		return cache[className]
	end

	local names = table.clone(Known[className] or {})
	local ok, reflected = pcall(function()
		return ReflectionService:GetPropertiesOfClass(className)
	end)

	if ok and reflected then
		for _, prop in reflected :: any do
			local deprecated = prop.Display and prop.Display.DeprecationMessage
			if
				prop.Serialized
				and not deprecated
				and prop.Permits.Read
				and prop.Permits.Write
				and not EXCLUDE[prop.Name]
				and not table.find(names, prop.Name)
			then
				table.insert(names, prop.Name)
			end
		end
	end

	cache[className] = names
	return names
end

-- What the generated code yields when a property is omitted
function Resolver.createBaseline(className: string, vide: any): Instance?
	if vide then
		local ok, inst = pcall(function()
			return vide.create(className)({})
		end)
		if ok then
			return inst
		end
	end
	local ok, inst = pcall(Instance.new, className :: any)
	return if ok then inst else nil
end

-- Returns only the properties that differ from the baseline
function Resolver.getChanged(instance: Instance, vide: any): { [string]: any }
	local changed = {}
	local baseline: any = Resolver.createBaseline(instance.ClassName, vide)

	local known = Known[instance.ClassName] or {}

	for _, name in Resolver.getProperties(instance.ClassName) do
		pcall(function()
			local value = (instance :: any)[name]
			local writable = table.find(known, name) or SUPPORTED[typeof(value)]
			if writable and (not baseline or value ~= baseline[name]) then
				changed[name] = value
			end
		end)
	end

	if baseline then
		baseline:Destroy()
	end
	return changed
end

return Resolver
