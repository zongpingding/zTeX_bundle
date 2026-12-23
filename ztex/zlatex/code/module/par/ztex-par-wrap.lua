-- This is file 'ztex-par-wrap.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.

local M = _G.ztex_par_wrap
if M then
  return M
end

M = {}
_G.ztex_par_wrap = M

local direct = node.direct
local todirect = direct.todirect
local tonode = direct.tonode
local new_node = direct.new
local copy_list = direct.copy_list
local free_node = direct.free
local getid = direct.getid
local getnext = direct.getnext
local setnext = direct.setnext
local getlist = direct.getlist
local setlist = direct.setlist
local getfield = direct.getfield
local setfield = direct.setfield
local getkern = direct.getkern
local setkern = direct.setkern
local getheight = direct.getheight
local setheight = direct.setheight
local getdepth = direct.getdepth
local setdepth = direct.setdepth
local getwidth = direct.getwidth
local setwidth = direct.setwidth
local get_attribute = direct.get_attribute
local set_attribute = direct.set_attribute
local insert_before = direct.insert_before
local remove_node = direct.remove

local HLIST = node.id("hlist")
local VLIST = node.id("vlist")
local RULE = node.id("rule")
local GLUE = node.id("glue")
local KERN = node.id("kern")
local PENALTY = node.id("penalty")

local attr_anchor = luatexbase.new_attribute("ztex_par_wrap_anchor")
local attr_line = luatexbase.new_attribute("ztex_par_wrap_line")

local active_wraps = {}
local all_wraps = {}
local next_id = 0
local callbacks_added = false
local last_split_plan = nil
local last_line_wraps = nil

local function resolve_side(spec, is_odd)
  if spec.ratio and spec.ratio >= 0 then
    return "center"
  end
  if spec.side == "center" then
    return "center"
  end
  if spec.side == "outer" then
    if spec.twoside and not is_odd then
      return "left"
    end
    return "right"
  end
  if spec.side == "inner" then
    if spec.twoside and not is_odd then
      return "right"
    end
    return "left"
  end
  return spec.side == "left" and "left" or "right"
end

local function eval_custom_shape(w, t)
  local fn = _G[w.shape_fn]
  if not fn and type(w.shape_fn) == "string" then
    local chunk = load("return " .. w.shape_fn)
    if chunk then
      local ok, res = pcall(chunk)
      if ok and type(res) == "function" then
        fn = res
      end
    end
  end
  if type(fn) ~= "function" then
    return w.media_w
  end
  local ok, res = pcall(fn, t, w.media_w, w.total_h)
  if not ok or type(res) ~= "number" then
    return w.media_w
  end
  if res >= 0 and res <= 1.0001 then
    return math.floor(res * w.media_w)
  end
  return math.max(0, math.floor(res))
end

local function contour_at_t(w, t, side)
  if w.shape_fn and w.shape_fn ~= "" then
    return eval_custom_shape(w, t)
  end
  if w.shape == "circle" then
    local u = 2 * t - 1
    local ch = math.sqrt(math.max(0, 1 - u * u))
    local f = (side == "center") and ch or (0.5 * (1 + ch))
    return math.floor(w.media_w * f)
  end
  if w.shape == "trapezoid" then
    return math.floor(w.media_w * (0.5 + 0.5 * t))
  end
  return w.media_w
end

local function contour_width(w, rel_y, bs, side)
  local th = w.total_h
  if th <= 0 then
    return w.media_w
  end
  local half = (bs or 0) * 0.5
  local t1 = math.max(0, math.min(1, (rel_y - half) / th))
  local t2 = math.max(0, math.min(1, rel_y / th))
  local t3 = math.max(0, math.min(1, (rel_y + half) / th))
  local c1 = contour_at_t(w, t1, side)
  local c2 = contour_at_t(w, t2, side)
  local c3 = contour_at_t(w, t3, side)
  return math.max(c1, c2, c3)
end

local function line_indent_for_wrap(w, y_from_top, is_odd, bs)
  local start_y = w.delay_h
  local end_y = start_y + w.rem_h
  if y_from_top < start_y or y_from_top >= end_y then
    return 0, 0, nil
  end
  local rel_y = (y_from_top - start_y) + w.consumed_media
    - w.top_sep - w.vgap
  local side = resolve_side(w, is_odd)
  local cw = contour_width(w, rel_y, bs, side)
  if side == "center" then
    local r = (w.ratio and w.ratio >= 0) and w.ratio or 0.5
    return cw, r, "center"
  end
  local occ = math.max(0, cw - w.overhang + w.gap)
  if side == "left" then
    return occ, 0, "left"
  end
  return 0, occ, "right"
end

