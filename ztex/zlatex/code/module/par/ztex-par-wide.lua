-- This is file 'ztex-par-wide.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.

local M = {}

local direct = node.direct
local todirect = direct.todirect
local tonode = direct.tonode
local getid = direct.getid
local getnext = direct.getnext
local getprev = direct.getprev
local setnext = direct.setnext
local setprev = direct.setprev
local setlink = direct.setlink
local get_attribute = direct.get_attribute
local set_attribute = direct.set_attribute
local getshift = direct.getshift
local setshift = direct.setshift
local hpack = direct.hpack

local HLIST = node.id("hlist")
local VLIST = node.id("vlist")
local RULE = node.id("rule")
local UNSET = -0x7FFFFFFF

local attr_id = luatexbase.new_attribute("ztex_par_wide")
local specs = {}
local cache = {}
local next_id = 0

local function tag_lines(head)
  local aid = tex.getattribute(attr_id)
  if not head or not aid or aid <= 0 then
    return head
  end
  local dhead = todirect(head)
  local n = dhead
  while n do
    local id = getid(n)
    if id == HLIST or id == VLIST or id == RULE then
      if not get_attribute(n, attr_id) then
        set_attribute(n, attr_id, aid)
      end
    end
    n = getnext(n)
  end
  return tonode(dhead)
end

local function shift_rule(dhead, n, dx)
  local prev = getprev(n)
  local nxt = getnext(n)
  setprev(n, nil)
  setnext(n, nil)
  local box = hpack(n)
  setshift(box, dx)
  if prev then
    setlink(prev, box)
  else
    dhead = box
  end
  if nxt then
    setlink(box, nxt)
  end
  return dhead
end

local function shift_page(head)
  if not head or next_id == 0 then
    return head
  end
  local cols = tex.count["col@number"]
  if cols and cols > 1 then
    return head
  end
  local is_odd = (tex.count["c@page"] % 2) ~= 0
  local dhead = todirect(head)
  local n = dhead
  while n do
    local nxt = getnext(n)
    local id = getid(n)
    if id == HLIST or id == VLIST or id == RULE then
      local aid = get_attribute(n, attr_id)
      local spec = aid and specs[aid]
      if spec then
        local dx = is_odd and spec.odd or spec.even
        if dx ~= 0 then
          if id == RULE then
            dhead = shift_rule(dhead, n, dx)
          else
            setshift(n, getshift(n) + dx)
          end
        end
      end
    end
    n = nxt
  end
  return tonode(dhead)
end

local function intern_spec(odd_sp, even_sp)
  local key = odd_sp .. ":" .. even_sp
  local id = cache[key]
  if id then
    return id
  end
  next_id = next_id + 1
  id = next_id
  specs[id] = { odd = odd_sp, even = even_sp }
  cache[key] = id
  return id
end

function M.get_attr()
  return tex.getattribute(attr_id) or 0
end

function M.begin_wide(odd_sp, even_sp)
  local parent = tex.getattribute(attr_id)
  if parent and parent > 0 then
    local p = specs[parent]
    if p then
      odd_sp = odd_sp + p.odd
      even_sp = even_sp + p.even
    end
  end
  local id = intern_spec(odd_sp, even_sp)
  tex.setattribute(attr_id, id)
end

function M.end_wide(prev_id)
  if prev_id and prev_id > 0 then
    tex.setattribute(attr_id, prev_id)
  else
    tex.setattribute(attr_id, UNSET)
  end
end

luatexbase.add_to_callback(
  "post_linebreak_filter", tag_lines, "ztex.par.wide.tag"
)
ztex_lua_core.register_pre_output("ztex.par.wide.shift", 20, shift_page)

return M
