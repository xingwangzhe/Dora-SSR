-- [ts]: UpdateSync.ts
local ____lualib = require("lualib_bundle") -- 1
local __TS__AsyncAwaiter = ____lualib.__TS__AsyncAwaiter -- 1
local __TS__Await = ____lualib.__TS__Await -- 1
local __TS__ArrayIsArray = ____lualib.__TS__ArrayIsArray -- 1
local __TS__Promise = ____lualib.__TS__Promise -- 1
local __TS__New = ____lualib.__TS__New -- 1
local __TS__StringStartsWith = ____lualib.__TS__StringStartsWith -- 1
local __TS__StringIncludes = ____lualib.__TS__StringIncludes -- 1
local __TS__ObjectAssign = ____lualib.__TS__ObjectAssign -- 1
local ____exports = {} -- 1
local prepareFromGitHub -- 1
local ____Dora = require("Dora") -- 2
local App = ____Dora.App -- 2
local Content = ____Dora.Content -- 2
local HttpClient = ____Dora.HttpClient -- 2
local json = ____Dora.json -- 2
local Path = ____Dora.Path -- 2
local sleep = ____Dora.sleep -- 2
local thread = ____Dora.thread -- 2
local wait = ____Dora.wait -- 2
local ____Git = require("Tools.ResourceDownloader.Git") -- 3
local gitHeadFromStatus = ____Git.gitHeadFromStatus -- 3
local quoteGitArgument = ____Git.quoteGitArgument -- 3
local runGit = ____Git.runGit -- 3
local ____Manifest = require("Tools.SelfUpdater.Manifest") -- 4
local linuxInstallation = ____Manifest.linuxInstallation -- 5
local loadUpdateManifest = ____Manifest.loadUpdateManifest -- 6
local updatePlatformsForVersion = ____Manifest.updatePlatformsForVersion -- 7
local updatePackageFilename = ____Manifest.updatePackageFilename -- 8
local ATOMGIT_RELEASES_REMOTE = "https://gitcode.com/ippclub/Dora-Releases.git" -- 14
local function cacheRoot() -- 79
	return Path(Content.appPath, ".cache", "self-updater") -- 79
end -- 79
local function repoPath() -- 80
	return Path( -- 80
		cacheRoot(), -- 80
		"repo" -- 80
	) -- 80
end -- 80
local function statePath() -- 81
	return Path( -- 81
		cacheRoot(), -- 81
		"state.json" -- 81
	) -- 81
end -- 81
local function emit(options, progress, message, source) -- 83
	if options.onProgress then -- 83
		options:onProgress({progress = progress, message = message, source = source}) -- 89
	end -- 89
end -- 83
local function localeIsChinese(locale) -- 92
	return (string.match(locale, "^zh")) ~= nil -- 92
end -- 92
____exports.updateSourcesForLocale = function(locale) return localeIsChinese(locale) and ({"AtomGit", "GitHub"}) or ({"GitHub", "AtomGit"}) end -- 94
local function readState() -- 98
	if not Content:exist(statePath()) then -- 98
		return nil -- 99
	end -- 99
	local decoded, err = json.decode(Content:load(statePath())) -- 100
	if err ~= nil or type(decoded) ~= "table" or decoded == nil then -- 100
		return nil -- 101
	end -- 101
	local state = decoded -- 102
	if state.schemaVersion ~= 1 or type(state.commit) ~= "string" or type(state.source) ~= "string" or type(state.signer) ~= "string" or type(state.verifiedAt) ~= "string" or type(state.checkedAt) ~= "number" then -- 102
		return nil -- 109
	end -- 109
	return state -- 111
end -- 98
local function writeState(state) -- 114
	local text = json.encode(state) -- 115
	return text ~= nil and Content:save( -- 116
		statePath(), -- 116
		text -- 116
	) -- 116
end -- 114
local function snapshotFrom(path, state) -- 119
	local result = loadUpdateManifest(path) -- 120
	if not result.manifest then -- 120
		return {success = false, message = result.message or "invalid update manifest"} -- 121
	end -- 121
	return {success = true, snapshot = { -- 122
		source = "AtomGit", -- 125
		manifest = result.manifest, -- 126
		commit = state.commit, -- 127
		remote = state.source, -- 128
		signer = state.signer, -- 129
		verifiedAt = state.verifiedAt -- 130
	}} -- 130
