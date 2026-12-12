-- [ts]: Service.ts
local ____lualib = require("lualib_bundle") -- 1
local __TS__AsyncAwaiter = ____lualib.__TS__AsyncAwaiter -- 1
local __TS__Await = ____lualib.__TS__Await -- 1
local __TS__StringStartsWith = ____lualib.__TS__StringStartsWith -- 1
local __TS__StringEndsWith = ____lualib.__TS__StringEndsWith -- 1
local ____exports = {} -- 1
local buildState -- 1
local ____Dora = require("Dora") -- 3
local App = ____Dora.App -- 3
local Content = ____Dora.Content -- 3
local Director = ____Dora.Director -- 3
local Path = ____Dora.Path -- 3
local thread = ____Dora.thread -- 3
local ____Manifest = require("Tools.SelfUpdater.Manifest") -- 4
local linuxInstallation = ____Manifest.linuxInstallation -- 4
local compareVersions = ____Manifest.compareVersions -- 4
local updatePlatformForApp = ____Manifest.updatePlatformForApp -- 4
local isWindowsUpdatePlatform = ____Manifest.isWindowsUpdatePlatform -- 4
local ____UpdateSync = require("Tools.SelfUpdater.UpdateSync") -- 5
local verifyPackage = ____UpdateSync.verifyPackage -- 5
local checkGitHubRelease = ____UpdateSync.checkGitHubRelease -- 5
local prepareUpdatePackage = ____UpdateSync.prepareUpdatePackage -- 5
local syncUpdateManifest = ____UpdateSync.syncUpdateManifest -- 5
local updateSourcesForLocale = ____UpdateSync.updateSourcesForLocale -- 5
local zh = (string.match(App.locale, "^zh")) ~= nil -- 8
local major, minor, patch, revision = string.match(App.version, "(%d+)%.(%d+)%.(%d+)%.(%d+)") -- 9
local currentVersion = (((("v" .. major) .. ".") .. minor) .. ".") .. patch -- 10
local currentRevision = tonumber(revision) or 0 -- 11
local source = linuxInstallation and "GitHub" or updateSourcesForLocale(App.locale)[1] -- 12
local phase = "idle" -- 13
local snapshot -- 14
local progress -- 15
local message = "" -- 16
local checkedAt = 0 -- 17
local usedCache = false -- 18
local canceled = false -- 19
local serial = 0 -- 20
local extractedPath = "" -- 21
local prepared -- 23
local ignoredVersion -- 24
local readEntryState -- 26
local publishEntryState -- 27
____exports.bindEntryState = function(read, publish, ignored) -- 28
	readEntryState = read -- 29
	publishEntryState = publish -- 29
	ignoredVersion = ignored -- 30
end -- 28
local function changed() -- 32
	serial = serial + 1 -- 32
	if publishEntryState ~= nil then -- 32
		publishEntryState(buildState()) -- 32
	end -- 32
	Director.postNode:emit("EngineUpdateChanged") -- 32
end -- 32
local function fail(title, detail) -- 33
	phase = "error" -- 33
	message = (title .. ": ") .. detail -- 33
	progress = nil -- 33
	changed() -- 33
end -- 33
local function snapshotVersion(value) -- 34
	return value.source == "AtomGit" and value.manifest.version or value.version -- 34
end -- 34
local function snapshotDisplayVersion(value) -- 35
	return value.source == "AtomGit" and (value.manifest.version .. "-") .. tostring(value.manifest.revision) or value.version -- 35
end -- 35
____exports.compareSnapshotWithCurrent = function(value) -- 36
	local base = compareVersions( -- 37
		currentVersion, -- 37
		snapshotVersion(value) -- 37
	) -- 37
	if base ~= 0 or value.source == "GitHub" then -- 37
		return base -- 38
	end -- 38
	return currentRevision == value.manifest.revision and 0 or (currentRevision < value.manifest.revision and -1 or 1) -- 39
