-- Exercise the generated updater and Git command adapter. Model only the Dora
-- host APIs: no desktop opens, real package installation or network required.
local root = assert(arg[1])
package.path = root..'/Assets/Script/?.lua;'..root..'/Assets/Script/Lib/?.lua;'..package.path
local assets = '/opt/dora-ssr/usr/share/dora-ssr/Assets'
local writable = '/tmp/Dora SSR 中文#1%?'
local fork = 'xingwangzhe/Dora-SSR'
local upstream = 'IppClub/Dora-SSR'
local sha = string.rep('ab', 32)
local path = setmetatable({}, {__call = function(_, ...) return table.concat({...}, '/') end})
local function asset(repository, version, arch, format)
 local name = 'dora-ssr-'..version..'-linux-'..arch..'.'..format
 return {name = name, size = 512, digest = 'sha256:'..sha,
  browser_download_url = 'https://github.com/'..repository..'/releases/download/'..version..'/'..name}
end

local function boot(arch, format, repository, assetPath)
 local version = 'v1.10.4'
 local item = asset(repository, version, arch, format)
 local env = {
  runtime = {architectures = {arch == 'aarch64' and 'arm64' or arch}},
  marker = {format = format, arch = arch, repository = repository},
  release = {tag_name = version, published_at = '2026-12-12T12:00:00Z', draft = false, prerelease = false, assets = {item}},
  checks = 0, opens = 0, removes = 0,
 }
 local files = {
  [path(assets, 'DoraInstallation.json')] = 'marker',
  [path(assets, 'GodotRuntimeNotices', 'manifest.json')] = 'runtime',
 }
 package.loaded.Dora = {
  Path = path,
  App = {version = '1.10.3.5', platform = 'Linux', locale = 'zh-CN', runningTime = 10, rand = 161,
   openURL = function(_, url)
    if env.noOpener then error('No handler') end
    env.opens = env.opens + 1
    env.url = url
   end,
   install = function() error('App.install is unsupported on Linux') end},
  Content = {assetPath = assetPath or assets, writablePath = writable,
   exist = function(_, file) return files[file] ~= nil end,
   load = function(_, file) return assert(files[file]) end,
   mkdir = function(_, file) files[file] = 'directory'; return true end,
   remove = function(_, file) files[file] = nil; env.removes = env.removes + 1; return true end,
   unzipAsync = function() error('A native installer is not a ZIP') end},
  json = {decode = function(key) return env[key] end},
  Director = {postNode = {emit = function() end}, systemScheduler = {schedule = function(_, f) f() end}},
  thread = function(f) f() end,
  wait = function(f) for i=1,4 do if f() then return end end; error('Unexpected wait') end,
  HttpClient = {
   getAsync = function(_, url) env.api = url; return 'release' end,
   download = function(_, url, file, _, progress)
    env.download, env.file = url, file
    if env.cancel then env.service.cancelOperation() end
    progress(false, item.size, item.size)
    return 1
   end,
   cancel = function() env.canceled = true end,
   isRequestActive = function() return false end,
  },
  Git = {run = function(_, dir, command, callback)
   env.checks = env.checks + 1
   env.verify = command
   env.checkedPath = path(dir, item.name)
   callback({state = env.badFile and 'error' or 'done'})
   return 42
  end},
 }
 for _, module in ipairs({'Tools.SelfUpdater.Service', 'Tools.SelfUpdater.Manifest', 'Tools.SelfUpdater.UpdateSync', 'Tools.ResourceDownloader.Git'}) do
  package.loaded[module] = nil
 end
 -- Load after any requested changes to the install marker/runtime.
 function env:load()
  self.service = require('Tools.SelfUpdater.Service')
  return self.service
 end
 return env
end

