-- [ts]: Manifest.ts
local ____lualib = require("lualib_bundle") -- 1
local __TS__StringStartsWith = ____lualib.__TS__StringStartsWith -- 1
local __TS__StringEndsWith = ____lualib.__TS__StringEndsWith -- 1
local __TS__ArrayIsArray = ____lualib.__TS__ArrayIsArray -- 1
local __TS__ArrayIncludes = ____lualib.__TS__ArrayIncludes -- 1
local ____exports = {} -- 1
local ____Dora = require("Dora") -- 2
local App = ____Dora.App -- 2
local Content = ____Dora.Content -- 2
local json = ____Dora.json -- 2
local Path = ____Dora.Path -- 2
____exports.updatePlatformsForVersion = function(version) return ____exports.compareVersions(version, "v1.10.0") >= 0 and ({ -- 7
	"android", -- 8
	"windows-x64", -- 8
	"windows-x64-opengl", -- 8
	"windows-x64-msi", -- 8
	"windows-x64-opengl-msi", -- 8
	"macos-arm64" -- 8
}) or ({"android", "windows-x86", "macos-universal"}) end -- 8
____exports.updatePackageFilename = function(version, platform) return (__TS__StringStartsWith(platform, "linux-") or __TS__StringEndsWith(platform, "-msi")) and (((("dora-ssr-" .. version) .. "-") .. string.sub(platform, 1, -5)) .. ".") .. string.sub(platform, -3) or ((("dora-ssr-" .. version) .. "-") .. platform) .. ".zip" end -- 11
____exports.windowsUpdatePlatform = function(backend, msi) return ("windows-x64" .. (backend == "wgl" and "-opengl" or "")) .. (msi and "-msi" or "") end -- 16
____exports.isWindowsUpdatePlatform = function(platform) return __TS__StringStartsWith(platform, "windows-x64") end -- 19
local versionPattern = "^v%d+%.%d+%.%d+$" -- 44
local function matches(value, pattern) -- 45
	return (string.match(value, pattern)) ~= nil -- 45
end -- 45
local function isLowerHex(value, length) -- 46
	return #value == length and matches(value, "^[0-9a-f]+$") -- 46
end -- 46
local function hasOnlyKeys(value, allowed) -- 47
	for key in pairs(value) do -- 48
		local found = false -- 49
		for ____, allowedKey in ipairs(allowed) do -- 50
			if key == allowedKey then -- 50
				found = true -- 52
				break -- 53
			end -- 53
		end -- 53
		if not found then -- 53
			return false -- 56
		end -- 56
	end -- 56
	return true -- 58
end -- 47
local function parsePackage(value, platform, version, revision) -- 66
	if type(value) ~= "table" or value == nil then -- 66
		return {message = platform .. " package is missing"} -- 73
	end -- 73
	if not hasOnlyKeys(value, { -- 73
		"ref", -- 75
		"commit", -- 75
		"file", -- 75
		"size", -- 75
		"sha256", -- 75
		"github" -- 75
	}) then -- 75
		return {message = platform .. " package contains unsupported fields"} -- 76
	end -- 76
	local item = value -- 78
	if type(item.ref) ~= "string" or item.ref ~= (((("refs/tags/" .. version) .. "-") .. tostring(revision)) .. "-") .. platform then -- 78
		return {message = platform .. " package ref is invalid"} -- 81
	end -- 81
	if type(item.commit) ~= "string" or not isLowerHex(item.commit, 40) then -- 81
		return {message = platform .. " package commit is invalid"} -- 84
	end -- 84
	if type(item.file) ~= "string" or item.file ~= ____exports.updatePackageFilename(version, platform) or Path:getFilename(item.file) ~= item.file then -- 84
		return {message = platform .. " package file is invalid"} -- 89
	end -- 89
	if type(item.size) ~= "number" or item.size < 1 or item.size > 2 * 1024 * 1024 * 1024 then -- 89
		return {message = platform .. " package size is invalid"} -- 92
	end -- 92
	if type(item.sha256) ~= "string" or not isLowerHex(item.sha256, 64) then -- 92
		return {message = platform .. " package SHA-256 is invalid"} -- 95
	end -- 95
	local github = (("https://github.com/IppClub/Dora-SSR/releases/download/" .. version) .. "/") .. item.file -- 97
	if type(item.github) ~= "string" or item.github ~= github then -- 97
		return {message = platform .. " GitHub URL is invalid"} -- 99
	end -- 99
	return {item = item} -- 101