end -- 36
local function busy() -- 41
	return phase == "checking" or phase == "downloading" or phase == "canceling" or phase == "installing" -- 41
end -- 41
local function packageFor(value, platform) -- 42
	local ____temp_2 -- 42
	if value.source == "AtomGit" then -- 42
		____temp_2 = value.manifest.packages[platform] -- 42
	else -- 42
		____temp_2 = value.packages[platform] -- 42
	end -- 42
	return ____temp_2 -- 42
end -- 42
buildState = function() -- 43
	local platform = updatePlatformForApp() -- 44
	local ____temp_3 -- 45
	if snapshot and platform then -- 45
		____temp_3 = packageFor(snapshot, platform) -- 45
	else -- 45
		____temp_3 = nil -- 45
	end -- 45
	local item = ____temp_3 -- 45
	local comparison = snapshot and ____exports.compareSnapshotWithCurrent(snapshot) or nil -- 46
	local ignored = snapshot ~= nil and snapshotDisplayVersion(snapshot) == ignoredVersion -- 47
	local newer = checkedAt > 0 and not usedCache and comparison == -1 and (not platform or item ~= nil) -- 48
	return { -- 49
		serial = serial, -- 50
		phase = phase, -- 50
		source = source, -- 50
		currentVersion = (currentVersion .. "-") .. tostring(currentRevision), -- 50
		targetVersion = snapshot and snapshotDisplayVersion(snapshot) or nil, -- 51
		publishedAt = snapshot and (snapshot.source == "AtomGit" and snapshot.manifest.publishedAt or snapshot.publishedAt) or nil, -- 52
		linuxRepository = linuxInstallation and linuxInstallation.repository, -- 53
		releaseUrl = snapshot and (("https://github.com/" .. (linuxInstallation and linuxInstallation.repository or "IppClub/Dora-SSR")) .. "/releases/tag/") .. snapshotVersion(snapshot) or (linuxInstallation and ("https://github.com/" .. linuxInstallation.repository) .. "/releases/latest" or nil), -- 54
		available = newer and not ignored and phase ~= "checking" and phase ~= "error" and phase ~= "canceling", -- 56
		ignored = ignored, -- 57
		ignoredVersion = ignoredVersion, -- 57
		canIgnore = newer and not ignored and not busy() and not prepared, -- 57
		comparison = comparison, -- 58
		platform = App.platform, -- 58
		packagePlatform = platform, -- 58
		packageSize = item and item.size, -- 58
		installSupported = item ~= nil, -- 59
		canDownload = item ~= nil and comparison ~= nil and comparison <= 0 and not busy() and not prepared, -- 60
		windows = platform ~= nil and isWindowsUpdatePlatform(platform), -- 61
		prepared = prepared ~= nil, -- 62
		checkedAt = checkedAt, -- 62
		usedCache = usedCache, -- 62
		message = message, -- 62
		progress = progress -- 62
	} -- 62
end -- 43
____exports.getState = function() return readEntryState and readEntryState() or buildState() end -- 65
____exports.ignoreUpdate = function() -- 66
	if not buildState().canIgnore or not snapshot then -- 66
		return false -- 67
	end -- 67
	ignoredVersion = snapshotDisplayVersion(snapshot) -- 68
	changed() -- 68
	return true -- 68
