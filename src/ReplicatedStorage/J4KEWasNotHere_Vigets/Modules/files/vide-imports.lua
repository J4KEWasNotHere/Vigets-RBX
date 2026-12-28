--!strict
-- Which functions each Vide version exports (from centau/vide tags).
-- `create` is left out because generated components always import it.
-- When Vide gets a new release, add it to VERSION_ORDER.

local VERSION_ORDER = { "0.1", "0.1.1", "0.2.0", "0.3.0", "0.3.1", "0.4.0", "0.4.1" }

-- In the order they appear in the settings
local FUNCTIONS: { { Name: string, Since: string } } = {
	-- core
	{ Name = "root", Since = "0.1" },
	{ Name = "mount", Since = "0.1" },
	{ Name = "source", Since = "0.1" },
	{ Name = "effect", Since = "0.1" },
	{ Name = "derive", Since = "0.1" },
	{ Name = "switch", Since = "0.1" },
	{ Name = "show", Since = "0.1" },
	{ Name = "indexes", Since = "0.1" },
	{ Name = "values", Since = "0.1" },
	-- util
	{ Name = "cleanup", Since = "0.1" },
	{ Name = "untrack", Since = "0.1" },
	{ Name = "read", Since = "0.1" },
	{ Name = "batch", Since = "0.2.0" },
	{ Name = "context", Since = "0.3.0" },
	-- animations and actions
	{ Name = "spring", Since = "0.1" },
	{ Name = "action", Since = "0.1" },
	{ Name = "changed", Since = "0.1" },
	-- other
	{ Name = "apply", Since = "0.1" },
	{ Name = "step", Since = "0.1" },
}

local Versions: { [string]: { [string]: boolean } } = {}
for index, version in VERSION_ORDER do
	local available = {}
	for _, info in FUNCTIONS do
		if (table.find(VERSION_ORDER, info.Since) :: number) <= index then
			available[info.Name] = true
		end
	end
	Versions[version] = available
end

local Imports = { Functions = FUNCTIONS, Versions = Versions }

-- Returns the `local x = Vide.x` lines for the selected functions.
-- `vide` is the required library, or nil if it could not be located.
function Imports.build(selected: { [string]: boolean }, vide: any): (string, { string })
	local version: string? = nil
	if vide and rawget(vide, "version") then
		local v = rawget(vide, "version")
		version = `{v.major}.{v.minor}.{v.patch}`
	end
	local known = if version then Versions[version] else nil

	local lines, skipped = {}, {}
	for _, info in FUNCTIONS do
		local name = info.Name
		if not selected[name] then
			continue
		end

		-- Unlisted or unversioned Vide: check the library itself
		local available = true
		if known then
			available = known[name] == true
		elseif vide then
			available = rawget(vide, name) ~= nil
		end

		if available then
			table.insert(lines, `local {name} = Vide.{name}`)
		else
			table.insert(skipped, name)
		end
	end

	return table.concat(lines, "\n"), skipped
end

return Imports