end -- 66
____exports.parseUpdateManifest = function(text) -- 104
	if #text > 128 * 1024 then -- 104
		return {message = "update manifest is too large"} -- 105
	end -- 105
	local decoded, err = json.decode(text) -- 106
	if err ~= nil or type(decoded) ~= "table" or decoded == nil then -- 106
		return {message = "update manifest is not valid JSON"} -- 108
	end -- 108
	if not hasOnlyKeys(decoded, { -- 108
		"$schema", -- 110
		"schemaVersion", -- 110
		"channel", -- 110
		"version", -- 110
		"revision", -- 110
		"publishedAt", -- 110
		"packages" -- 110
	}) then -- 110
		return {message = "update manifest contains unsupported fields"} -- 111
	end -- 111
	if decoded["$schema"] ~= "./schema/stable-v1.schema.json" then -- 111
		return {message = "update manifest schema reference is invalid"} -- 114
	end -- 114
	local value = decoded -- 116
	if value.schemaVersion ~= 1 or value.channel ~= "stable" then -- 116
		return {message = "unsupported update manifest schema"} -- 118
	end -- 118
	if type(value.version) ~= "string" or not matches(value.version, versionPattern) then -- 118
		return {message = "update manifest version is invalid"} -- 121
	end -- 121
	if type(value.revision) ~= "number" or value.revision < 0 or math.floor(value.revision) ~= value.revision then -- 121
		return {message = "update manifest revision is invalid"} -- 124
	end -- 124
	if type(value.publishedAt) ~= "string" or #value.publishedAt > 64 then -- 124
		return {message = "update manifest publication time is invalid"} -- 127
	end -- 127
	if type(value.packages) ~= "table" or value.packages == nil then -- 127
		return {message = "update manifest packages are missing"} -- 130
	end -- 130
	local platforms = ____exports.updatePlatformsForVersion(value.version) -- 132
	if not hasOnlyKeys(value.packages, platforms) then -- 132
		return {message = "update manifest contains unsupported platforms"} -- 134
	end -- 134
	local packages = {} -- 136
	for ____, platform in ipairs(platforms) do -- 137
		local packageResult = parsePackage(value.packages[platform], platform, value.version, value.revision) -- 138
		if not packageResult.item then -- 138
			return {message = packageResult.message} -- 144
		end -- 144
		packages[platform] = packageResult.item -- 145
	end -- 145
	return {manifest = { -- 147
		schemaVersion = 1, -- 149
		channel = "stable", -- 150
		version = value.version, -- 151
		revision = value.revision, -- 152
		publishedAt = value.publishedAt, -- 153
		packages = packages -- 154
	}} -- 154
end -- 104
____exports.loadUpdateManifest = function(repoPath) -- 159
	local file = Path(repoPath, "stable.json") -- 160
	if not Content:exist(file) then -- 160
		return {message = "stable.json is missing"} -- 161
	end -- 161
	return ____exports.parseUpdateManifest(Content:load(file)) -- 162
end -- 159
local function readLinuxInstallation() -- 172
	if App.platform ~= "Linux" or Content.assetPath ~= "/opt/dora-ssr/usr/share/dora-ssr/Assets" then -- 172
		return nil -- 173
	end -- 173
	local marker = Path(Content.assetPath, "DoraInstallation.json") -- 174
	local runtime = Path(Content.assetPath, "GodotRuntimeNotices", "manifest.json") -- 175
	if not Content:exist(marker) or not Content:exist(runtime) then -- 175
		return nil -- 176
	end -- 176
	local installation, err = json.decode(Content:load(marker)) -- 177
	if err ~= nil or type(installation) ~= "table" or installation == nil then -- 177
		return nil -- 178
	end -- 178
	local ____installation_0 = installation -- 179
	local format = ____installation_0.format -- 179
	local arch = ____installation_0.arch -- 179
	local repository = ____installation_0.repository -- 179
	if format ~= "deb" and format ~= "rpm" or arch ~= "x86_64" and arch ~= "aarch64" or repository ~= "IppClub/Dora-SSR" and repository ~= "xingwangzhe/Dora-SSR" then -- 179
		return nil -- 181
	end -- 181
	local metadata, ____error = json.decode(Content:load(runtime)) -- 182
	if ____error ~= nil or type(metadata) ~= "table" or metadata == nil then -- 182
		return nil -- 183
	end -- 183
	local ____metadata_1 = metadata -- 184
	local architectures = ____metadata_1.architectures -- 184
	if not __TS__ArrayIsArray(architectures) or #architectures ~= 1 or architectures[1] ~= (arch == "aarch64" and "arm64" or arch) then -- 184
		return nil -- 186
	end -- 186
	return {platform = (("linux-" .. arch) .. "-") .. format, repository = repository} -- 187