end -- 66
____exports.checkForUpdates = function(selected) -- 70
	if selected == nil then -- 70
		selected = source -- 70
	end -- 70
	if busy() or prepared or linuxInstallation and selected ~= "GitHub" then -- 70
		return false -- 71
	end -- 71
	source = selected -- 72
	snapshot = nil -- 72
	checkedAt = 0 -- 72
	usedCache = false -- 72
	message = "" -- 72
	canceled = false -- 72
	phase = "checking" -- 72
	progress = nil -- 72
	changed(); -- 72
	(function() -- 73
		return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 73
			local ____hasReturned, ____returnValue -- 73
			local ____try = __TS__AsyncAwaiter(function() -- 73
				local options = { -- 75
					isCanceled = function() return canceled end, -- 75
					onProgress = function(____, value) -- 75
						progress = value -- 75
						changed() -- 75
					end -- 75
				} -- 75
				local result = __TS__Await(source == "AtomGit" and syncUpdateManifest(options) or checkGitHubRelease(options)) -- 76
				progress = nil -- 77
				if canceled then -- 77
					phase = "idle" -- 78
					message = zh and "检查已取消。" or "Check canceled." -- 78
					changed() -- 78
					____hasReturned = true -- 78
					return -- 78
				end -- 78
				if not result.success or not result.snapshot then -- 78
					fail(zh and "检查失败" or "Check failed", result.message or "Unable to read update metadata") -- 79
					____hasReturned = true -- 79
					return -- 79
				end -- 79
				snapshot = result.snapshot -- 80
				usedCache = result.usedCache == true -- 80
				checkedAt = os.time() -- 80
				message = result.message or "" -- 81
				phase = ____exports.compareSnapshotWithCurrent(snapshot) < 0 and "available" or "current" -- 81
				changed() -- 81
			end) -- 81
			____try = ____try.catch( -- 81
				____try, -- 81
				function(____, err) -- 81
					return __TS__AsyncAwaiter(function() -- 81
						fail( -- 82
							zh and "检查失败" or "Check failed", -- 82
							tostring(err) -- 82
						) -- 82
					end) -- 82
				end -- 82
			) -- 82
			__TS__Await(____try) -- 74
			if ____hasReturned then -- 74
				return ____awaiter_resolve(nil, ____returnValue) -- 74
			end -- 74
		end) -- 74
	end)() -- 73
	return true -- 84
end -- 70
____exports.cancelOperation = function() -- 86
	if phase ~= "checking" and phase ~= "downloading" then -- 86
		return false -- 87
	end -- 87
	canceled = true -- 88
	phase = "canceling" -- 88
	changed() -- 88
	return true -- 88
end -- 86
local function openLinuxPackage(pending) -- 92
	return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 92
		local ____pending_10 = pending -- 93
		local release = ____pending_10.snapshot -- 93
		local platform = ____pending_10.platform -- 93
		local update = ____pending_10.update -- 93
		local ____temp_11 -- 94
		if release.source == "GitHub" then -- 94
			____temp_11 = release.packages[platform] -- 94
		else -- 94
			____temp_11 = nil -- 94
		end -- 94
		local pkg = ____temp_11 -- 94
		local verified = false -- 95
		local ____try = __TS__AsyncAwaiter(function() -- 95
			if pkg and (linuxInstallation and linuxInstallation.platform) == platform and update.file == Path(update.cleanupPath, pkg.file) and __TS__StringStartsWith(update.file, "/") then -- 95
				verified = __TS__Await(verifyPackage(update.cleanupPath, pkg, {})).success -- 99
			end -- 99
		end) -- 99
		____try = ____try.catch( -- 99
			____try, -- 99
			function(____) -- 99
				return __TS__AsyncAwaiter(function() -- 99
				end) -- 99
			end -- 99
		) -- 99
		__TS__Await(____try) -- 96
		if not verified then -- 96
			prepared = nil -- 105
			Content:remove(update.cleanupPath) -- 106
			fail(zh and "安装包校验失败" or "Package verification failed", zh and "请重新下载。" or "Download the package again.") -- 107
			return ____awaiter_resolve(nil) -- 107
		end -- 107
		local encoded = string.gsub( -- 110
			update.file, -- 110
			"[^A-Za-z0-9/._~-]", -- 110
			function(char) return string.format( -- 110
				"%%%02X", -- 110
				string.byte(char) -- 110
			) end -- 110
		) -- 110
		message = zh and "请在系统安装器中完成更新后重启引擎。若未弹出，请用软件中心打开：\n" .. update.file or "Complete the update in the system installer and restart Dora. If it did not open, use your software center to open:\n" .. update.file -- 113
		local ____try = __TS__AsyncAwaiter(function() -- 113
			App:openURL("file://" .. encoded) -- 116
		end) -- 116
		____try = ____try.catch( -- 116
			____try, -- 116
			function(____) -- 116
				return __TS__AsyncAwaiter(function() -- 116
					message = zh and "请用系统软件中心手动打开：\n" .. update.file or "Open this package in your software center:\n" .. update.file -- 118
				end) -- 118
			end -- 118
		) -- 118
		__TS__Await(____try) -- 115
		phase = "ready" -- 120
		progress = nil -- 120
		changed() -- 120
	end) -- 120