end -- 119
____exports.loadCachedUpdateManifest = function() -- 135
	local state = readState() -- 136
	if not state or not Content:isdir(repoPath()) then -- 136
		return {success = false, message = "no verified update metadata cache is available"} -- 138
	end -- 138
	local result = snapshotFrom( -- 140
		repoPath(), -- 140
		state -- 140
	) -- 140
	if result.success then -- 140
		result.usedCache = true -- 141
	end -- 141
	return result -- 142
end -- 135
____exports.syncUpdateManifest = function(options) -- 145
	if options == nil then -- 145
		options = {} -- 146
	end -- 146
	return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 146
		local existingState = readState() -- 148
		local cached = ____exports.loadCachedUpdateManifest() -- 149
		local root = cacheRoot() -- 150
		if not Content:mkdir(root) and not Content:isdir(root) then -- 150
			return ____awaiter_resolve(nil, cached.success and cached or ({success = false, message = "failed to create update metadata cache"})) -- 150
		end -- 150
		local candidateName = "candidate" -- 154
		local candidatePath = Path(root, candidateName) -- 155
		local lastMessage = "AtomGit update metadata is unavailable" -- 156
		for ____, remote in ipairs({{source = "AtomGit", url = ATOMGIT_RELEASES_REMOTE}}) do -- 157
			do -- 157
				if options.isCanceled and options:isCanceled() then -- 157
					return ____awaiter_resolve(nil, {success = false, message = "update check canceled"}) -- 157
				end -- 157
				if Content:exist(candidatePath) then -- 157
					Content:remove(candidatePath) -- 161
				end -- 161
				emit(options, 0.02, "Connecting to update metadata", remote.source) -- 162
				local clone = __TS__Await(runGit( -- 163
					root, -- 164
					((("clone " .. quoteGitArgument(remote.url)) .. " ") .. quoteGitArgument(candidateName)) .. " --branch main",
					{ -- 166
						timeout = 180, -- 167
						isCanceled = options.isCanceled, -- 168
						onStatus = function(____, status) return emit( -- 169
							options, -- 170
							math.max( -- 171
								0.03, -- 171
								math.min(0.65, status.progress * 0.65) -- 171
							), -- 171
							status.message or "Receiving update metadata", -- 172
							remote.source -- 173
						) end -- 173
					} -- 173
				)) -- 173
				if not clone.success then -- 173
					Content:remove(candidatePath) -- 178
					lastMessage = clone.message or "failed to clone update metadata" -- 179
					goto __continue21 -- 180
				end -- 180
				local commit = gitHeadFromStatus(clone.status) -- 182
				if not commit then -- 182
					Content:remove(candidatePath) -- 184
					lastMessage = "update metadata clone did not return a commit" -- 185
					goto __continue21 -- 186
				end -- 186
				emit(options, 0.7, "Verifying update signature and history", remote.source) -- 188
				local command = "verify-update " .. quoteGitArgument(commit) -- 189
				if existingState then -- 189
					command = command .. " " .. quoteGitArgument(existingState.commit) -- 190
				end -- 190
				local verified = __TS__Await(runGit(candidatePath, command, {timeout = 60, isCanceled = options.isCanceled})) -- 191
				if not verified.success then -- 191
					Content:remove(candidatePath) -- 196
					lastMessage = verified.message or "update metadata signature verification failed" -- 197
					goto __continue21 -- 198
				end -- 198
				local ____opt_2 = verified.status -- 198
				local ____opt_0 = ____opt_2 and ____opt_2.data -- 198
				local signer = ____opt_0 and ____opt_0.signer -- 200
				if type(signer) ~= "string" or signer == "" then -- 200
					Content:remove(candidatePath) -- 202
					lastMessage = "update metadata verification did not return a signer" -- 203
					goto __continue21 -- 204
				end -- 204
				emit(options, 0.8, "Validating update manifest", remote.source) -- 206
				local state = { -- 207
					schemaVersion = 1, -- 208
					commit = commit, -- 209
					source = remote.url, -- 210
					signer = signer, -- 211
					verifiedAt = os.date("!%Y-%m-%dT%H:%M:%SZ"), -- 212
					checkedAt = os.time() -- 213
				} -- 213
				local candidate = snapshotFrom(candidatePath, state) -- 215
				if not candidate.success then -- 215
					Content:remove(candidatePath) -- 217
					lastMessage = candidate.message or "update manifest validation failed" -- 218
					goto __continue21 -- 219
				end -- 219
				local backupPath = Path(root, "repo-backup") -- 221
				if Content:exist(backupPath) then -- 221
					Content:remove(backupPath) -- 222
				end -- 222
				if Content:exist(repoPath()) and not Content:move( -- 222
					repoPath(), -- 223
					backupPath -- 223
				) then -- 223
					Content:remove(candidatePath) -- 224
					lastMessage = "failed to prepare update metadata replacement" -- 225
					goto __continue21 -- 226
				end -- 226
				if not Content:move( -- 226
					candidatePath, -- 228
					repoPath() -- 228
				) then -- 228
					if Content:exist(backupPath) then -- 228
						Content:move( -- 229
							backupPath, -- 229
							repoPath() -- 229
						) -- 229
					end -- 229
					lastMessage = "failed to activate verified update metadata" -- 230
					goto __continue21 -- 231
				end -- 231
				if not writeState(state) then -- 231
					Content:remove(repoPath()) -- 234
					if Content:exist(backupPath) then -- 234
						Content:move( -- 235
							backupPath, -- 235
							repoPath() -- 235
						) -- 235
					end -- 235
					lastMessage = "failed to save update metadata state" -- 236
					goto __continue21 -- 237
				end -- 237
				if Content:exist(backupPath) then -- 237
					Content:remove(backupPath) -- 239
				end -- 239
				emit(options, 1, "Update metadata is ready", remote.source) -- 240
				return ____awaiter_resolve( -- 240
					nil, -- 240
					snapshotFrom( -- 241
						repoPath(), -- 241
						state -- 241
					) -- 241
				) -- 241
			end -- 241
			::__continue21:: -- 241
		end -- 241
		if cached.success then -- 241
			cached.usedCache = true -- 244
			cached.message = lastMessage -- 245
			return ____awaiter_resolve(nil, cached) -- 245
		end -- 245
		return ____awaiter_resolve(nil, {success = false, message = lastMessage}) -- 245
	end) -- 245
