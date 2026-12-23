-- This is file 'ztex-par-note.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.

local M = _G.ztex_par_note
if M then
  return M
end

M = {}
_G.ztex_par_note = M

local direct = node.direct
local todirect = direct.todirect
local tonode = direct.tonode
local getid = direct.getid
local getnext = direct.getnext
local getlist = direct.getlist
local getfield = direct.getfield
local getkern = direct.getkern
local setkern = direct.setkern
local getheight = direct.getheight
local getdepth = direct.getdepth
local get_attribute = direct.get_attribute

local HLIST = node.id("hlist")
local VLIST = node.id("vlist")
local RULE = node.id("rule")
local GLUE = node.id("glue")
local KERN = node.id("kern")
local UNSET = -0x7FFFFFFF

local attr_id = luatexbase.new_attribute("ztex_par_note")
local specs = {}
local next_id = 0
local exclusions = { left = {}, right = {} }

function M.register(spec)
  next_id = next_id + 1
  spec.id = next_id
  specs[next_id] = spec
  tex.setattribute(attr_id, next_id)
  return next_id
end

function M.clear_attr()
  tex.setattribute(attr_id, UNSET)
end

function M.add_exclusion(side, y_top, y_bot)
  local ex = exclusions[side]
  if ex and y_bot > y_top then
    ex[#ex + 1] = { y_top = y_top, y_bot = y_bot }
  end
end

local function resolve_side(spec, is_odd, twoside)
  if spec.side == "outer" then
    if twoside and not is_odd then
      return "left"
    end
    return "right"
  end
  if spec.side == "inner" then
    if twoside and not is_odd then
      return "right"
    end
    return "left"
  end
  return spec.side == "left" and "left" or "right"
end

local function apply_node_pos(vlist, dy_sp, x_sp)
  local inner = getlist(vlist)
  while inner do
    local iid = getid(inner)
    if iid == KERN then
      setkern(inner, dy_sp)
    elseif iid == HLIST then
      local hk = getlist(inner)
      while hk do
        if getid(hk) == KERN then
          setkern(hk, x_sp)
          break
        end
        hk = getnext(hk)
      end
      break
    end
    inner = getnext(inner)
  end
end

local function push_up_group(items, y_bot)
  local n = #items
  if n == 0 then
    return
  end
  local last = items[n]
  local over = (last.y + last.spec.ht) - y_bot
  if over <= 0 then
    return
  end
  local pol = last.spec.policy
  if pol == "warn" then
    texio.write_nl("log", "zTeX Warning (par): par-note-overflow")
    return
  end
  if pol == "ignore" then
    return
  end
  if pol == "clamp" then
    last.y = last.y - over
    return
  end
  last.y = last.y - over
  for i = n - 1, 1, -1 do
    local nxt = items[i + 1]
    local cur = items[i]
    local limit = nxt.y - cur.spec.ht - cur.spec.sep
    if cur.y > limit then
      cur.y = limit
    end
  end
  if items[1].y < 0 then
    items[1].y = 0
    texio.write_nl("log", "zTeX Warning (par): par-note-overflow")
  end
end

local function avoid_exclusions(y, ht, sep, side_ex)
  if not side_ex or #side_ex == 0 then
    return y
  end
  for _, ex in ipairs(side_ex) do
    if y + ht > ex.y_top and y < ex.y_bot + sep then
      y = ex.y_bot + sep
    end
  end
  return y
end

local function solve_group(items, y_bot, side_ex)
  if #items == 0 then
    return
  end
  if side_ex and #side_ex > 1 then
    table.sort(side_ex, function(a, b)
      return a.y_top < b.y_top
    end)
  end
  local cursor = -0x3FFFFFFF
  for _, it in ipairs(items) do
    local y0 = it.anchor_y + it.spec.offset
    local y = y0
    if it.spec.avoid then
      if y < cursor then
        y = cursor
      end
      y = avoid_exclusions(y, it.spec.ht, it.spec.sep, side_ex)
      cursor = y + it.spec.ht + it.spec.sep
    end
    it.y0 = y0
    it.y = y
  end
  if items[#items].spec.avoid then
    push_up_group(items, y_bot)
  end
end

local function collect_notes(dhead, is_odd)
  local groups = { left = {}, right = {} }
  local cur_y = 0
  local n = dhead
  while n do
    local id = getid(n)
    if id == VLIST then
      local aid = get_attribute(n, attr_id)
      local spec = aid and specs[aid]
      if spec then
        local side = resolve_side(spec, is_odd, spec.twoside)
        local g = groups[side]
        g[#g + 1] = {
          node = n, anchor_y = cur_y, spec = spec, side = side
        }
      end
      cur_y = cur_y + getheight(n) + getdepth(n)
    elseif id == HLIST or id == RULE then
      cur_y = cur_y + getheight(n) + getdepth(n)
    elseif id == GLUE then
      cur_y = cur_y + getfield(n, "width")
    elseif id == KERN then
      cur_y = cur_y + getkern(n)
    end
    n = getnext(n)
  end
  return groups
end

local function solve_page(head)
  if not head or next_id == 0 then
    exclusions = { left = {}, right = {} }
    return head
  end
  local is_odd = (tex.count["c@page"] % 2) ~= 0
  local y_bot = tex.vsize
  if not y_bot or y_bot <= 0 then
    y_bot = 65536 * 600
  end
  local dhead = todirect(head)
  local groups = collect_notes(dhead, is_odd)
  for _, side in ipairs({ "left", "right" }) do
    local items = groups[side]
    if #items > 0 then
      solve_group(items, y_bot, exclusions[side])
      for _, it in ipairs(items) do
        local sp = it.spec
        local mx = (side == "left")
          and (-sp.width - sp.gap)
          or (sp.linewidth + sp.gap)
        apply_node_pos(it.node, it.y - it.anchor_y, sp.lmargin + mx)
        specs[sp.id] = nil
      end
    end
  end
  exclusions = { left = {}, right = {} }
  return tonode(dhead)
end

ztex_lua_core.register_pre_output("ztex.par.note.solve", 40, solve_page)

return M