end -- 92
local function installPreparedPackage(pending) -- 123
	local ____pending_14 = pending -- 124
	local valueSnapshot = ____pending_14.snapshot -- 124
	local platform = ____pending_14.platform -- 124
	local value = ____pending_14.update -- 124
	local version = snapshotVersion(valueSnapshot) -- 125
	local ____temp_15 -- 126
	if valueSnapshot.source == "AtomGit" then -- 126
		____temp_15 = valueSnapshot.manifest.packages[platform] -- 127
	else -- 127
		____temp_15 = valueSnapshot.packages[platform] -- 128
	end -- 128
	local packageInfo = ____temp_15 -- 126
	if not packageInfo then -- 126
		prepared = nil -- 129
		return -- 129
	end -- 129
	phase = "installing" -- 130
	changed() -- 130
	if App.platform == "Linux" then -- 130
		openLinuxPackage(pending) -- 132
		return -- 133
	end -- 133
	if pending.installPath and Content:exist(pending.installPath) then -- 133
		progress = {progress = 1, message = zh and "正在启动安装程序…" or "Starting installer…", source = value.source} -- 136
		App:install(pending.installPath) -- 137
		phase = "ready" -- 138
		progress = nil -- 138
		changed() -- 138
		return -- 139
	end -- 139
	if __TS__StringEndsWith(platform, "-msi") then -- 139
		pending.installPath = value.file -- 142
		App:install(value.file) -- 143
		phase = "ready" -- 144
		progress = nil -- 144
		changed() -- 144
		return -- 145
	end -- 145
	progress = {progress = 0.94, message = zh and "正在解压更新…" or "Extracting update…", source = value.source} -- 147
	thread(function() -- 148
		local unzipPath = Path( -- 149
			Path:getPath(value.file), -- 149
			"unpacked" -- 149
		) -- 149
		if Content:exist(unzipPath) then -- 149
			Content:remove(unzipPath) -- 150
		end -- 150
		extractedPath = unzipPath -- 151
		local success = Content:unzipAsync(value.file, unzipPath) -- 152
		if not success then -- 152
			phase = "ready" -- 154
			changed() -- 154
			progress = nil -- 155
			Content:remove(value.cleanupPath) -- 156
			prepared = nil -- 157
			extractedPath = "" -- 158
			fail(zh and "解压失败" or "Failed to extract update", zh and "无法解压文件：" .. packageInfo.file or "Failed to extract: " .. packageInfo.file) -- 159
			return -- 163
		end -- 163
		progress = {progress = 1, message = zh and "正在启动安装程序…" or "Starting installer…", source = value.source} -- 165
		local installPath = platform == "android" and Path(unzipPath, ("dora-ssr-" .. version) .. "-android.apk") or ((platform == "macos-universal" or platform == "macos-arm64") and Path(unzipPath, "Dora.app") or unzipPath) -- 166
		if not Content:exist(installPath) then -- 166
			phase = "ready" -- 172
			changed() -- 172
			progress = nil -- 173
			Content:remove(value.cleanupPath) -- 174
			prepared = nil -- 175
			extractedPath = "" -- 176
			fail(zh and "安装包无效" or "Invalid update package", zh and "更新包缺少预期的安装入口。" or "The update package does not contain the expected installer.") -- 177
			return -- 181
		end -- 181
		pending.installPath = installPath -- 183
		App:install(installPath) -- 184
		phase = "ready" -- 185
		progress = nil -- 185
		changed() -- 185
	end) -- 148
