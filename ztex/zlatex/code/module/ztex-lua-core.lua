-- This is file 'ztex-lua-core.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.

local M = _G.ztex_lua_core
if M then
  return M
end

M = {}
_G.ztex_lua_core = M

local pre_output_hooks = {}
local pre_output_registered = false

local function file_exists(path)
  local fh = io.open(path, "r")
  if fh then
    fh:close()
    return true
  end
  return false
end

local function basename(relpath)
  return relpath:match("([^/\\]+)$") or relpath
end

function M.find_file(relpath)
  local base = basename(relpath)
  local submod = relpath:gsub("^module/", "")
  local p = kpse.find_file(relpath, "tex")
    or kpse.find_file(submod, "tex")
    or kpse.find_file(base, "tex")
    or kpse.find_file(base, "lua")
  if p then
    return p
  end
  local ip = token and token.get_macro and token.get_macro("input@path")
  if not ip then
    return nil
  end
  for dir in ip:gmatch("{(.-)}") do
    for _, sub in ipairs({ relpath, submod, base }) do
      local cand = dir .. sub
      if file_exists(cand) then
        return cand
      end
    end
  end
  return nil
end

function M.load_module(global_name, relpath)
  if _G[global_name] then
    return _G[global_name]
  end
  local path = assert(M.find_file(relpath), relpath .. " not found")
  local mod = dofile(path)
  if _G[global_name] == nil then
    _G[global_name] = mod
  end
  return _G[global_name]
end

local function dispatch_pre_output(head)
  if not head then
    return head
  end
  for _, entry in ipairs(pre_output_hooks) do
    local res = entry.fn(head)
    if res then
      head = res
    end
  end
  return head
end

function M.register_pre_output(id, prio, fn)
  for _, entry in ipairs(pre_output_hooks) do
    if entry.id == id then
      entry.prio = prio
      entry.fn = fn
      table.sort(pre_output_hooks, function(a, b)
        return a.prio < b.prio
      end)
      return
    end
  end
  pre_output_hooks[#pre_output_hooks + 1] = {
    id = id, prio = prio, fn = fn
  }
  table.sort(pre_output_hooks, function(a, b)
    return a.prio < b.prio
  end)
  if not pre_output_registered then
    pre_output_registered = true
    luatexbase.add_to_callback(
      "pre_output_filter",
      dispatch_pre_output,
      "ztex.lua.core.pre_output"
    )
  end
end

return M
