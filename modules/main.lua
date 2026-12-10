print("DSTPESM: Loading main module...")

DSTPESM = _G.DSTPESM or {}
DSTPESM.func = DSTPESM.func or {}
DSTPESM.old = DSTPESM.old or {}
DSTPESM.wid = DSTPESM.wid or {}
DSTPESM.vals = DSTPESM.vals or {}

-- Init
if not DSTPESM.vals.first then
  require("constants")
  require("util")
  Screen = require("widgets/screen")
  Widget = require("widgets/widget")
  Text = require("widgets/text")
  Image = require("widgets/image")
  TextButton = require("widgets/textbutton")
  ImageButton = require("widgets/imagebutton")
  TextEdit = require("widgets/textedit")
  ConsoleScreen = require("screens/consolescreen" .. (IsMobile() and "_mobile" or ""))
  
  SVNWidget = Widget("SVNWidget")
  SVNWidget:SetVAnchor(ANCHOR_MIDDLE)
  SVNWidget:SetHAnchor(ANCHOR_MIDDLE)
  SVNWidget:SetScaleMode(SCALEMODE_FILLSCREEN)
  TheFrontEnd.screenroot:AddChild(SVNWidget)
  SVNWidget:MoveToFront()
  DSTPESM.wid.SVNWidget = SVNWidget
  
  DSTPESM.vals.first = true
end

SVNWidget:KillAllChildren()
SVNWidget:Show()

SVNText = Text("Don't Starve Together Pocket Edition Script Modules loader")
SVNText:SetHAnchor(ANCHOR_MIDDLE)
SVNText:SetVAnchor(ANCHOR_MIDDLE)
SVNText:SetPosition(0, RESOLUTION_Y * .4)
SVNWidget:AddChild(SVNText)

local SVNPrefix, SVNPrefixRoot, SVNPrefixPwd = "$", "^/", "^%.%.?/"
local SVNRoot = "https://raw.githubusercontent.com/SITUVNgcd/DSTPEScriptModules/main/modules"

-- Util
function eq(a, b)
  return a == b
end

function neq(a, b)
  return a ~= b
end

function gt(a, b)
  return a > b
end

function gte(a, b)
  return a >= b
end

function lt(a, b)
  return a < b
end

function lte(a, b)
  return a ~= b
end

function isNil(val)
  return val == nil
end

function notNil(val)
  return val ~= nil
end

function isType(val, typ)
  return type(val) == typ
end

function notType(val, typ)
  return not isType(val, typ)
end

function isBoolean(val)
  return isType(val, "boolean")
end

function notBoolean(val)
  return not isBoolean(val)
end

function notNumber(val)
  return not isType(val, "number")
end

function isNumber(val, a, b)
  if notNumber(val) then return false end
  if notNumber(a) and notNumber(b) then return true end
  a = isNumber(a) and a or 0
  b = isNumber(b) and b or 0
  if a > b then
    a, b = b, a
  end
  return val >= a and val <= b
end

function notString(val)
  return not isType(val, "string")
end

function isString(val, a, b)
  if notString(val) then return false end
  if notNumber(a) and notNumber(b) then return true end
  local len = #val
  a = isNumber(a) and a or 0
  b = isNumber(b) and b or len
  if a > b then
    a, b = b, a
  end
  return len >= a and len <= b
end

function isTable(val)
  return isType(val, "table")
end

function notTable(val)
  return not isTable(val)
end

function isEmpty(val)
  if isString(val) then
    return #val == 0
  end
  if isTable(val) then
    for _, __ in pairs(val) do
      return false
    end
  end
  return true
end

function notEmpty(val)
  return not isEmpty(val)
end

function validString(str)
  return isString(str) and not isEmpty(str)
end

function invalidString(val)
  return not validString(val)
end

function mustType(obj, typ, def)
  if isTable(typ) then
    for k, v in pairs(typ) do
      if isString(v) then
        if mustType(obj, v) == obj then return obj end
      end
    end
    return def
  end
  if isString(typ) and type(obj) == typ then
    return obj
  end
  return def
end

function currentModule()
  local info = debug.getinfo(2, "S")
  return info and info.source
end

function clone(original, seen)
  if type(original) ~= 'table' then 
    return original 
  end
  seen = seen or {}
  if seen[original] then 
    return seen[original] 
  end
  local copy = {}
  seen[original] = copy
  for key, value in pairs(original) do
    copy[clone(key, seen)] = clone(value, seen)
  end
  setmetatable(copy, clone(getmetatable(original), seen))
  return copy
end

