-- [tsx]: GoPanel.tsx
local ____lualib = require("lualib_bundle") -- 1
local __TS__ObjectAssign = ____lualib.__TS__ObjectAssign -- 1
local __TS__StringEndsWith = ____lualib.__TS__StringEndsWith -- 1
local __TS__SparseArrayNew = ____lualib.__TS__SparseArrayNew -- 1
local __TS__SparseArrayPush = ____lualib.__TS__SparseArrayPush -- 1
local __TS__SparseArraySpread = ____lualib.__TS__SparseArraySpread -- 1
local ____exports = {} -- 1
local ____DoraX = require("DoraX") -- 2
local React = ____DoraX.React -- 2
local toNode = ____DoraX.toNode -- 2
local ____Dora = require("Dora") -- 3
local App = ____Dora.App -- 3
local Node = ____Dora.Node -- 3
local Vec2 = ____Dora.Vec2 -- 3
local ScrollArea = require("UI.Control.Basic.ScrollArea") -- 4
local ____Gamepad = require("Dev.Mobile.Gamepad") -- 26
local attachGamepad = ____Gamepad.attachGamepad -- 26
local ____NativeControls = require("Dev.Mobile.NativeControls") -- 27
local NativeDownloadProgress = ____NativeControls.NativeDownloadProgress -- 27
local ____Manifest = require("Tools.SelfUpdater.Manifest") -- 28
local windowsUpdatePlatform = ____Manifest.windowsUpdatePlatform -- 28
local Updater = require("Tools.SelfUpdater.Service") -- 29
local function vertices(width, height, radius) -- 6
	if radius == nil then -- 6
		radius = 14 -- 6
	end -- 6
	local result = {} -- 7
	for ____, corner in ipairs({{x = width - radius, y = radius, start = -math.pi / 2}, {x = width - radius, y = height - radius, start = 0}, {x = radius, y = height - radius, start = math.pi / 2}, {x = radius, y = radius, start = math.pi}}) do -- 8
		do -- 8
			local i = 0 -- 9
			while i <= 6 do -- 9
				local angle = corner.start + i * math.pi / 12 -- 9
				result[#result + 1] = Vec2( -- 9
					corner.x + math.cos(angle) * radius, -- 9
					corner.y + math.sin(angle) * radius -- 9
				) -- 9
				i = i + 1 -- 9
			end -- 9
		end -- 9
	end -- 9
	return result -- 11
end -- 6
local function MobilePanelSurface(props) -- 13
	return React.createElement( -- 14
		"draw-node", -- 14
		{renderOrder = props.renderOrder}, -- 14
		React.createElement( -- 14
			"polygon-shape", -- 14
			{ -- 14
				verts = vertices(props.width, props.height, 24), -- 14
				fillColor = 4280361509, -- 14
				borderWidth = 1, -- 14
				borderColor = 4283585624 -- 14
			} -- 14
		) -- 14
	) -- 14
end -- 13
local function MobileButton(props) -- 16
	local height = props.height or 48 -- 17
	return React.createElement( -- 18
		"node", -- 18
		{ -- 18
			tag = props.tag, -- 18
			x = props.x, -- 18
			y = props.y, -- 18
			width = props.width, -- 18
			height = height, -- 18
			anchorX = 0, -- 18
			anchorY = 0, -- 18
			touchEnabled = not props.disabled, -- 18
			swallowTouches = true, -- 18
			onTapped = props.onTapped -- 18
		}, -- 18
		React.createElement( -- 18
			"draw-node", -- 18
			{renderOrder = props.renderOrder}, -- 18
			React.createElement( -- 18
				"polygon-shape", -- 18
				{ -- 18
					verts = vertices(props.width, height), -- 18
					fillColor = props.primary and 4294954035 or 4281282868, -- 18
					borderWidth = 1, -- 18
					borderColor = props.primary and 4294958435 or 4283585624 -- 18
				} -- 18
			) -- 18
		), -- 18
		React.createElement("label", { -- 18
			x = props.width / 2, -- 18
			y = height / 2, -- 18
			renderOrder = 0, -- 18
			fontName = "sarasa-mono-sc-regular", -- 18
			fontSize = props.fontSize or 17, -- 18
			text = props.text, -- 18
			color3 = props.primary and 1512202 or 16052712 -- 18
		}) -- 18
	) -- 18