end -- 145
____exports.checkGitHubRelease = function(options) -- 266
	if options == nil then -- 266
		options = {} -- 267
	end -- 267
	return __TS__New( -- 268
		__TS__Promise, -- 268
		function(____, resolve) -- 268
			thread(function() -- 269
				if options.isCanceled and options:isCanceled() then -- 269
					resolve(nil, {success = false, message = "update check canceled"}) -- 271
					return -- 272
				end -- 272
				emit(options, 0.05, "Checking GitHub Releases", "GitHub") -- 274
				local repository = linuxInstallation and linuxInstallation.repository or "IppClub/Dora-SSR" -- 275
				local response = HttpClient:getAsync(("https://api.github.com/repos/" .. repository) .. "/releases/latest") -- 276
				if not response then -- 276
					resolve(nil, {success = false, message = "GitHub Release API is unavailable"}) -- 278
					return -- 279
				end -- 279
				local decoded, err = json.decode(response) -- 281
				if err ~= nil or type(decoded) ~= "table" or decoded == nil then -- 281
					resolve(nil, {success = false, message = "GitHub returned invalid release metadata"}) -- 283
					return -- 284
				end -- 284
				local release = decoded -- 286
				if linuxInstallation and (release.draft ~= false or release.prerelease ~= false) or type(release.tag_name) ~= "string" or (string.match(release.tag_name, "^v%d+%.%d+%.%d+$")) == nil or type(release.published_at) ~= "string" or not __TS__ArrayIsArray(release.assets) then -- 286
					resolve(nil, {success = false, message = "GitHub latest release metadata is incomplete"}) -- 292
					return -- 293
				end -- 293
				local packages = {} -- 295
				local platforms = linuxInstallation and ({linuxInstallation.platform}) or updatePlatformsForVersion(release.tag_name) -- 298
				for ____, platform in ipairs(platforms) do -- 299
					local file = updatePackageFilename(release.tag_name, platform) -- 300
					local matched -- 301
					for ____, value in ipairs(release.assets) do -- 302
						if type(value) == "table" and value ~= nil and value.name == file then -- 302
							if matched then -- 302
								resolve(nil, {success = false, message = "Duplicate GitHub release asset: " .. file}) -- 305
								return -- 306
							end -- 306
							matched = value -- 308
						end -- 308
					end -- 308
					local github = (((("https://github.com/" .. repository) .. "/releases/download/") .. release.tag_name) .. "/") .. file -- 311
					if not matched or type(matched.size) ~= "number" or matched.size < 1 or math.floor(matched.size) ~= matched.size or linuxInstallation and matched.size > 2 * 1024 * 1024 * 1024 or type(matched.digest) ~= "string" or #matched.digest ~= 71 or (string.find(matched.digest, "sha256:", 1, true)) ~= 1 or (string.match( -- 311
						string.sub(matched.digest, 8), -- 319
						"^[0-9a-f]+$" -- 319
					)) == nil or matched.browser_download_url ~= github then -- 319
						resolve(nil, {success = false, message = "GitHub asset metadata is invalid: " .. file}) -- 321
						return -- 322
					end -- 322
					packages[platform] = { -- 324
						file = file, -- 325
						size = matched.size, -- 326
						sha256 = string.sub(matched.digest, 8), -- 327
						github = github -- 328
					} -- 328
				end -- 328
				emit(options, 1, "GitHub release metadata is ready", "GitHub") -- 331
				resolve(nil, {success = true, snapshot = {source = "GitHub", version = release.tag_name, publishedAt = release.published_at, packages = packages}}) -- 332
			end) -- 269
		end -- 268
	) -- 268