for _, arch in ipairs({'x86_64', 'aarch64'}) do
 for _, format in ipairs({'deb', 'rpm'}) do
  local env = boot(arch, format, fork)
  local service = env:load()
  local item = env.release.assets[1]
  table.insert(env.release.assets, 1, asset(fork, env.release.tag_name, arch, 'AppImage'))
  assert(service.getState().packagePlatform == 'linux-'..arch..'-'..format)
  assert(not service.checkForUpdates('AtomGit') and not env.api)
  assert(service.checkForUpdates() and env.api == 'https://api.github.com/repos/'..fork..'/releases/latest')
  local state = service.getState()
  assert(state.available and state.canDownload and state.installSupported and state.source == 'GitHub', state.message)
  assert(state.releaseUrl == 'https://github.com/'..fork..'/releases/tag/v1.10.4')
  assert(not service.downloadUpdate('windows-x64') and not service.downloadUpdate('linux-i386-rpm'))
  assert(service.downloadUpdate() and service.getState().phase == 'ready', service.getState().message)
  assert(env.download == item.browser_download_url and env.file == env.checkedPath)
  assert(env.verify == 'verify-update-package "'..item.name..'" "'..sha..'" 512')
  assert(not service.installUpdate(false) and env.opens == 0 and env.checks == 1)
  assert(service.installUpdate(true) and env.checks == 2 and env.opens == 1, service.getState().message)
  assert(env.url:find('file:///tmp/Dora%20SSR%20%E4%B8%AD%E6%96%87%231%25%3F/.download/', 1, true) == 1)
  assert(env.url:sub(-#item.name) == item.name and service.getState().message:find(env.file, 1, true))
  env.noOpener = true
  assert(service.installUpdate(true) and env.opens == 1 and service.getState().message:find(env.file, 1, true))
  env.noOpener = false
  assert(service.getState().phase == 'ready' and service.installUpdate(true) and env.opens == 2)
  assert(service.discardPrepared() and env.removes == 1 and service.getState().message == '')
  print('PASS: '..arch..' '..format..' check, download, verification, confirm, desktop URI, retry, discard')
 end
end

for _, mutate in ipairs({
 function(e) e.marker = nil end,
 function(e) e.marker.format = 'zip' end,
 function(e) e.marker.arch = 'i386' end,
 function(e) e.runtime.architectures = {'arm64'} end,
 function(e) e.marker.repository = 'other/Dora-SSR' end,
}) do
 local env = boot('x86_64', 'deb', fork)
 mutate(env)
 assert(not env:load().getState().packagePlatform)
end
local portable = boot('x86_64', 'deb', fork, '/tmp/.mount_Dora/usr/share/dora-ssr/Assets')
local service = portable:load()
assert(not service.getState().packagePlatform and service.getState().source == 'AtomGit')
assert(not service.downloadUpdate() and not service.installUpdate(true))
local manifest = require('Tools.SelfUpdater.Manifest')
assert(#manifest.updatePlatformsForVersion('v1.10.4') == 6, 'Do not change the signed AtomGit platform list')
assert(manifest.updatePackageFilename('v1.10.4', 'windows-x64-msi') == 'dora-ssr-v1.10.4-windows-x64.msi')
assert(manifest.updatePackageFilename('v1.10.4', 'android') == 'dora-ssr-v1.10.4-android.zip')
print('PASS: marker location, publisher and runtime ABI guards, portable fallback and legacy assets')

for _, mutate in ipairs({
 function(r) r.assets = {} end,
 function(r) r.assets[1] = asset(fork, r.tag_name, 'aarch64', 'deb') end,
 function(r) r.assets[1] = asset(fork, r.tag_name, 'x86_64', 'rpm') end,
 function(r) r.assets[2] = r.assets[1] end,
 function(r) r.assets[1].size = 1.5 end,
 function(r) r.assets[1].size = 2147483649 end,
 function(r) r.assets[1].digest = nil end,
 function(r) r.assets[1].digest = 'sha256:'..string.rep('x', 64) end,
 function(r) r.assets[1].browser_download_url = 'https://github.com/other/Dora-SSR/releases/download/'..r.tag_name..'/'..r.assets[1].name end,
 function(r) r.draft = true end,
 function(r) r.prerelease = true end,
 function(r) r.tag_name = 'v1.10.4/other' end,
}) do
 local env = boot('x86_64', 'deb', fork)
 mutate(env.release)
 local svc = env:load()
 assert(svc.checkForUpdates() and svc.getState().phase == 'error')
 assert(not svc.downloadUpdate() and not env.download and env.opens == 0)
end
print('PASS: missing, mismatched, duplicated or malformed assets and unstable releases fail closed')

local env = boot('x86_64', 'rpm', upstream)
service = env:load()
assert(service.checkForUpdates() and env.api == 'https://api.github.com/repos/'..upstream..'/releases/latest')
env.cancel = true
assert(service.downloadUpdate() and env.canceled and env.removes == 1 and env.checks == 0)
env.cancel = false
env.badFile = true
assert(service.downloadUpdate() and service.getState().phase == 'error' and env.removes == 2)
assert(not service.installUpdate(true) and env.opens == 0)
env.badFile = false
assert(service.downloadUpdate() and service.getState().phase == 'ready')
env.badFile = true
assert(service.installUpdate(true) and service.getState().phase == 'error' and env.opens == 0 and env.removes == 3)
assert(not service.getState().prepared and service.getState().canDownload)
env.release.tag_name = 'v1.10.2'
env.release.assets = {asset(upstream, 'v1.10.2', 'x86_64', 'rpm')}
assert(service.checkForUpdates() and service.getState().comparison == 1 and not service.downloadUpdate())
print('PASS: upstream publisher, cancellation, bad digest, replacement after download and downgrade rejection')