end -- 16
local function MobileChoiceButton(props) -- 23
	return React.createElement( -- 24
		"node", -- 24
		{opacity = props.disabled and 0.45 or 1}, -- 24
		React.createElement( -- 24
			MobileButton, -- 24
			__TS__ObjectAssign({}, props, {height = 40, fontSize = 14, primary = props.selected}) -- 24
		) -- 24
	) -- 24
end -- 23
____exports.createGoUpdaterPanel = function(onClosed) -- 32
	if Updater.getState().phase == "idle" then -- 32
		Updater.checkForUpdates() -- 33
	end -- 33
	local host = Node() -- 34
	host.order = 16000 -- 35
	host.renderOrder = 16000 -- 35
	host.renderGroup = false -- 35
	local serial = -1 -- 36
	local confirm = false -- 37
	local details = false -- 38
	local scroll -- 39
	local maxScroll = 0 -- 40
	local zh = (string.match(App.locale, "^zh")) ~= nil -- 41
	local function close() -- 42
		return host:removeFromParent(true) -- 42
	end -- 42
	host:onCleanup(onClosed) -- 43
	local render -- 44
	render = function() -- 44
		local contentHeight -- 44
		local state = Updater.getState() -- 45
		serial = state.serial -- 46
		local offset = scroll and scroll.offset -- 47
		host:removeAllChildren() -- 48
		host.scaleX = App.devicePixelRatio -- 49
		host.scaleY = App.devicePixelRatio -- 49
		local safe = App.safeArea -- 50
		local width = math.min(460, safe.width - 24) -- 51
		local height = math.min(560, safe.height - 24) -- 52
		local x = safe.left + (safe.width - width) / 2 - App.visualSize.width / 2 -- 53
		local y = safe.bottom + (safe.height - height) / 2 - App.visualSize.height / 2 -- 54
		local busy = state.phase == "checking" or state.phase == "downloading" or state.phase == "canceling" or state.phase == "installing" -- 55
		local viewHeight = math.max(40, height - 160) -- 56
		local viewportWidth = width - 44 -- 57
		local contentWidth = viewportWidth - 18 -- 60
		local title = state.phase == "ready" and (zh and "更新已准备好" or "Update ready") or (state.ignored and (zh and "已忽略此版本" or "This version is ignored") or (state.available and (zh and "有可用更新" or "Update available") or (state.phase == "checking" and (zh and "正在检查更新…" or "Checking for updates…") or (state.comparison == 1 and (zh and "当前版本高于稳定版" or "Newer than stable") or (zh and "引擎更新" or "Engine update"))))) -- 61
		local function text(value, top, size, color) -- 62
			if size == nil then -- 62
				size = 14 -- 62
			end -- 62
			if color == nil then -- 62
				color = 16052712 -- 62
			end -- 62
			return React.createElement("label", { -- 62
				x = 0, -- 62
				y = contentHeight - top, -- 62
				anchorX = 0, -- 62
				anchorY = 1, -- 62
				fontName = "sarasa-mono-sc-regular", -- 62
				fontSize = size, -- 62
				renderOrder = 0, -- 62
				text = value, -- 62
				textWidth = contentWidth, -- 62
				alignment = "Left", -- 62
				color3 = color -- 62
			}) -- 62
		end -- 62
		local function click(action) -- 63
			return function() -- 63
				action() -- 63
				if host.parent then -- 63
					render() -- 63
				end -- 63
			end -- 63
		end -- 63
		local ____temp_6 -- 64
		if confirm and state.linuxRepository then -- 64
			____temp_6 = zh and "请先保存作品。在引擎所在设备完成安装后，手动重启引擎。" or "Save your work. Finish installation on the engine desktop and restart Dora manually." -- 64
		else -- 64
			local ____confirm_5 -- 64
			if confirm then -- 64
				____confirm_5 = zh and "请先保存作品。确认后安装并重启；Android 将打开系统安装器。" or "Save your work first. Installation restarts the engine or opens the Android installer." -- 64
			else -- 64
				local ____state_usedCache_4 -- 64
				if state.usedCache then -- 64
					____state_usedCache_4 = zh and "当前为离线缓存结果，请联网重新检查。" or "Offline cached result. Check again online." -- 64
				else -- 64
					local ____opt_2 = state.progress -- 64
					____state_usedCache_4 = ____opt_2 and ____opt_2.message or state.message -- 64
				end -- 64
				____confirm_5 = ____state_usedCache_4 -- 64
			end -- 64
			____temp_6 = ____confirm_5 -- 64
		end -- 64
		local message = ____temp_6 -- 64
		local messageHeight = message ~= "" and (state.linuxRepository and 160 or 100) or 0 -- 66
		contentHeight = 180 + messageHeight -- 67
		if state.releaseUrl then -- 67
			contentHeight = contentHeight + 48 -- 68
		end -- 68
		contentHeight = contentHeight + 46 -- 69
		if state.canIgnore then -- 69
			contentHeight = contentHeight + 46 -- 70
		end -- 70
		if details then -- 70
			contentHeight = contentHeight + (120 + (state.windows and state.canDownload and 100 or 0) + ((state.prepared or state.canDownload) and 50 or 0)) -- 71
		end -- 71
		local function scrollNode() -- 72
			scroll = ScrollArea({ -- 73
				width = viewportWidth, -- 73
				height = viewHeight, -- 73
				viewWidth = viewportWidth, -- 73
				viewHeight = contentHeight, -- 73
				paddingX = 0, -- 73
				paddingY = 0, -- 73
				scrollBar = true -- 73
			}) -- 73
			scroll.tag = "engine-update-scroll" -- 74
			scroll.renderOrder = 0 -- 74
			maxScroll = math.max(0, contentHeight - viewHeight) -- 75
			local top = 180 + messageHeight -- 76
			local notesTop = top -- 77
			if state.releaseUrl then -- 77
				top = top + 48 -- 77
			end -- 77
			local detailTop = top -- 78
			top = top + 46 -- 78
			local ignoreTop = top -- 79
			if state.canIgnore then -- 79
				top = top + 46 -- 79
			end -- 79
			local descriptionTop = top -- 80
			top = top + 120 -- 80
			local graphicsTop = top -- 81
			if state.windows and state.canDownload then -- 81
				top = top + 100 -- 82
			end -- 82
			local repairTop = top -- 83
			local ____toNode_17 = toNode -- 84
			local ____React_createElement_16 = React.createElement -- 84
			local ____array_15 = __TS__SparseArrayNew( -- 84
				"node", -- 84
				{ -- 84
					width = contentWidth, -- 84
					height = contentHeight, -- 84
					anchorX = 0, -- 84
					anchorY = 0, -- 84
					y = viewHeight - contentHeight -- 84
				}, -- 84
				text(title, 0, 15, 16763955), -- 85
				text(state.targetVersion or "—", 30, 24), -- 86
				text(((zh and "当前版本" or "Installed") .. " ") .. state.currentVersion, 70, 12, 11055037), -- 87
				text( -- 88
					(state.packagePlatform or state.platform) .. (state.packageSize and (" · " .. string.format("%.1f", state.packageSize / 1048576)) .. " MiB" or ""), -- 88
					96, -- 88
					12, -- 88
					11055037 -- 88
				) -- 88
			) -- 88
			local ____state_linuxRepository_7 -- 89
			if state.linuxRepository then -- 89
				____state_linuxRepository_7 = text("GitHub · " .. state.linuxRepository, 132, 13) -- 89
			else -- 89
				____state_linuxRepository_7 = React.createElement( -- 89
					"node", -- 89
					nil, -- 89
					React.createElement( -- 89
						MobileChoiceButton, -- 90
						{ -- 90
							tag = "engine-update-source-atomgit", -- 90
							renderOrder = 0, -- 90
							x = 0, -- 90
							y = contentHeight - 165, -- 90
							width = (contentWidth - 10) / 2, -- 90
							text = "AtomGit", -- 90
							selected = state.source == "AtomGit", -- 90
							disabled = busy or state.prepared, -- 90
							onTapped = click(function() -- 90
								Updater.checkForUpdates("AtomGit") -- 90
							end) -- 90
						} -- 90
					), -- 90
					React.createElement( -- 90
						MobileChoiceButton, -- 91
						{ -- 91
							tag = "engine-update-source-github", -- 91
							renderOrder = 0, -- 91
							x = 10 + (contentWidth - 10) / 2, -- 91
							y = contentHeight - 165, -- 91
							width = (contentWidth - 10) / 2, -- 91
							text = "GitHub", -- 91
							selected = state.source == "GitHub", -- 91
							disabled = busy or state.prepared, -- 91
							onTapped = click(function() -- 91
								Updater.checkForUpdates("GitHub") -- 91
							end) -- 91
						} -- 91
					) -- 91
				) -- 91
			end -- 91
			__TS__SparseArrayPush(____array_15, ____state_linuxRepository_7) -- 91
			local ____temp_8 -- 93
			if messageHeight > 0 then -- 93
				____temp_8 = text(message, 180, 12, 11055037) -- 93
			else -- 93
				____temp_8 = nil -- 93
			end -- 93
			__TS__SparseArrayPush(____array_15, ____temp_8) -- 93
			local ____state_progress_9 -- 94
			if state.progress then -- 94
				____state_progress_9 = React.createElement(NativeDownloadProgress, { -- 94
					x = 0, -- 94
					y = contentHeight - 248, -- 94
					width = contentWidth, -- 94
					progress = state.progress.progress, -- 94
					renderOrder = 0 -- 94
				}) -- 94
			else -- 94
				____state_progress_9 = nil -- 94
			end -- 94
			__TS__SparseArrayPush(____array_15, ____state_progress_9) -- 94
			local ____state_releaseUrl_10 -- 95
			if state.releaseUrl then -- 95
				____state_releaseUrl_10 = React.createElement( -- 95
					MobileButton, -- 95
					{ -- 95
						renderOrder = 0, -- 95
						tag = "engine-update-notes", -- 95
						x = 0, -- 95
						y = contentHeight - notesTop - 36, -- 95
						width = contentWidth, -- 95
						height = 36, -- 95
						fontSize = 13, -- 95
						text = zh and "查看发布说明" or "Release notes", -- 95
						onTapped = function() return App:openURL(state.releaseUrl) end -- 95
					} -- 95
				) -- 95
			else -- 95
				____state_releaseUrl_10 = nil -- 95
			end -- 95
			__TS__SparseArrayPush( -- 95
				____array_15, -- 95
				____state_releaseUrl_10, -- 95
				React.createElement( -- 95
					MobileButton, -- 96
					{ -- 96
						renderOrder = 0, -- 96
						tag = "engine-update-details", -- 96
						x = 0, -- 96
						y = contentHeight - detailTop - 34, -- 96
						width = contentWidth, -- 96
						height = 34, -- 96
						fontSize = 12, -- 96
						text = details and (zh and "收起安装信息" or "Hide installation info") or (zh and "安装选项与校验信息" or "Installation and verification"), -- 96
						onTapped = click(function() -- 96
							details = not details -- 96
						end) -- 96
					} -- 96
				) -- 96
			) -- 96
			local ____state_canIgnore_11 -- 97
			if state.canIgnore then -- 97
				____state_canIgnore_11 = React.createElement( -- 97
					MobileButton, -- 97
					{ -- 97
						renderOrder = 0, -- 97
						tag = "engine-update-ignore", -- 97
						x = 0, -- 97
						y = contentHeight - ignoreTop - 34, -- 97
						width = contentWidth, -- 97
						height = 34, -- 97
						fontSize = 12, -- 97
						text = zh and "忽略此版本" or "Ignore this version", -- 97
						onTapped = function() -- 97
							if Updater.ignoreUpdate() then -- 97
								close() -- 97
							end -- 97
						end -- 97
					} -- 97
				) -- 97
			else -- 97
				____state_canIgnore_11 = nil -- 97
			end -- 97
			__TS__SparseArrayPush(____array_15, ____state_canIgnore_11) -- 97
			local ____details_12 -- 98
			if details then -- 98
				____details_12 = text(state.platform == "Linux" and not state.linuxRepository and (zh and "请通过原安装渠道更新，或下载相应的 AppImage。" or "Update through the original package source or download the matching AppImage.") or (zh and "项目和设置保留。安装前校验大小、SHA-256；AtomGit 另验证发布签名。\nmacOS 的 Homebrew 用户也可使用 brew upgrade。" or "Projects and settings are preserved. Package size, SHA-256 and AtomGit signatures are verified.\nHomebrew users can also use brew upgrade."), descriptionTop, 12, 11055037) -- 98
			else -- 98
				____details_12 = nil -- 98
			end -- 98
			__TS__SparseArrayPush(____array_15, ____details_12) -- 98
			local ____temp_13 -- 99
			if details and state.windows and state.canDownload and state.packagePlatform then -- 99
				____temp_13 = React.createElement( -- 99
					"node", -- 99
					nil, -- 99
					React.createElement( -- 99
						MobileButton, -- 100
						{ -- 100
							renderOrder = 0, -- 100
							tag = "engine-update-d3d12", -- 100
							x = 0, -- 100
							y = contentHeight - graphicsTop - 40, -- 100
							width = contentWidth, -- 100
							height = 40, -- 100
							fontSize = 13, -- 100
							text = zh and "下载 D3D12 图形版本" or "Download D3D12 backend", -- 100
							onTapped = click(function() -- 100
								Updater.downloadUpdate(windowsUpdatePlatform( -- 100
									"d3d12", -- 100
									__TS__StringEndsWith(state.packagePlatform, "-msi") -- 100
								)) -- 100
							end) -- 100
						} -- 100
					), -- 100
					React.createElement( -- 100
						MobileButton, -- 101
						{ -- 101
							renderOrder = 0, -- 101
							tag = "engine-update-opengl", -- 101
							x = 0, -- 101
							y = contentHeight - graphicsTop - 90, -- 101
							width = contentWidth, -- 101
							height = 40, -- 101
							fontSize = 13, -- 101
							text = zh and "下载 OpenGL 兼容版本" or "Download OpenGL backend", -- 101
							onTapped = click(function() -- 101
								Updater.downloadUpdate(windowsUpdatePlatform( -- 101
									"wgl", -- 101
									__TS__StringEndsWith(state.packagePlatform, "-msi") -- 101
								)) -- 101
							end) -- 101
						} -- 101
					) -- 101
				) -- 101
			else -- 101
				____temp_13 = nil -- 102
			end -- 102
			__TS__SparseArrayPush(____array_15, ____temp_13) -- 102
			local ____temp_14 -- 103
			if details and (state.canDownload and state.comparison == 0 or state.prepared) then -- 103
				____temp_14 = React.createElement( -- 103
					MobileButton, -- 103
					{ -- 103
						renderOrder = 0, -- 103
						tag = "engine-update-repair", -- 103
						x = 0, -- 103
						y = contentHeight - repairTop - 40, -- 103
						width = contentWidth, -- 103
						height = 40, -- 103
						fontSize = 13, -- 103
						text = state.prepared and (zh and "丢弃安装包" or "Discard package") or (zh and "重新下载安装包" or "Redownload package"), -- 103
						onTapped = click(function() -- 103
							if state.prepared then -- 103
								confirm = false -- 103
								Updater.discardPrepared() -- 103
							else -- 103
								Updater.downloadUpdate() -- 103
							end -- 103
						end) -- 103
					} -- 103
				) -- 103
			else -- 103
				____temp_14 = nil -- 103
			end -- 103
			__TS__SparseArrayPush(____array_15, ____temp_14) -- 103
			local body = ____toNode_17(____React_createElement_16(__TS__SparseArraySpread(____array_15))) -- 84
			if body ~= nil then -- 84
				body:addTo(scroll.view) -- 105
			end -- 105
			scroll.offset = Vec2( -- 105
				0, -- 105
				math.min(maxScroll, offset and offset.y or 0) -- 105
			) -- 105
			return scroll -- 106
		end -- 72
		local ____toNode_27 = toNode -- 108
		local ____React_createElement_26 = React.createElement -- 108
		local ____React_createElement_result_25 = React.createElement( -- 108
			"node", -- 108
			{ -- 108
				x = -App.visualSize.width / 2, -- 108
				y = -App.visualSize.height / 2, -- 108
				width = App.visualSize.width, -- 108
				height = App.visualSize.height, -- 108
				anchorX = 0, -- 108
				anchorY = 0, -- 108
				touchEnabled = true, -- 108
				swallowTouches = true -- 108
			}, -- 108
			React.createElement( -- 108
				"draw-node", -- 108
				{renderOrder = 0}, -- 108
				React.createElement("rect-shape", { -- 108
					width = App.visualSize.width, -- 108
					height = App.visualSize.height, -- 108
					centerX = App.visualSize.width / 2, -- 108
					centerY = App.visualSize.height / 2, -- 108
					fillColor = 2953250826 -- 108
				}) -- 108
			) -- 108
		) -- 108
		local ____React_createElement_24 = React.createElement -- 108
		local ____array_23 = __TS__SparseArrayNew( -- 108
			"node", -- 108
			{ -- 108
				x = x, -- 108
				y = y, -- 108
				width = width, -- 108
				height = height, -- 108
				anchorX = 0, -- 108
				anchorY = 0, -- 108
				touchEnabled = true, -- 108
				swallowTouches = true -- 108
			}, -- 108
			React.createElement(MobilePanelSurface, {width = width, height = height, renderOrder = 0}), -- 108
			React.createElement("label", { -- 108
				x = 22, -- 108
				y = height - 20, -- 108
				anchorX = 0, -- 108
				anchorY = 1, -- 108
				fontName = "sarasa-mono-sc-regular", -- 108
				fontSize = 20, -- 108
				renderOrder = 0, -- 108
				text = zh and "引擎更新" or "Engine update", -- 108
				color3 = 16052712 -- 108
			}), -- 108
			React.createElement(MobileButton, { -- 108
				renderOrder = 0, -- 108
				tag = "engine-update-close", -- 108
				x = width - 64, -- 108
				y = height - 62, -- 108
				width = 44, -- 108
				height = 40, -- 108
				text = "×", -- 108
				onTapped = close -- 108
			}), -- 108
			React.createElement("custom-node", {x = width / 2, y = 86 + viewHeight / 2, onCreate = scrollNode}), -- 108
			React.createElement( -- 108
				MobileButton, -- 117
				{ -- 117
					renderOrder = 0, -- 117
					tag = "engine-update-secondary", -- 117
					x = 22, -- 117
					y = 24, -- 117
					width = (width - 56) / 2, -- 117
					height = 48, -- 117
					fontSize = 14, -- 117
					text = confirm and (zh and "返回" or "Back") or (state.prepared and (zh and "稍后安装" or "Later") or (busy and (zh and "取消" or "Cancel") or (zh and "重新检查" or "Check again"))), -- 117
					onTapped = click(function() -- 117
						if confirm then -- 117
							confirm = false -- 117
						elseif state.prepared then -- 117
							close() -- 117
						elseif busy then -- 117
							Updater.cancelOperation() -- 117
						else -- 117
							Updater.checkForUpdates() -- 117
						end -- 117
					end) -- 117
				} -- 117
			) -- 117
		) -- 117
		local ____temp_22 -- 118
		if state.comparison == -1 and state.canDownload or state.phase == "ready" then -- 118
			____temp_22 = React.createElement( -- 118
				MobileButton, -- 118
				{ -- 118
					renderOrder = 0, -- 118
					tag = "engine-update-primary", -- 118
					x = 34 + (width - 56) / 2, -- 118
					y = 24, -- 118
					width = (width - 56) / 2, -- 118
					height = 48, -- 118
					primary = true, -- 118
					fontSize = 14, -- 118
					text = state.prepared and (confirm and (zh and "确认安装" or "Confirm install") or (state.linuxRepository and (zh and "打开安装包" or "Open package") or (state.platform == "Android" and (zh and "打开安装器" or "Open installer") or (zh and "安装并重启" or "Install & restart")))) or (zh and "下载更新" or "Download update"), -- 118
					onTapped = click(function() -- 118
						if state.prepared then -- 118
							if confirm then -- 118
								confirm = false -- 118
								Updater.installUpdate(true) -- 118
							else -- 118
								confirm = true -- 118
							end -- 118
						else -- 118
							Updater.downloadUpdate() -- 118
						end -- 118
					end) -- 118
				} -- 118
			) -- 118
		else -- 118
			____temp_22 = nil -- 118
		end -- 118
		__TS__SparseArrayPush(____array_23, ____temp_22) -- 118
		local scene = ____toNode_27(____React_createElement_26( -- 108
			"node", -- 108
			nil, -- 108
			____React_createElement_result_25, -- 108
			____React_createElement_24(__TS__SparseArraySpread(____array_23)) -- 108
		)) -- 108
		if scene ~= nil then -- 108
			scene:addTo(host) -- 121
		end -- 121
	end -- 44
	host:schedule(function() -- 123
		if serial ~= Updater.getState().serial then -- 123
			render() -- 123
		end -- 123
		return false -- 123
	end) -- 123
	attachGamepad( -- 124
		host, -- 124
		{ -- 124
			initialTag = "engine-update-primary", -- 124
			isEnabled = function() return host.parent ~= nil end, -- 124
			onBack = close, -- 124
			onScroll = function(amount) -- 124
				if scroll then -- 124
					scroll.offset = Vec2( -- 124
						0, -- 124
						math.max( -- 124
							0, -- 124
							math.min(maxScroll, scroll.offset.y + amount) -- 124
						) -- 124
					) -- 124
				end -- 124
			end -- 124
		} -- 124
	) -- 124
	host:onAppChange(function(setting) -- 125
		if setting == "Size" then -- 125
			render() -- 125
		end -- 125
	end) -- 125
	host:onAppEvent(function(event) -- 126
		if event == "BackButton" then -- 126
			close() -- 126
		end -- 126
	end) -- 126
	render() -- 127
	return host -- 127
end -- 32
return ____exports -- 32