end -- 266
____exports.verifyPackage = function(root, item, options) return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 344
	return ____awaiter_resolve( -- 344
		nil, -- 344
		runGit( -- 348
			root, -- 349
			(((("verify-update-package " .. quoteGitArgument(item.file)) .. " ") .. quoteGitArgument(item.sha256)) .. " ") .. tostring(item.size), -- 349
			{timeout = 300, isCanceled = options.isCanceled} -- 351
		) -- 351
	) -- 351
end) end -- 351
local downloadRequestTimeout = 300 -- 354
local downloadIdleTimeout = 60 -- 355
local function discardDownload(path) -- 357
	if not Content:exist(path) or Content:remove(path) then -- 357
		return -- 358
	end -- 358
	thread(function() -- 361
		local deadline = App.runningTime + downloadRequestTimeout + 1 -- 362
		local delay = 1 -- 363
		repeat -- 363
			do -- 363
				sleep(delay) -- 365
				if not Content:exist(path) or Content:remove(path) then -- 365
					return -- 366
				end -- 366
				delay = math.min(delay * 2, 10) -- 367
			end -- 367
		until not (App.runningTime < deadline) -- 367
	end) -- 361
end -- 357
local function packageFailure(options, source, reason) -- 372
	local ____this_7 -- 372
	____this_7 = options -- 373
	local ____opt_6 = ____this_7.onFailure -- 373
	if ____opt_6 ~= nil then -- 373
		____opt_6(____this_7, source, reason) -- 373
	end -- 373
	return nil -- 374
end -- 372
local function gitTransferStage(status) -- 379
	if status.state ~= "running" then -- 379
		return nil -- 380
	end -- 380
	local message = string.lower(status.message or "") -- 381
	if message == "running git clone" or message == "starting clone" then -- 381
		return "connecting" -- 382
	end -- 382
	if message == "downloading lfs objects" then -- 382
		return "lfs-batch" -- 383
	end -- 383
	if __TS__StringStartsWith(message, "downloading lfs objects ") then -- 383
		return "lfs-download" -- 384
	end -- 384
	local sideband = string.gsub(message, "^remote:%s*", "") -- 385
	local stage = string.match(sideband, "^(%a+) objects") -- 386
	if stage == "enumerating" or stage == "counting" or stage == "compressing" or stage == "receiving" then -- 386
		return stage -- 387
	end -- 387
	if __TS__StringStartsWith(sideband, "total ") then -- 387
		return "pack" -- 388
	end -- 388
	return nil -- 389
