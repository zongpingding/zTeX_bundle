-- This is file 'ztex-columns.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.

local M = _G.ztex_columns
if M then
  return M
end

M = {}
_G.ztex_columns = M

local HLIST = node.id("hlist")
local VLIST = node.id("vlist")
local MARK  = node.id("mark")
local INS   = node.id("ins")
local ONE_PT = 65536
local ROW_ATTR = luatexbase.new_attribute("ztex_columns_row")

local pending_hoist = {}

M.row_attr = ROW_ATTR

local function check_col_overfull(col, target_h)
  if (col.height + col.depth) <= target_h then
    node.flush_node(col)
    return false
  end
  local saved_md = tex.boxmaxdepth
  tex.boxmaxdepth = 0
  local packed, bad = node.vpack(col.list, target_h, "exactly")
  tex.boxmaxdepth = saved_md
  col.list = nil
  node.flush_node(col)
  if packed then
    node.flush_node(packed)
  end
  return bad > 10000
end

local function trial_fit(src_box, work_box, count, h, check_overfull)
  local src = tex.box[src_box]
  if not src then
    return true
  end
  tex.box[work_box] = node.copy_list(src)
  local fit = true
  for _ = 1, count do
    local w = tex.box[work_box]
    if not w then
      break
    end
    if check_overfull and (w.height + w.depth) <= h then
      tex.box[work_box] = nil
      break
    end
    local col = tex.splitbox(work_box, h)
    if col then
      if check_overfull then
        if check_col_overfull(col, h) then
          fit = false
        end
      else
        node.flush_node(col)
      end
    end
  end
  if tex.box[work_box] ~= nil then
    fit = false
    tex.box[work_box] = nil
  end
  return fit
end

local function bracket_down(src, work, count, high, floor, bskip)
  if high <= floor then
    return high, high
  end
  local step = math.max(12 * ONE_PT, bskip)
  while high > 0 do
    local mid = math.max(0, high - step)
    if trial_fit(src, work, count, mid, true) then
      high = mid
      step = step * 2
    else
      return mid, high
    end
  end
  return 0, high
end

local function bracket_up(src, work, count, low, max_h, bskip)
  local step = math.max(24 * ONE_PT, 2 * bskip)
  while low < max_h do
    local mid = math.min(max_h, low + step)
    if trial_fit(src, work, count, mid, true) then
      return low, mid
    end
    low = mid
    step = step * 2
  end
  return low, max_h
end

local function bisect_height(src, work, count, low, high, check_overfull)
  while (high - low) > ONE_PT do
    local mid = low + math.floor((high - low) / 2)
    if trial_fit(src, work, count, mid, check_overfull) then
      high = mid
    else
      low = mid
    end
  end
  return high
end

function M.balance_fast(src, work, count, floor, est, max_h, bskip)
  local low, high
  if trial_fit(src, work, count, est, true) then
    low, high = bracket_down(src, work, count, est, floor, bskip)
  else
    low, high = bracket_up(src, work, count, est, max_h, bskip)
  end
  return bisect_height(src, work, count, low, high, true)
end

function M.balance_boxed(src, work, count, est, max_h)
  local low, high = 0, max_h
  if trial_fit(src, work, count, est, false) then
    high = est
  else
    low = est
  end
  return bisect_height(src, work, count, low, high, false)
end

local function extract_nodes(head, out, include_ins)
  local n = head
  while n do
    local nxt = n.next
    if n.id == MARK or (include_ins and n.id == INS) then
      head = node.remove(head, n)
      n.next = nil
      n.prev = nil
      out[#out + 1] = n
    elseif (n.id == HLIST or n.id == VLIST) and n.list then
      n.list = extract_nodes(n.list, out, include_ins)
    end
    n = nxt
  end
  return head
end

function M.extract_row(box_num, include_ins)
  local b = tex.box[box_num]
  if not b then
    return 0
  end
  node.set_attribute(b, ROW_ATTR, 1)
  if not b.list then
    return 0
  end
  local before = #pending_hoist
  b.list = extract_nodes(b.list, pending_hoist, include_ins)
  return #pending_hoist - before
end

function M.emit_hoisted()
  if #pending_hoist == 0 then
    return
  end
  local items = pending_hoist
  pending_hoist = {}
  for i = 1, #items do
    node.write(items[i])
  end
end

function M.clear_hoisted()
  for i = 1, #pending_hoist do
    node.flush_node(pending_hoist[i])
  end
  pending_hoist = {}
end

local function has_tagged_row(n)
  if node.get_attribute(n, ROW_ATTR) == 1 then
    return true
  end
  if (n.id == HLIST or n.id == VLIST) and n.list then
    local c = n.list
    while c do
      if (c.id == HLIST or c.id == VLIST) and has_tagged_row(c) then
        return true
      end
      c = c.next
    end
  end
  return false
end

local function hoist_list(head, include_ins)
  local n = head
  while n do
    local nxt = n.next
    if (n.id == HLIST or n.id == VLIST) and n.list then
      if has_tagged_row(n) then
        local out = {}
        n.list = extract_nodes(n.list, out, include_ins)
        local cur = n
        for i = 1, #out do
          head = node.insert_after(head, cur, out[i])
          cur = out[i]
        end
      end
    end
    n = nxt
  end
  return head
end

function M.pre_output_hoist(head)
  return hoist_list(head, false)
end

function M.buildpage_hoist()
  local head = tex.lists.contrib_head
  if not head then
    return
  end
  tex.lists.contrib_head = hoist_list(head, true)
end

if _G.ztex_lua_core then
  _G.ztex_lua_core.register_pre_output(
    "ztex.columns.hoist", 10, M.pre_output_hoist
  )
end
luatexbase.add_to_callback(
  "buildpage_filter", M.buildpage_hoist, "ztex.columns.buildpage_hoist"
)

return M