end -- 172
____exports.linuxInstallation = readLinuxInstallation() -- 190
local installedPlatformChecked = false -- 192
local installedPlatform -- 193
____exports.updatePlatformForApp = function() -- 194
	if installedPlatformChecked then -- 194
		return installedPlatform -- 195
	end -- 195
	installedPlatformChecked = true -- 196
	repeat -- 196
		local ____switch49 = App.platform -- 196
		local ____cond49 = ____switch49 == "Linux" -- 196
		if ____cond49 then -- 196
			local ____opt_2 = ____exports.linuxInstallation -- 196
			installedPlatform = ____opt_2 and ____exports.linuxInstallation.platform -- 199
			return installedPlatform -- 200
		end -- 200
		____cond49 = ____cond49 or ____switch49 == "Android" -- 200
		if ____cond49 then -- 200
			installedPlatform = "android" -- 202
			return installedPlatform -- 203
		end -- 203
		____cond49 = ____cond49 or (____switch49 == "Windows" or ____switch49 == "macOS") -- 203
		if ____cond49 then -- 203
			break -- 206
		end -- 206
		do -- 206
			return nil -- 208
		end -- 208
	until true -- 208
	local file = "GodotRuntimeNotices/manifest.json" -- 212
	if not Content:exist(file) then -- 212
		return nil -- 213
	end -- 213
	local metadata, ____error = json.decode(Content:load(file)) -- 214
	if ____error ~= nil or type(metadata) ~= "table" or metadata == nil then -- 214
		return nil -- 215
	end -- 215
	local architectures = metadata.architectures -- 216
	local backend = metadata.graphics_backend -- 217
	if not __TS__ArrayIsArray(architectures) then -- 217
		return nil -- 218
	end -- 218
	if App.platform == "Windows" and (__TS__ArrayIncludes(architectures, "x86_64") or __TS__ArrayIncludes(architectures, "x64")) then -- 218
		if backend ~= "d3d12" and backend ~= "wgl" then -- 218
			return nil -- 220
		end -- 220
		local msi = false -- 221
		if Content:exist("DoraInstallation.json") then -- 221
			local installation, err = json.decode(Content:load("DoraInstallation.json")) -- 223
			if err ~= nil or type(installation) ~= "table" or installation == nil or installation.format ~= "msi" then -- 223
				return nil -- 225
			end -- 225
			msi = true -- 226
		end -- 226
		installedPlatform = ____exports.windowsUpdatePlatform(backend, msi) -- 228
	end -- 228
	if App.platform == "macOS" and __TS__ArrayIncludes(architectures, "arm64") then -- 228
		installedPlatform = "macos-arm64" -- 230
	end -- 230
	return installedPlatform -- 231
end -- 194
____exports.compareVersions = function(left, right) -- 234
	local function parse(value) -- 235
		local major, minor, patch = string.match(value, "^v(%d+)%.(%d+)%.(%d+)$") -- 236
		return { -- 237
			tonumber(major) or 0, -- 237
			tonumber(minor) or 0, -- 237
			tonumber(patch) or 0 -- 237
		} -- 237
	end -- 235
	local leftParts = parse(left) -- 239
	local rightParts = parse(right) -- 240
	do -- 240
		local i = 0 -- 241
		while i < 3 do -- 241
			if leftParts[i + 1] ~= rightParts[i + 1] then -- 241
				return leftParts[i + 1] < rightParts[i + 1] and -1 or 1 -- 242
			end -- 242
			i = i + 1 -- 241
		end -- 241
	end -- 241
	return 0 -- 244
end -- 234
return ____exports -- 234