end -- 379
local function prepareFromAtomGit(ref, resolvePackage, options, githubVersion) -- 392
	return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 392
		local root = Path(Content.writablePath, ".download") -- 398
		local candidateName = ((("dora-update-" .. tostring(os.time())) .. "-") .. tostring(App.rand)) .. "-atomgit" -- 399
		local candidatePath = Path(root, candidateName) -- 400
		local keepPackage = false -- 401
		local ____hasReturned, ____returnValue -- 401
		local ____try = __TS__AsyncAwaiter(function() -- 401
			emit(options, 0.02, githubVersion and "Checking signed template metadata" or "Connecting to AtomGit LFS", githubVersion and "GitHub" or "AtomGit") -- 403
			local stage -- 404
			local lastProgress = 0 -- 405
			local lastBytes = 0 -- 406
			local lastActivity = App.runningTime -- 407
			local timedOut = false -- 408
			local clone = __TS__Await(runGit( -- 409
				root, -- 410
				(((((("clone " .. quoteGitArgument(ATOMGIT_RELEASES_REMOTE)) .. " ") .. quoteGitArgument(candidateName)) .. " --branch ") .. quoteGitArgument(ref)) .. " --depth 1") .. (githubVersion and " --no-lfs" or ""),
				{ -- 412
					timeout = 1800, -- 413
					isCanceled = function() -- 414
						local ____this_9 -- 414
						____this_9 = options -- 415
						local ____opt_8 = ____this_9.isCanceled -- 415
						if ____opt_8 and ____opt_8(____this_9) then -- 415
							return true -- 415
						end -- 415
						if stage ~= nil then -- 415
							local idleLimit = stage == "connecting" and 90 or 120 -- 417
							timedOut = App.runningTime - lastActivity >= idleLimit -- 418
						end -- 418
						return timedOut -- 420
					end, -- 414
					onStatus = function(____, status) -- 422
						local nextStage = gitTransferStage(status) -- 423
						local bytes = status.transferredBytes or 0 -- 424
						local message = status.message or "" -- 425
						local percent = string.match(message, "(%d+)%%") -- 426
						local lfsCount = string.match(message, "^downloading LFS objects (%d+)/") -- 427
						local progress = tonumber(percent or lfsCount) or 0 -- 428
						if nextStage ~= stage or bytes > lastBytes or progress > lastProgress then -- 428
							lastActivity = App.runningTime -- 429
						end -- 429
						lastBytes = nextStage == stage and math.max(bytes, lastBytes) or bytes -- 430
						lastProgress = nextStage == stage and math.max(progress, lastProgress) or progress -- 431
						stage = nextStage -- 432
						if not githubVersion then -- 432
							emit( -- 433
								options, -- 433
								math.max( -- 433
									0.03, -- 433
									math.min(0.85, status.progress * 0.85) -- 433
								), -- 433
								status.message or "Downloading update from AtomGit LFS", -- 434
								"AtomGit" -- 434
							) -- 434
						end -- 434
					end -- 422
				} -- 422
			)) -- 422
			if timedOut then -- 422
				____hasReturned = true -- 438
				____returnValue = packageFailure(options, "AtomGit", "timeout") -- 438
				return -- 438
			end -- 438
			if not clone.success then -- 438
				local ____opt_10 = clone.message -- 438
				if ____opt_10 and __TS__StringIncludes(clone.message, "failed integrity check") then -- 438
					____hasReturned = true -- 440
					____returnValue = packageFailure(options, "AtomGit", "integrity") -- 440
					return -- 440
				end -- 440
				____hasReturned = true -- 441
				____returnValue = packageFailure(options, "AtomGit", githubVersion and "metadataDownload" or "transfer") -- 441
				return -- 441
			end -- 441
			local commit = gitHeadFromStatus(clone.status) -- 443
			if not commit then -- 443
				____hasReturned = true -- 444
				____returnValue = packageFailure(options, "AtomGit", "revision") -- 444
				return -- 444
			end -- 444
			local signature = __TS__Await(runGit( -- 445
				candidatePath, -- 445
				"verify-update " .. quoteGitArgument(commit), -- 445
				{timeout = 60, isCanceled = options.isCanceled} -- 445
			)) -- 445
			if not signature.success then -- 445
				____hasReturned = true -- 449
				____returnValue = packageFailure(options, "AtomGit", "signature") -- 449
				return -- 449
			end -- 449
			local item = resolvePackage(candidatePath, commit) -- 450
			if not item then -- 450
				____hasReturned = true -- 451
				____returnValue = packageFailure(options, "AtomGit", "revision") -- 451
				return -- 451
			end -- 451
			if githubVersion then -- 451
				____hasReturned = true -- 453
				____returnValue = prepareFromGitHub( -- 453
					__TS__ObjectAssign({}, item, {github = (("https://github.com/IppClub/Dora-SSR/releases/download/" .. githubVersion) .. "/") .. item.file}), -- 453
					options -- 456
				) -- 456
				return -- 453
			end -- 453
			emit(options, 0.9, "Verifying update package", "AtomGit") -- 458
			local verified = __TS__Await(____exports.verifyPackage(candidatePath, item, options)) -- 459
			if not verified.success then -- 459
				____hasReturned = true -- 460
				____returnValue = packageFailure(options, "AtomGit", "integrity") -- 460
				return -- 460
			end -- 460
			keepPackage = true -- 461
			____hasReturned = true -- 462
			____returnValue = { -- 462
				source = "AtomGit", -- 462
				file = Path(candidatePath, item.file), -- 462
				cleanupPath = candidatePath -- 462
			} -- 462
			return -- 462
		end) -- 462
		____try = ____try.finally( -- 462
			____try, -- 462
			function() -- 462
				return __TS__AsyncAwaiter(function() -- 462
					if not keepPackage then -- 462
						discardDownload(candidatePath) -- 464
					end -- 464
				end) -- 464
			end -- 464
		) -- 464
		__TS__Await(____try) -- 402
		if ____hasReturned then -- 402
			return ____awaiter_resolve(nil, ____returnValue) -- 402
		end -- 402
	end) -- 402