end -- 123
____exports.downloadUpdate = function(target) -- 189
	local platform = target or updatePlatformForApp() -- 190
	if busy() or prepared or not snapshot or not platform or not packageFor(snapshot, platform) then -- 190
		return false -- 191
	end -- 191
	if ____exports.compareSnapshotWithCurrent(snapshot) > 0 then -- 191
		return false -- 193
	end -- 193
	local installed = updatePlatformForApp() -- 194
	if target and target ~= installed and (not installed or not isWindowsUpdatePlatform(installed) or not isWindowsUpdatePlatform(target) or __TS__StringEndsWith(installed, "-msi") ~= __TS__StringEndsWith(target, "-msi")) then -- 194
		return false -- 195
	end -- 195
	local valueSnapshot = snapshot -- 196
	phase = "downloading" -- 197
	canceled = false -- 197
	message = "" -- 197
	progress = nil -- 197
	changed(); -- 197
	(function() -- 198
		return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 198
			local ____hasReturned, ____returnValue -- 198
			local ____try = __TS__AsyncAwaiter(function() -- 198
				local update = __TS__Await(prepareUpdatePackage( -- 200
					valueSnapshot, -- 200
					platform, -- 200
					{ -- 200
						isCanceled = function() return canceled end, -- 200
						onProgress = function(____, value) -- 200
							progress = value -- 200
							changed() -- 200
						end -- 200
					} -- 200
				)) -- 200
				progress = nil -- 201
				if canceled then -- 201
					if update then -- 201
						Content:remove(update.cleanupPath) -- 202
					end -- 202
					phase = ____exports.compareSnapshotWithCurrent(valueSnapshot) < 0 and "available" or "current" -- 202
					message = zh and "下载已取消。" or "Download canceled." -- 202
					changed() -- 202
					____hasReturned = true -- 202
					return -- 202
				end -- 202
				if not update then -- 202
					local reason = linuxInstallation and (zh and "GitHub 不可用或安装包校验失败，请重试。" or "GitHub unavailable or package verification failed. Retry.") or (zh and "更新源不可用，或安装包未通过校验。可重试或切换更新源。" or "Source unavailable or package verification failed. Retry or switch sources.") -- 204
					fail(zh and "下载失败" or "Download failed", reason) -- 207
					____hasReturned = true -- 208
					return -- 208
				end -- 208
				prepared = {snapshot = valueSnapshot, platform = platform, update = update} -- 210
				phase = "ready" -- 210
				changed() -- 210
			end) -- 210
			____try = ____try.catch( -- 210
				____try, -- 210
				function(____, err) -- 210
					return __TS__AsyncAwaiter(function() -- 210
						fail( -- 211
							zh and "下载失败" or "Download failed", -- 211
							tostring(err) -- 211
						) -- 211
					end) -- 211
				end -- 211
			) -- 211
			__TS__Await(____try) -- 199
			if ____hasReturned then -- 199
				return ____awaiter_resolve(nil, ____returnValue) -- 199
			end -- 199
		end) -- 199
	end)() -- 198
	return true -- 213
end -- 189
____exports.installUpdate = function(confirmed) -- 215
	if not confirmed or phase ~= "ready" or not prepared then -- 215
		return false -- 216
	end -- 216
	installPreparedPackage(prepared) -- 217
	return true -- 217
end -- 215
____exports.discardPrepared = function() -- 219
	if busy() or not prepared then -- 219
		return false -- 220
	end -- 220
	Content:remove(prepared.update.cleanupPath) -- 221
	prepared = nil -- 221
	extractedPath = "" -- 221
	message = "" -- 221
	phase = "idle" -- 221
	changed() -- 221
	return true -- 221
end -- 219
return ____exports -- 219