local function base_geom_at(ps, idx, def_l, def_w)
  if type(ps) == "table" then
    if ps[idx] then
      return ps[idx][1], ps[idx][2]
    end
    if #ps > 0 then
      return ps[#ps][1], ps[#ps][2]
    end
  end
  return def_l, def_w
end

local function compute_step_shape(y_line, bw, is_odd, bs)
  local add_l, add_r = 0, 0
  local dual_w, dual_r, dual_spec = nil, nil, nil
  local row_wrap = nil
  for _, w in ipairs(active_wraps) do
    local a, b, mode = line_indent_for_wrap(w, y_line, is_odd, bs)
    if mode == "center" and not dual_spec then
      dual_w, dual_r, dual_spec = a, b, w
      row_wrap = w
    elseif mode == "left" then
      add_l = math.max(add_l, a)
      row_wrap = row_wrap or w
    elseif mode == "right" then
      add_r = math.max(add_r, b)
      row_wrap = row_wrap or w
    end
  end
  if dual_spec then
    local mx = math.floor(dual_r * math.max(0, bw - dual_w))
    local lw = math.max(0, mx - dual_spec.gap)
    local rx = mx + dual_w + dual_spec.gap
    local rw = math.max(0, bw - rx)
    local min_col = 24 * 65536
    if lw >= min_col and rw >= min_col then
      return { dual = true, lw = lw, rx = rx, rw = rw, wrap = dual_spec }
    end
    if lw >= rw then
      return { dual = false, l = 0, r = bw - lw, wrap = dual_spec }
    end
    return { dual = false, l = rx, r = 0, wrap = dual_spec }
  end
  return { dual = false, l = add_l, r = add_r, wrap = row_wrap }
end

function M.apply_para_shape()
  if #active_wraps == 0 or tex.nest.ptr ~= 1 then
    return
  end
  local bs = tex.baselineskip.width
  if not bs or bs <= 0 then
    bs = 12 * 65536
  end
  local ps = tex.parshape
  local def_l, def_w = 0, tex.hsize
  local is_odd = (tex.count["c@page"] % 2) ~= 0
  for _, w in ipairs(active_wraps) do
    if not w.planned_side then
      w.planned_side = resolve_side(w, is_odd)
    end
  end
  local shapes, split_plan, line_wraps = {}, {}, {}
  local max_rem = 0
  for _, w in ipairs(active_wraps) do
    max_rem = math.max(max_rem, w.delay_h + w.rem_h)
  end
  local n_est = math.min(90, math.max(1, math.ceil(max_rem / bs) + 2))
  local keep_lines = 0
  for k = 1, n_est do
    local bl, bw = base_geom_at(ps, k, def_l, def_w)
    local st = compute_step_shape((k - 0.5) * bs, bw, is_odd, bs)
    if st.dual then
      local idx = #shapes + 1
      shapes[idx] = { bl, st.lw }
      shapes[idx + 1] = { bl + st.rx, st.rw }
      split_plan[idx] = { bl = bl, rx = st.rx, lw = st.lw, rw = st.rw }
      line_wraps[idx] = st.wrap.id
    else
      local idx = #shapes + 1
      local avail = math.max(12 * 65536, bw - st.l - st.r)
      shapes[idx] = { bl + st.l, avail }
      if st.wrap then
        line_wraps[idx] = { id = st.wrap.id, occ = math.max(st.l, st.r) }
      end
    end
    if (k - 0.5) * bs < max_rem then
      keep_lines = #shapes
    end
  end
  local fin_l, fin_w = base_geom_at(ps, n_est + 1, def_l, def_w)
  shapes[#shapes + 1] = { fin_l, fin_w }
  local buf = { "\\parshape " .. #shapes }
  for _, s in ipairs(shapes) do
    buf[#buf + 1] = math.floor(s[1]) .. "sp " .. math.floor(s[2]) .. "sp"
  end
  if keep_lines > 1 and max_rem < tex.vsize then
    buf[#buf + 1] = "\\interlinepenalties " .. keep_lines
    for _ = 1, keep_lines - 1 do
      buf[#buf + 1] = "10000"
    end
    buf[#buf + 1] = tostring(tex.interlinepenalty or 0)
  end
  tex.sprint(table.concat(buf, " ") .. "\\relax ")
  last_split_plan = split_plan
  last_line_wraps = line_wraps
end

local function make_kern(sp)
  local k = new_node(KERN)
  setkern(k, sp)
  return k
end

local function create_anchor_vlist(w)
  local v = new_node(VLIST)
  setfield(v, "dir", tex.textdir or "TLT")
  setheight(v, 0)
  setdepth(v, 0)
  setwidth(v, 0)
  set_attribute(v, attr_anchor, w.id)
  local vk = make_kern(0)
  local hb = new_node(HLIST)
  setfield(hb, "dir", tex.textdir or "TLT")
  setheight(hb, w.media_h)
  setdepth(hb, w.media_d)
  setwidth(hb, 0)
  local hk = make_kern(0)
  setnext(hk, w.media_node)
  w.media_node = nil
  setlist(hb, hk)
  setnext(vk, hb)
  setlist(v, vk)
  return v
end

local function merge_pair(dhead, left_h, plan)
  local n = getnext(left_h)
  local right_h = nil
  local to_del = {}
  while n do
    if getid(n) == HLIST then
      right_h = n
      break
    end
    to_del[#to_del + 1] = n
    n = getnext(n)
  end
  if not right_h then
    return dhead, left_h, false
  end
  for _, dn in ipairs(to_del) do
    dhead = remove_node(dhead, dn)
    free_node(dn)
  end
  dhead = remove_node(dhead, right_h)
  local row = new_node(HLIST)
  setfield(row, "dir", tex.textdir or "TLT")
  setfield(row, "shift", plan.bl)
  setwidth(row, plan.rx + getwidth(right_h))
  setheight(row, math.max(getheight(left_h), getheight(right_h)))
  setdepth(row, math.max(getdepth(left_h), getdepth(right_h)))
  dhead = insert_before(dhead, left_h, row)
  dhead = remove_node(dhead, left_h)
  setfield(left_h, "shift", 0)
  setfield(right_h, "shift", 0)
  local k = make_kern(plan.rx - getwidth(left_h))
  setnext(left_h, k)
  setnext(k, right_h)
  setnext(right_h, nil)
  setlist(row, left_h)
  return dhead, row, true
end

local function advance_wraps(dhead, line_node, step_h, linfo)
  for _, w in ipairs(active_wraps) do
    if w.delay_h > 0 then
      w.delay_h = math.max(0, w.delay_h - step_h)
    end
    if w.delay_h == 0 and not w.placed and w.media_node then
      w.placed = true
      local anchor = create_anchor_vlist(w)
      local pen = new_node(PENALTY)
      setfield(pen, "penalty", 10000)
      dhead = insert_before(dhead, line_node, anchor)
      dhead = insert_before(dhead, line_node, pen)
    end
    if w.delay_h == 0 and w.rem_h > 0 then
      w.rem_h = w.rem_h - step_h
      w.consumed_media = w.consumed_media + step_h
    end
  end
  if type(linfo) == "table" then
    set_attribute(line_node, attr_line, linfo.id)
    local w = all_wraps[linfo.id]
    if w and not w.planned_occ then
      w.planned_occ = linfo.occ
    end
  end
  return dhead
end

local function prune_finished_wraps()
  local kept = {}
  for _, w in ipairs(active_wraps) do
    if w.rem_h > 0 then
      kept[#kept + 1] = w
    end
  end
  active_wraps = kept
end

local function post_linebreak(head, groupcode)
  if groupcode ~= "" or tex.nest.ptr ~= 0 or #active_wraps == 0 or not head then
    if groupcode == "" and tex.nest.ptr == 0 then
      last_split_plan = nil
      last_line_wraps = nil
    end
    return head
  end
  local dhead = todirect(head)
  local plan = last_split_plan or {}
  local lwraps = last_line_wraps or {}
  last_split_plan = nil
  last_line_wraps = nil
  local n = dhead
  local idx = 0
  local acc_gap = 0
  while n do
    local nid = getid(n)
    local nxt = getnext(n)
    if nid == HLIST then
      idx = idx + 1
      local target = n
      if plan[idx] then
        local merged
        dhead, target, merged = merge_pair(dhead, n, plan[idx])
        nxt = getnext(target)
        if merged then
          idx = idx + 1
        end
      end
      local lh = getheight(target) + getdepth(target) + acc_gap
      acc_gap = 0
      dhead = advance_wraps(dhead, target, lh, lwraps[idx])
    elseif nid == GLUE then
      acc_gap = acc_gap + getfield(n, "width")
    elseif nid == KERN then
      acc_gap = acc_gap + getkern(n)
    end
    n = nxt
  end
  prune_finished_wraps()
  return tonode(dhead)
end

local function position_anchor(vlist, cur_y, is_odd, flipped)
  local aid = get_attribute(vlist, attr_anchor)
  local w = aid and all_wraps[aid]
  if not w then
    return
  end
  local side = resolve_side(w, is_odd)
  local mx = 0
  if side == "left" then
    mx = -w.overhang
  elseif side == "right" then
    mx = w.linewidth + w.overhang - w.media_w
  else
    local r = (w.ratio and w.ratio >= 0) and w.ratio or 0.5
    mx = math.floor(r * math.max(0, w.linewidth - w.media_w))
  end
  local extra = w.extra_h or 0
  local v_off = w.top_sep + w.vgap + math.floor(w.vbalance * extra)
  local inner = getlist(vlist)
  while inner do
    local iid = getid(inner)
    if iid == KERN then
      setkern(inner, v_off)
    elseif iid == HLIST then
      local hk = getlist(inner)
      if hk and getid(hk) == KERN then
        setkern(hk, w.lmargin + mx)
      end
      break
    end
    inner = getnext(inner)
  end
  if w.overhang > 0 and (side == "left" or side == "right") then
    if _G.ztex_par_note and _G.ztex_par_note.add_exclusion then
      local yt = cur_y + v_off
      local yb = yt + w.total_h + w.vgap
      _G.ztex_par_note.add_exclusion(side, yt, yb)
    end
  end
  if (side == "left" or side == "right") and w.planned_side
    and side ~= w.planned_side then
    flipped[w.id] = { from = w.planned_side, to = side, occ = w.planned_occ }
  end
end

local function fix_flipped_lines(dhead, flipped)
  if not next(flipped) then
    return
  end
  local n = dhead
  while n do
    if getid(n) == HLIST then
      local wid = get_attribute(n, attr_line)
      local fl = wid and flipped[wid]
      if fl and fl.occ and fl.occ > 0 then
        local sh = getfield(n, "shift")
        if fl.from == "right" and fl.to == "left" then
          setfield(n, "shift", sh + fl.occ)
        elseif fl.from == "left" and fl.to == "right" then
          setfield(n, "shift", math.max(0, sh - fl.occ))
        end
      end
    end
    n = getnext(n)
  end
end

local function pre_output(head)
  if not head or next_id == 0 then
    return head
  end
  local is_odd = (tex.count["c@page"] % 2) ~= 0
  local dhead = todirect(head)
  local cur_y = 0
  local flipped = {}
  local n = dhead
  while n do
    local nid = getid(n)
    if nid == VLIST then
      if get_attribute(n, attr_anchor) then
        position_anchor(n, cur_y, is_odd, flipped)
      end
      cur_y = cur_y + getheight(n) + getdepth(n)
    elseif nid == HLIST or nid == RULE then
      cur_y = cur_y + getheight(n) + getdepth(n)
    elseif nid == GLUE then
      cur_y = cur_y + getfield(n, "width")
    elseif nid == KERN then
      cur_y = cur_y + getkern(n)
    end
    n = getnext(n)
  end
  fix_flipped_lines(dhead, flipped)
  return tonode(dhead)
end

local function ensure_callbacks()
  if callbacks_added then
    return
  end
  callbacks_added = true
  luatexbase.add_to_callback(
    "post_linebreak_filter",
    post_linebreak,
    "ztex.par.wrap.post_linebreak"
  )
  ztex_lua_core.register_pre_output("ztex.par.wrap.place", 25, pre_output)
end

function M.begin_wrap(spec)
  ensure_callbacks()
  next_id = next_id + 1
  spec.id = next_id
  local b = tex.box[spec.box_num]
  if b then
    spec.media_node = copy_list(todirect(b))
  end
  spec.total_h = spec.media_h + spec.media_d
  local bs = tex.baselineskip.width
  if not bs or bs <= 0 then
    bs = 12 * 65536
  end
  local min_h = spec.top_sep + spec.vgap + spec.total_h
    + spec.vgap + spec.bottom_sep
  local n_lines = math.ceil(min_h / bs)
  spec.need_h = n_lines * bs
  spec.extra_h = spec.need_h - min_h
  spec.rem_h = spec.need_h
  spec.consumed_media = 0
  spec.placed = false
  local delay = math.max(0, (spec.start_line or 1) - 1) * bs
  local is_odd = (tex.count["c@page"] % 2) ~= 0
  local my_side = resolve_side(spec, is_odd)
  for _, ex in ipairs(active_wraps) do
    local ex_side = resolve_side(ex, is_odd)
    local collide = (my_side == ex_side) or (my_side == "center")
      or (ex_side == "center")
    local min_txt = 36 * 65536
    if not collide then
      local w1 = math.max(0, spec.media_w - spec.overhang + spec.gap)
      local w2 = math.max(0, ex.media_w - ex.overhang + ex.gap)
      if w1 + w2 + min_txt > spec.linewidth then
        collide = true
      end
    end
    if collide then
      delay = math.max(delay, ex.delay_h + ex.rem_h)
    end
  end
  spec.delay_h = delay
  all_wraps[next_id] = spec
  active_wraps[#active_wraps + 1] = spec
  return next_id
end

function M.clear_wraps()
  local rem = 0
  for _, w in ipairs(active_wraps) do
    local tot = w.delay_h + w.rem_h
    if tot > rem then
      rem = tot
    end
  end
  active_wraps = {}
  return math.ceil(rem)
end

function M.has_active()
  return #active_wraps > 0
end

return M