end -- 392
local function downloadReleaseFile(url, target, options) -- 470
	local interrupted = false -- 471
	local receivedAll = false -- 472
	local bytes = 0 -- 473
	local total = 0 -- 474
	local lastByteAt = App.runningTime -- 475
	local handle = HttpClient:download( -- 476
		url, -- 476
		target, -- 476
		downloadRequestTimeout, -- 476
		function(failed, current, expected) -- 476
			if failed then -- 476
				interrupted = true -- 477
			end -- 477
			if interrupted then -- 477
				return true -- 478
			end -- 478
			if current > bytes then -- 478
				bytes = current -- 480
				lastByteAt = App.runningTime -- 481
			end -- 481
			total = expected -- 483
			if current == expected and current > 0 then -- 483
				receivedAll = true -- 484
			end -- 484
			return false -- 485
		end -- 476
	) -- 476
	if handle == 0 then -- 476
		return "transfer" -- 487
	end -- 487
	local inactive = false -- 488
	local reportedBytes = 0 -- 489
	local failure -- 490
	wait(function() -- 491
		if interrupted then -- 491
			return true -- 492
		end -- 492
		local ____this_13 -- 492
		____this_13 = options -- 493
		local ____opt_12 = ____this_13.isCanceled -- 493
		local canceled = ____opt_12 and ____opt_12(____this_13) -- 493
		if canceled or App.runningTime - lastByteAt >= downloadIdleTimeout then -- 493
			failure = canceled and "transfer" or "timeout" -- 495
			interrupted = true -- 496
			HttpClient:cancel(handle) -- 497
			return true -- 498
		end -- 498
		if bytes > reportedBytes then -- 498
			reportedBytes = bytes -- 501
			emit( -- 502
				options, -- 502
				total > 0 and math.max( -- 502
					0.03, -- 502
					math.min(0.85, bytes / total * 0.85) -- 502
				) or 0.03, -- 502
				"Downloading update from GitHub Releases", -- 503
				"GitHub" -- 503
			) -- 503
		end -- 503
		if HttpClient:isRequestActive(handle) then -- 503
			return false -- 505
		end -- 505
		if inactive then -- 505
			return true -- 506
		end -- 506
		inactive = true -- 507
		return false -- 508
	end) -- 491
	return (interrupted or not receivedAll) and (failure or "transfer") or nil -- 510