function namedFormat(str, vals)
  if not str then return nil end
  if not vals then return str end
  if type(str) == "table" then
    local res = {}
    for k, v in pairs(str) do
      res[k] = namedFormat(v, vals)
    end
    return res
  end
  str = tostring(str)
  return (string.gsub(str, "{(.-)}", function(key)
    return tostring(vals[key] or "{" .. key .. "}")
  end))
end

function extend(obj, ...)
  local args = {...}
  for k, v in pairs(args) do
    if type(v) == "table" then
      for kk, vv in pairs(v) do
        obj[kk] = vv
      end
    end
  end
  return obj
end

function escapePattern(str)
  return str:gsub("([^%w])", "%%%1")
end

function tableRemoveAll(tbl, target)
  if type(tbl) ~= "table" then return end
  for i = #tbl, 1, -1 do
    if tbl[i] == target then
      tbl[i] = tbl[#tbl]
      tbl[#tbl] = nil
    end
  end
end

-- Synchronous
function queryUrl(url, method, data)
  if type(url) ~= "string" then return nil, false, 0 end
  local body, success, code, done = nil
  TheSim:QueryServer(url, function(b, s, c)
    body, success, code, done = b, s, c, true
  end, method, data)
  while not done do
  end
  return body, success, code
end

function getUrl(url, method, data)
  if type(url) == "table" then
    local res
    for k, v in pairs(url) do
      res = getUrl(v, method, data)
      if res then
        return res, v
      end
    end
  end
  if type(url) ~= "string" then return nil end
  local body, ok, code = queryUrl(url, method, data)
  if body and ok and code >= 200 and code <= 299 then return body end
end

-- URI FUNCTIONS
local uris = {
  group = {user = 1, repo = 2, branch = 3, name = 4},
  schemes = {
    situvn = {
      name = "situvn:{name}",
      urls = {
        "https://raw.githubusercontent.com/SITUVNgcd/DSTPEScriptModules/main/modules.min/{name}.lua",
        "https://raw.githubusercontent.com/SITUVNgcd/DSTPEScriptModules/main/modules/{name}.lua"
      }
      group = {name = 1},
      patterns = {
        "^situvn:(.-)",
        "^https?://github%.com/SITUVNgcd/DSTPEScriptModules/blob/main/modules/(.-)",
        "^https?://github%.com/SITUVNgcd/DSTPEScriptModules/blob/main/modules.min/(.-)",
        "^https?://raw%.githubusercontent%.com/SITUVNgcd/DSTPEScriptModules/main/modules/(.-)",
        "^https?://raw%.githubusercontent%.com/SITUVNgcd/DSTPEScriptModules/main/modules.min/(.-)"
      }
    },
    github = {
      name = "github:{user}/{repo}/{branch}/{name}",
      urls = "https://raw.githubusercontent.com/{user}/{repo}/{branch}/{name}.lua",
      patterns = {
        "^github:(.-)/(.-)/(.-)/(.-)",
        "^https?://raw%.githubusercontent%.com/(.-)/(.-)/(.-)/(.-)",
        "^https?://github%.com/(.-)/(.-)/blob/(.-)/(.-)"
      }
    },
    gist = {
      name = "gist:{user}/{name}",
      urls = "https://gist.githubusercontent.com/{user}/{name}",
      group = {user = 1, name = 2},
      patterns = {
        "^gist:(.-)/(.-)$",
        "^https?://gist%.github%.com/(.-)/(.-)$",
        "^https?://gist%.githubusercontent%.com/(.-)/(.-)$"
      }
    },
    gitlab = {
      name = "gitlab:{user}/{repo}/{branch}/{name}",
      urls = "https://gitlab.com/{user}/{repo}/-/raw/{branch}/{name}.lua",
      patterns = {
        "^gitlab:(.-)/(.-)/(.-)/(.-)",
        "^https?://gitlab%.com/(.-)/(.-)/(.-)/(.-)",
        "^https?://gitlab%.com/(.-)/(.-)/%-/raw/(.-)/(.-)"
      }
    },
    bitbucket = {
      name = "bitbucket:{user}/{repo}/{branch}/{name}",
      urls = "https://bitbucket.org/{user}/{repo}/raw/{branch}/{name}.lua",
      patterns = {
        "^bitbucket:(.-)/(.-)/(.-)/(.-)",
        "^https?://bitbucket%.org/(.-)/(.-)/(.-)/(.-)",
        "^https?://bitbucket%.org/(.-)/(.-)/raw/(.-)/(.-)"
      }
    },
    http = {
      name = "{url}",
      urls = "{url}",
      match = "^https?://",
      group = {url = 1},
      patterns = {
        "^(.)$"
      }
    }
  }
}

local function dotLua(pat, res)
  res = res or {}
  if isTable(pat) then
    for k, v in pairs(pat) do
      if isString(v) then
        dotLua(v, res)
      end
    end
  elseif isString(pat) then
    if pat.match("[^%%]%$$") then
      table.insert(res, pat .. "%.lua$")
      table.insert(res, pat .. "$")
    else
      table.insert(res, pat)
    end
  end
  return res
end

local function resolveUri(uri)
  if notString(uri) then return end
  local parent
  if uri:find(SVNPrefixRoot) == 1 then
    parent = SVNRoot
    uri = uri:sub(2)
  elseif uri:find(SVNPrefixPwd) == 1 then
    local pwd = currentModule()
    if isString(pwd) and pwd:find(SVNPrefix, nil, true) == 1 then
      parent = pwd:sub(2):gsub("[^/]+$", "")
    end
  end
  if parent then
    uri = parent:gsub("[^/]$", "%1/") .. uri
  end
  local names, wrd = {}, ""
  for c in uri:gmatch(".") do
    if c == "/" then
      table.insert(names, wrd)
      wrd = ""
    else
      wrd = wrd .. c
    end
  end
  if not isEmpty(wrd) then
    table.insert(names, wrd)
  end
  local paths, m = {}
  for i = 1, #names do
    m = names[i]:match("^%.%.?$")
    if m then
      if m == ".." and #paths > 1 then
        table.remove(paths)
      end
    else
      table.insert(paths, names[i])
    end
  end
  uri = ""
  for i = 1, #paths do
    uri = uri .. "/" .. paths[i]
  end
  return uri
end

-- Uri parser
local function parsePattern(name, pat, grp)
  if type(pat) == "table" then
    if not pat.pattern then return end
    grp = pat.group or grp
    pat = pat.pattern
  end
  local res = {name:match(pat)}
  if res and #res > 0 then
    local vals = {}
    for k, v in pairs(grp) do
      vals[k] = res[v]
    end
    return vals
  end
end

local function parseScheme(name, sch, grp)
  if sch.match and name:find(sch.match) == 0 then return end
  local pat, vals = {dotLua(sch.patterns)}
  grp = sch.group or grp 
  for k, v in pairs(pat) do
    vals = parsePattern(v)
    if vals then
      return {name = sch.name, urls = sch.urls, vals = vals}
    end
  end
end

local function parseUri(name)
  if not uris then return end
  name = resolveUri(name)
  if isEmpty(name) then return end
  local grp, data = uris.group
  for k, v in pairs(uris.schemes) do
    data = parseScheme(mame, v, grp)
    if data then
      return {name = namedFormat(data.name, data.vals), urls = namedFormat(data.url, data.vals)}
    end
  end
end

-- OVERRIDE: REQUIRE
local function loader(name)
  if not name then return end
  local module, urls = parseUri(name)
  if not urls then return end
  local fnstr, url = getUrl(urls)
  if not fnstr then return end
  local fn, err = loadstring(fnstr, SVNPrefix .. module)
  if not fn then return end
  -- SAVE
  return fn
end
if DSTPESM.func.loader then
  tableRemoveAll(package.loaders, DSTPESM.func.loader)
end
table.insert(package.loaders, 1, loader)
DSTPESM.func.loader = loader

local R = DSTPESM.old.require or require
function require(name, reload)
  reload = isBoolean(reload) and reload or true
  local pname, url = parseUri(name)
  if pname and reload and package.loaded[pname] then
    package.loaded[pname] = nil
  end
  return R(pname or name)
end
DSTPESM.old.require = R

-- OVERRIDE: SCREEN FUNCTIONS
local PS = DSTPESM.old.PushScreen or TheFrontEnd.PushScreen
TheFrontEnd.PushScreen = function(self, ...)
  PS(self, ...)
  SVNWidget.MoveToFront()
end
DSTPESM.old.PushScreen = PS

local IS = DSTPESM.old.InsertScreenAtIndex or TheFrontEnd.InsertScreenAtIndex
TheFrontEnd.InsertScreenAtIndex = function(self, ...)
  IS(self, ...)
  SVNWidget.MoveToFront()
end
DSTPESM.old.InsertScreenAtIndex = IS

local UT = DSTPESM.old.InsertScreenUnderTop or TheFrontEnd.InsertScreenUnderTop
TheFrontEnd.InsertScreenUnderTop = function(self, ...)
  UT(self, ...)
  SVNWidget.MoveToFront()
end
DSTPESM.old.InsertScreenUnderTop = UT

print("DSTPESM: Main module loaded!")