end -- 470
prepareFromGitHub = function(item, options) -- 513
	return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 513
		local candidatePath = Path( -- 517
			Content.writablePath, -- 517
			".download", -- 517
			((("dora-update-" .. tostring(os.time())) .. "-") .. tostring(App.rand)) .. "-github" -- 517
		) -- 517
		if not Content:mkdir(candidatePath) then -- 517
			return ____awaiter_resolve( -- 517
				nil, -- 517
				packageFailure(options, "GitHub", "storage") -- 518
			) -- 518
		end -- 518
		local keepPackage = false -- 519
		local ____hasReturned, ____returnValue -- 519
		local ____try = __TS__AsyncAwaiter(function() -- 519
			local target = Path(candidatePath, item.file) -- 521
			emit(options, 0.02, "Connecting to GitHub Releases", "GitHub") -- 522
			local failure = __TS__Await(__TS__New( -- 523
				__TS__Promise, -- 523
				function(____, resolve, reject) return thread(function() -- 523
					do -- 523
						local function ____catch(err) -- 523
							reject(nil, err) -- 527
						end -- 527
						local ____try, ____hasReturned = pcall(function() -- 527
							resolve( -- 525
								nil, -- 525
								downloadReleaseFile(item.github, target, options) -- 525
							) -- 525
						end) -- 525
						if not ____try then -- 525
							____catch(____hasReturned) -- 525
						end -- 525
					end -- 525
				end) end -- 523
			)) -- 523
			if failure then -- 523
				____hasReturned = true -- 530
				____returnValue = packageFailure(options, "GitHub", failure) -- 530
				return -- 530
			end -- 530
			emit(options, 0.9, "Verifying update package", "GitHub") -- 531
			local verified = __TS__Await(____exports.verifyPackage(candidatePath, item, options)) -- 532
			if not verified.success then -- 532
				____hasReturned = true -- 533
				____returnValue = packageFailure(options, "GitHub", "integrity") -- 533
				return -- 533
			end -- 533
			keepPackage = true -- 534
			____hasReturned = true -- 535
			____returnValue = {source = "GitHub", file = target, cleanupPath = candidatePath} -- 535
			return -- 535
		end) -- 535
		____try = ____try.finally( -- 535
			____try, -- 535
			function() -- 535
				return __TS__AsyncAwaiter(function() -- 535
					if not keepPackage then -- 535
						discardDownload(candidatePath) -- 537
					end -- 537
				end) -- 537
			end -- 537
		) -- 537
		__TS__Await(____try) -- 520
		if ____hasReturned then -- 520
			return ____awaiter_resolve(nil, ____returnValue) -- 520
		end -- 520
	end) -- 520
end -- 513
____exports.prepareUpdatePackage = function(snapshot, platform, options) -- 541
	if options == nil then -- 541
		options = {} -- 544
	end -- 544
	return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 544
		Content:mkdir(Path(Content.writablePath, ".download")) -- 546
		if options.isCanceled and options:isCanceled() then -- 546
			return ____awaiter_resolve(nil, nil) -- 546
		end -- 546
		if snapshot.source == "AtomGit" then -- 546
			local item = snapshot.manifest.packages[platform] -- 549
			if not item then -- 549
				return ____awaiter_resolve(nil, nil) -- 549
			end -- 549
			return ____awaiter_resolve( -- 549
				nil, -- 549
				prepareFromAtomGit( -- 551
					item.ref, -- 551
					function(_path, commit) return commit == item.commit and item or nil end, -- 551
					options -- 551
				) -- 551
			) -- 551
		end -- 551
		local item = snapshot.packages[platform] -- 553
		if not item then -- 553
			return ____awaiter_resolve(nil, nil) -- 553
		end -- 553
		return ____awaiter_resolve( -- 553
			nil, -- 553
			prepareFromGitHub(item, options) -- 555
		) -- 555
	end) -- 555
end -- 541
--- Resolve an exact build even when the stable channel has already advanced.
____exports.preparePinnedUpdatePackage = function(version, revision, platform, options, source) -- 559
	if options == nil then -- 559
		options = {} -- 563
	end -- 563
	return __TS__AsyncAwaiter(function(____awaiter_resolve) -- 563
		local root = Path(Content.writablePath, ".download") -- 566
		if not Content:mkdir(root) and not Content:isdir(root) then -- 566
			return ____awaiter_resolve( -- 566
				nil, -- 566
				packageFailure(options, source or "AtomGit", "storage") -- 567
			) -- 567
		end -- 567
		local file = updatePackageFilename(version, platform) -- 568
		local cached = ____exports.loadCachedUpdateManifest().snapshot -- 569
		local ____temp_16 -- 570
		if (cached and cached.source) == "AtomGit" and cached.manifest.version == version and cached.manifest.revision == revision then -- 570
			____temp_16 = cached.manifest.packages[platform] -- 571
		else -- 571
			____temp_16 = nil -- 571
		end -- 571
		local item = ____temp_16 -- 570
		local preferGitHub = item ~= nil and (source == "GitHub" or source == nil and not localeIsChinese(App.locale)) -- 572
		if item and preferGitHub then -- 572
			local prepared = __TS__Await(prepareFromGitHub(item, options)) -- 574
			if prepared or source == "GitHub" then -- 574
				return ____awaiter_resolve(nil, prepared) -- 574
			end -- 574
		end -- 574
		local ref = (((("refs/tags/" .. version) .. "-") .. tostring(revision)) .. "-") .. platform -- 577
		local prepared = __TS__Await(prepareFromAtomGit( -- 578
			ref, -- 578
			function(path, commit) -- 578
				if item and item.commit ~= commit then -- 578
					return nil -- 579
				end -- 579
				local metadata = Path(path, "package.json") -- 580
				local text = Content:exist(metadata) and Content:read(metadata, 0, 4097) or nil -- 581
				if not text or #text > 4096 then -- 581
					return nil -- 582
				end -- 582
				local data, ____error = json.decode(text) -- 583
				if ____error ~= nil or type(data) ~= "table" or data == nil then -- 583
					return nil -- 584
				end -- 584
				local pkg = data -- 585
				if pkg.schemaVersion ~= 1 or pkg.platform ~= platform or pkg.version ~= version or pkg.revision ~= revision or pkg.file ~= file or type(pkg.size) ~= "number" or pkg.size < 1 or pkg.size > 2 * 1024 * 1024 * 1024 or math.floor(pkg.size) ~= pkg.size or type(pkg.sha256) ~= "string" or #pkg.sha256 ~= 64 or (string.match(pkg.sha256, "^[0-9a-f]+$")) == nil then -- 585
					return nil -- 589
				end -- 589
				if item and (item.sha256 ~= pkg.sha256 or item.size ~= pkg.size) then -- 589
					return nil -- 590
				end -- 590
				return {file = file, size = pkg.size, sha256 = pkg.sha256} -- 591
			end, -- 578
			options, -- 592
			source == "GitHub" and version or nil -- 592
		)) -- 592
		local ____prepared_18 = prepared -- 593
		if ____prepared_18 == nil then -- 593
			local ____temp_17 -- 593
			if source == nil and item and not preferGitHub then -- 593
				____temp_17 = __TS__Await(prepareFromGitHub(item, options)) -- 593
			else -- 593
				____temp_17 = nil -- 593
			end -- 593
			____prepared_18 = ____temp_17 -- 593
		end -- 593
		return ____awaiter_resolve(nil, ____prepared_18) -- 593
	end) -- 593
end -- 559
return ____exports -- 559