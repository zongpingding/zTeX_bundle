-- This is file 'ztex-shipout-lua.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.
-- The latest version of this license is in
--                    http://www.latex-project.org/lppl.txt
-- and version 1.3 or later is part of all distributions of LaTeX
-- version 2005/12/01 or later.
--
-- This work has the LPPL maintenance status `maintained'.
--
-- The Current Maintainer of this work is Zongping Ding.

local M = _G.ztex_shipout_lua
if M then
  return M
end

M = {}
_G.ztex_shipout_lua = M

local direct = node.direct
local HLIST_ID = node.id("hlist")
local VLIST_ID = node.id("vlist")
local KERN_ID = node.id("kern")
local WHATSIT_ID = node.id("whatsit")

local W_WRITE = node.subtype("write")
local W_PDF_LITERAL = node.subtype("pdf_literal")
local W_PDF_DEST = node.subtype("pdf_dest")
local W_PDF_SETMATRIX = node.subtype("pdf_setmatrix")
local W_PDF_SAVE = node.subtype("pdf_save")
local W_PDF_RESTORE = node.subtype("pdf_restore")

local SP_TO_BP = 72.0 / (72.27 * 65536.0)
local MM_TO_SP = 65536.0 * 72.27 / 25.4
local IN_TO_SP = 65536.0 * 72.27

local PAPER_PRESETS = {
  a3 = { 297 * MM_TO_SP, 420 * MM_TO_SP },
  a4 = { 210 * MM_TO_SP, 297 * MM_TO_SP },
  a5 = { 148 * MM_TO_SP, 210 * MM_TO_SP },
  b5 = { 176 * MM_TO_SP, 250 * MM_TO_SP },
  letter = { 8.5 * IN_TO_SP, 11.0 * IN_TO_SP },
  legal = { 8.5 * IN_TO_SP, 14.0 * IN_TO_SP },
}

local function default_cfg()
  return {
    active = false,
    render = "direct",
    discard_writes = "flush",
    select_spec = "all",
    discard_spec = "",
    duplicate = 1,
    reverse = false,
    order_spec = "",
    pad_to_multiple = 1,
    scale = 1.0,
    fit = "contain",
    offset_x = 0,
    offset_y = 0,
    rotate = 0.0,
    flip = "none",
    trim_l = 0,
    trim_b = 0,
    trim_r = 0,
    trim_t = 0,
    clip = false,
    nup_rows = 1,
    nup_cols = 1,
    flow = "row",
    gutter_x = 0,
    gutter_y = 0,
    margin_x = 0,
    margin_y = 0,
    sheet_paper = "auto",
    sheet_width = 0,
    sheet_height = 0,
    sheet_landscape = false,
    frame = false,
    frame_width = math.floor(0.4 * 65536 + 0.5),
    frame_gray = 0.45,
    crop_marks = false,
    crop_length = math.floor(8.0 * 65536 + 0.5),
    crop_offset = math.floor(3.0 * 65536 + 0.5),
    booklet = false,
    signature = 0,
    binding = "left",
    duplex = "long-edge",
    creep = 0,
    handout = false,
    handout_rows = 3,
    handout_side = "right",
    handout_ratio = 0.48,
    handout_lines = 6,
    handout_line_gray = 0.70,
    handout_line_width = math.floor(0.4 * 65536 + 0.5),
  }
end

local state = {
  cfg = default_cfg(),
  stack = {},
  pool = {},
  ready_slots = {},
  pending_writes = {},
  pending_sheets = {},
  logical_seq = 0,
  sheet_count = 0,
  current_meta = nil,
}

local function copy_table(src)
  local dst = {}
  for k, v in pairs(src) do
    dst[k] = v
  end
  return dst
end

local function make_kern(sp)
  local k = direct.new(KERN_ID)
  direct.setkern(k, math.floor(sp + 0.5))
  return k
end

local function make_whatsit(sub)
  return direct.new(WHATSIT_ID, sub)
end

local function make_pdf_literal(data, mode)
  local n = make_whatsit(W_PDF_LITERAL)
  direct.setfield(n, "mode", mode or 0)
  direct.setfield(n, "data", data)
  return n
end

local function make_pdf_matrix(a, b, c, d)
  local n = make_whatsit(W_PDF_SETMATRIX)
  local s = string.format("%.6f %.6f %.6f %.6f", a, b, c, d)
  direct.setfield(n, "data", s)
  return n
end

local function append_node(head, tail, n)
  if not n then
    return head, tail
  end
  if not head then
    return n, n
  end
  direct.setlink(tail, n)
  return head, n
end

local function make_hlist(head, wd, ht, dp, shift)
  local h = direct.new(HLIST_ID)
  direct.setfield(h, "dir", "TLT")
  direct.setlist(h, head)
  direct.setwhd(h, math.floor(wd + 0.5), math.floor(ht + 0.5), math.floor(dp + 0.5))
  if shift and shift ~= 0 then
    direct.setshift(h, math.floor(shift + 0.5))
  end
  return h
end

local function make_vlist(head, wd, ht, dp, shift)
  local v = direct.new(VLIST_ID)
  direct.setfield(v, "dir", "TLT")
  direct.setlist(v, head)
  direct.setwhd(v, math.floor(wd + 0.5), math.floor(ht + 0.5), math.floor(dp + 0.5))
  if shift and shift ~= 0 then
    direct.setshift(v, math.floor(shift + 0.5))
  end
  return v
end

local function strip_side_effects(head)
  local cur = head
  while cur do
    local nxt = direct.getnext(cur)
    local id = direct.getid(cur)
    if id == HLIST_ID or id == VLIST_ID then
      local sub = direct.getlist(cur)
      if sub then
        direct.setlist(cur, strip_side_effects(sub))
      end
    elseif id == WHATSIT_ID then
      local st = direct.getsubtype(cur)
      if st == W_WRITE or st == W_PDF_DEST then
        head = direct.remove(head, cur, true)
      end
    end
    cur = nxt
  end
  return head
end

local function collect_writes(head, acc)
  local cur = head
  while cur do
    local id = direct.getid(cur)
    if id == HLIST_ID or id == VLIST_ID then
      local sub = direct.getlist(cur)
      if sub then
        collect_writes(sub, acc)
      end
    elseif id == WHATSIT_ID and direct.getsubtype(cur) == W_WRITE then
      acc[#acc + 1] = direct.copy(cur)
    end
    cur = direct.getnext(cur)
  end
end

local function parse_range_spec(spec)
  if not spec or spec == "" then
    return nil
  end
  local s = spec:gsub("%s+", ""):lower()
  if s == "" or s == "none" then
    return nil
  end
  if s == "all" or s == "odd" or s == "even" then
    return { mode = s }
  end
  local ranges = {}
  for token in s:gmatch("[^,]+") do
    local a, b = token:match("^(%d+)%-(%d*)$")
    if a then
      local lo = tonumber(a)
      local hi = (b ~= "") and tonumber(b) or math.huge
      ranges[#ranges + 1] = { lo = lo, hi = hi }
    else
      local hi_only = token:match("^%-(%d+)$")
      if hi_only then
        ranges[#ranges + 1] = { lo = 1, hi = tonumber(hi_only) }
      else
        local single = tonumber(token)
        if single then
          ranges[#ranges + 1] = { lo = single, hi = single }
        end
      end
    end
  end
  return { mode = "list", ranges = ranges }
end

local function match_range(parsed, idx)
  if not parsed then
    return false
  end
  if parsed.mode == "all" then
    return true
  elseif parsed.mode == "odd" then
    return (idx % 2) == 1
  elseif parsed.mode == "even" then
    return (idx % 2) == 0
  end
  for _, r in ipairs(parsed.ranges) do
    if idx >= r.lo and idx <= r.hi then
      return true
    end
  end
  return false
end

local function page_selected(cfg, idx)
  local sel = parse_range_spec(cfg.select_spec)
  local keep = (sel == nil) or match_range(sel, idx)
  if not keep then
    return false
  end
  local dis = parse_range_spec(cfg.discard_spec)
  if dis and match_range(dis, idx) then
    return false
  end
  return true
end

local function parse_order_spec(spec)
  local out = {}
  if not spec or spec == "" then
    return out
  end
  for tok in spec:gmatch("[^,%s]+") do
    local n = tonumber(tok)
    if n and n >= 1 then
      out[#out + 1] = math.floor(n)
    end
  end
  return out
end

local function is_booklet(cfg)
  return cfg.booklet or (cfg.signature and cfg.signature > 0)
end

local function sheet_capacity(cfg)
  if cfg.handout then
    return math.max(1, math.floor(cfg.handout_rows or 3))
  end
  return cfg.nup_rows * cfg.nup_cols
end

local function needs_batch_mode(cfg)
  return is_booklet(cfg)
    or cfg.reverse
    or (cfg.order_spec and cfg.order_spec ~= "")
    or (cfg.pad_to_multiple and cfg.pad_to_multiple > 1)
end

local function resolve_sheet_size(cfg, ref_entry)
  local w = cfg.sheet_width
  local h = cfg.sheet_height
  if w <= 0 or h <= 0 then
    local preset = PAPER_PRESETS[cfg.sheet_paper]
    if preset then
      w = (w > 0) and w or preset[1]
      h = (h > 0) and h or preset[2]
    else
      local rw = ref_entry and ref_entry.lw or tex.pagewidth
      local rh = ref_entry and ref_entry.lh or tex.pageheight
      if is_booklet(cfg) then
        rw = rw * 2
      end
      w = (w > 0) and w or rw
      h = (h > 0) and h or rh
    end
  end
  if cfg.sheet_landscape and w < h then
    w, h = h, w
  end
  return math.floor(w + 0.5), math.floor(h + 0.5)
end

local function compute_slot_rc(cfg, idx0)
  local rows = cfg.nup_rows
  local cols = cfg.nup_cols
  if cfg.flow == "col" then
    return idx0 % rows, math.floor(idx0 / rows)
  elseif cfg.flow == "rtl" then
    return math.floor(idx0 / cols), cols - 1 - (idx0 % cols)
  end
  return math.floor(idx0 / cols), idx0 % cols
end

local function detach_box(box_num)
  local raw = tex.box[box_num]
  if not raw then
    return nil
  end
  local src = direct.todirect(raw)
  local copy = direct.new(direct.getid(src))
  direct.setwhd(copy, direct.getwhd(src))
  direct.setshift(copy, direct.getshift(src))
  direct.setfield(copy, "dir", direct.getfield(src, "dir") or "TLT")
  direct.setlist(copy, direct.getlist(src))
  direct.setlist(src, nil)
  tex.box[box_num] = nil
  return copy
end

local function normalize_page(raw_box, lw, lh)
  local ho, vo = pdf.getorigin()
  local dx = ho + tex.hoffset
  local dy = vo + tex.voffset
  local _, bh, _ = direct.getwhd(raw_box)
  direct.setshift(raw_box, math.floor(dy + bh - lh + 0.5))
  local h, t = append_node(nil, nil, make_kern(dx))
  h, t = append_node(h, t, raw_box)
  return make_hlist(h, lw, lh, 0, 0)
end

local function clone_entry_box(entry, cfg, scratch_box)
  if cfg.render == "xform" then
    if not entry.emitted_once then
      entry.emitted_once = true
      collect_writes(entry.node, state.pending_writes)
    end
    if not entry.xform_id then
      local clean = strip_side_effects(direct.copy_list(entry.node))
      tex.box[scratch_box] = direct.tonode(clean)
      entry.xform_id = tex.saveboxresource(scratch_box, nil, nil, true)
    end
    local ref = direct.todirect(tex.useboxresource(entry.xform_id))
    return make_hlist(ref, entry.lw, entry.lh, 0, 0)
  end
  local cloned = direct.copy_list(entry.node)
  if entry.emitted_once then
    cloned = strip_side_effects(cloned)
  else
    entry.emitted_once = true
  end
  return cloned
end

local function build_overlay_pdf(cfg, hw, hh)
  local cmds = { "q" }
  if cfg.frame then
    local fw = cfg.frame_width * SP_TO_BP
    local gr = cfg.frame_gray
    cmds[#cmds + 1] = string.format(
      "%.4f G %.4f w %.4f %.4f %.4f %.4f re S",
      gr, fw, -hw, -hh, 2 * hw, 2 * hh
    )
  end
  if cfg.crop_marks then
    local cl = cfg.crop_length * SP_TO_BP
    local co = cfg.crop_offset * SP_TO_BP
    cmds[#cmds + 1] = "0 G 0.35 w"
    local corners = {
      { -hw, -hh, -1, -1 },
      { hw, -hh, 1, -1 },
      { hw, hh, 1, 1 },
      { -hw, hh, -1, 1 },
    }
    for _, c in ipairs(corners) do
      local x, y, sx, sy = c[1], c[2], c[3], c[4]
      cmds[#cmds + 1] = string.format(
        "%.4f %.4f m %.4f %.4f l %.4f %.4f m %.4f %.4f l S",
        x + sx * co, y, x + sx * (co + cl), y,
        x, y + sy * co, x, y + sy * (co + cl)
      )
    end
  end
  cmds[#cmds + 1] = "Q"
  return table.concat(cmds, " ")
end

local function compute_transform(entry, cfg, cw, ch, extra_rot)
  local tw = math.max(1, entry.lw - cfg.trim_l - cfg.trim_r)
  local th = math.max(1, entry.lh - cfg.trim_b - cfg.trim_t)
  local rad = math.rad(cfg.rotate + (extra_rot or 0))
  local cosv, sinv = math.cos(rad), math.sin(rad)
  local rw = math.abs(tw * cosv) + math.abs(th * sinv)
  local rh = math.abs(tw * sinv) + math.abs(th * cosv)
  local sfit = 1.0
  if cfg.fit == "contain" then
    sfit = math.min(cw / rw, ch / rh)
  elseif cfg.fit == "cover" then
    sfit = math.max(cw / rw, ch / rh)
  end
  local k = sfit * cfg.scale
  local fx = (cfg.flip == "horizontal" or cfg.flip == "both") and -1 or 1
  local fy = (cfg.flip == "vertical" or cfg.flip == "both") and -1 or 1
  return {
    tw = tw,
    th = th,
    pcx = cfg.trim_l + tw * 0.5,
    pcy = cfg.trim_b + th * 0.5,
    rw = rw,
    rh = rh,
    k = k,
    a = k * fx * cosv,
    b = k * fx * sinv,
    c = -k * fy * sinv,
    d = k * fy * cosv,
  }
end

local function place_entry(entry, cfg, cx, cy, cw, ch, scratch_box, erot, edx)
  local tr = compute_transform(entry, cfg, cw, ch, erot)
  local pbox = clone_entry_box(entry, cfg, scratch_box)
  direct.setshift(pbox, math.floor(tr.pcy + 0.5))
  local ih, it = append_node(nil, nil, make_kern(-tr.pcx))
  ih, it = append_node(ih, it, pbox)
  local centered = make_hlist(ih, 0, 0, 0, 0)
  local sh, st = append_node(nil, nil, make_whatsit(W_PDF_SAVE))
  sh, st = append_node(sh, st, make_pdf_matrix(tr.a, tr.b, tr.c, tr.d))
  if cfg.clip then
    local hw = tr.tw * 0.5 * SP_TO_BP
    local hh = tr.th * 0.5 * SP_TO_BP
    local clip_s = string.format(
      "%.4f %.4f %.4f %.4f re W n", -hw, -hh, 2 * hw, 2 * hh
    )
    sh, st = append_node(sh, st, make_pdf_literal(clip_s, 0))
  end
  sh, st = append_node(sh, st, centered)
  sh, st = append_node(sh, st, make_whatsit(W_PDF_RESTORE))
  if cfg.frame or cfg.crop_marks then
    local bhw = tr.rw * tr.k * 0.5 * SP_TO_BP
    local bhh = tr.rh * tr.k * 0.5 * SP_TO_BP
    local ov = make_pdf_literal(build_overlay_pdf(cfg, bhw, bhh), 0)
    sh, st = append_node(sh, st, ov)
  end
  local tx = cx + cfg.offset_x + (edx or 0)
  local ty = cy + cfg.offset_y
  local slot_box = make_hlist(sh, 0, 0, 0, -ty)
  local wh, wt = append_node(nil, nil, make_kern(tx))
  wh, wt = append_node(wh, wt, slot_box)
  return make_hlist(wh, 0, 0, 0, 0)
end

local function drain_pending_writes(head, tail)
  if #state.pending_writes > 0 then
    for _, wn in ipairs(state.pending_writes) do
      head, tail = append_node(head, tail, wn)
    end
    state.pending_writes = {}
  end
  return head, tail
end

local function build_notes_pdf(cfg, nx, ny, nw, nh)
  local nlines = math.floor(cfg.handout_lines or 0)
  if nlines <= 0 or nw <= 0 or nh <= 0 then
    return nil
  end
  local lw = (cfg.handout_line_width or 26214) * SP_TO_BP
  local gr = cfg.handout_line_gray or 0.70
  local x1 = nx * SP_TO_BP
  local x2 = (nx + nw) * SP_TO_BP
  local step = nh / (nlines + 0.6)
  local cmds = { string.format("q %.4f G %.4f w", gr, lw) }
  for i = 1, nlines do
    local y = (ny + nh - i * step) * SP_TO_BP
    cmds[#cmds + 1] = string.format("%.4f %.4f m %.4f %.4f l S", x1, y, x2, y)
  end
  cmds[#cmds + 1] = "Q"
  return table.concat(cmds, " ")
end

local function handout_row_rects(cfg, mx, ry, uw, rh)
  local ratio = math.min(0.85, math.max(0.15, cfg.handout_ratio or 0.48))
  local side = cfg.handout_side or "right"
  if side == "bottom" then
    local gy = math.max(0, cfg.gutter_y)
    local av = math.max(1, rh - gy)
    local th = av * ratio
    local nh = av - th
    return mx, ry + nh + gy, uw, th, mx, ry, uw, nh
  end
  local gx = math.max(0, cfg.gutter_x)
  local av = math.max(1, uw - gx)
  local tw = av * ratio
  local nw = av - tw
  if side == "left" then
    return mx + nw + gx, ry, tw, rh, mx, ry, nw, rh
  end
  return mx, ry, tw, rh, mx + tw + gx, ry, nw, rh
end

local function build_handout_sheet(slots, cfg, scratch_box)
  local ref_entry = nil
  for _, e in ipairs(slots) do
    if e then
      ref_entry = e
      break
    end
  end
  local sw, sh = resolve_sheet_size(cfg, ref_entry)
  local rows = math.max(1, math.floor(cfg.handout_rows or 3))
  local uw = math.max(1, sw - 2 * cfg.margin_x)
  local uh = math.max(1, sh - 2 * cfg.margin_y - (rows - 1) * cfg.gutter_y)
  local rh = uh / rows
  local head, tail = drain_pending_writes(nil, nil)
  local lpages = {}
  for idx, entry in ipairs(slots) do
    if entry then
      local r = idx - 1
      local ry = cfg.margin_y + (rows - 1 - r) * (rh + cfg.gutter_y)
      local tx, ty, tw, th, nx, ny, nw, nh =
        handout_row_rects(cfg, cfg.margin_x, ry, uw, rh)
      local placed = place_entry(
        entry, cfg, tx + tw * 0.5, ty + th * 0.5, tw, th, scratch_box
      )
      head, tail = append_node(head, tail, placed)
      local notes = build_notes_pdf(cfg, nx, ny, nw, nh)
      if notes then
        head, tail = append_node(head, tail, make_pdf_literal(notes, 0))
      end
      lpages[#lpages + 1] = tostring(entry.seq)
    end
  end
  local sheet_h = make_hlist(head, sw, sh, 0, 0)
  state.sheet_count = state.sheet_count + 1
  return {
    node = sheet_h,
    sheet_number = state.sheet_count,
    sheet_width = sw,
    sheet_height = sh,
    slot_count = #slots,
    logical_pages = table.concat(lpages, ","),
    sheet_side = "single",
  }
end

local function build_booklet_side(left_e, right_e, cfg, leaf_k, is_back, sbox)
  local ref_entry = left_e or right_e
  local sw, sh = resolve_sheet_size(cfg, ref_entry)
  local uw = math.max(1, sw - 2 * cfg.margin_x - cfg.gutter_x)
  local uh = math.max(1, sh - 2 * cfg.margin_y)
  local cw, ch = uw * 0.5, uh
  local delta = leaf_k * (cfg.creep or 0)
  local flip180 = is_back and (cfg.duplex == "short-edge")
  local erot = flip180 and 180 or 0
  local head, tail = drain_pending_writes(nil, nil)
  local lpages = {}
  local pair = {
    { entry = left_e, cx = cfg.margin_x + cw * 0.5, dx = delta },
    { entry = right_e, cx = cfg.margin_x + cw + cfg.gutter_x + cw * 0.5,
      dx = -delta },
  }
  local cy0 = cfg.margin_y + ch * 0.5
  for _, item in ipairs(pair) do
    if item.entry then
      local cx, cy, dx = item.cx, cy0, item.dx
      if flip180 then
        cx, cy, dx = sw - cx, sh - cy, -dx
      end
      local placed = place_entry(item.entry, cfg, cx, cy, cw, ch, sbox, erot, dx)
      head, tail = append_node(head, tail, placed)
      lpages[#lpages + 1] = tostring(item.entry.seq)
    end
  end
  local sheet_h = make_hlist(head, sw, sh, 0, 0)
  state.sheet_count = state.sheet_count + 1
  return {
    node = sheet_h,
    sheet_number = state.sheet_count,
    sheet_width = sw,
    sheet_height = sh,
    slot_count = 2,
    logical_pages = table.concat(lpages, ","),
    sheet_side = is_back and "back" or "front",
  }
end

local function emit_booklet_sheets(seq, cfg, scratch_box)
  if #seq == 0 then
    return
  end
  local sig = (cfg.signature and cfg.signature > 0)
    and (math.ceil(cfg.signature / 4) * 4)
    or math.max(4, math.ceil(#seq / 4) * 4)
  local offset = 0
  while offset < #seq do
    local chunk = {}
    for i = 1, sig do
      chunk[i] = seq[offset + i] or false
    end
    local leaves = sig / 4
    for k = 0, leaves - 1 do
      local fl, fr = chunk[sig - 2 * k], chunk[2 * k + 1]
      local bl, br = chunk[2 * k + 2], chunk[sig - 2 * k - 1]
      if cfg.binding == "right" then
        fl, fr = fr, fl
        bl, br = br, bl
      end
      state.pending_sheets[#state.pending_sheets + 1] =
        build_booklet_side(fl, fr, cfg, k, false, scratch_box)
      state.pending_sheets[#state.pending_sheets + 1] =
        build_booklet_side(bl, br, cfg, k, true, scratch_box)
    end
    offset = offset + sig
  end
end

local function build_sheet(slots, cfg, scratch_box)
  if cfg.handout then
    return build_handout_sheet(slots, cfg, scratch_box)
  end
  local ref_entry = nil
  for _, e in ipairs(slots) do
    if e then
      ref_entry = e
      break
    end
  end
  local sw, sh = resolve_sheet_size(cfg, ref_entry)
  local rows, cols = cfg.nup_rows, cfg.nup_cols
  local uw = math.max(1, sw - 2 * cfg.margin_x - (cols - 1) * cfg.gutter_x)
  local uh = math.max(1, sh - 2 * cfg.margin_y - (rows - 1) * cfg.gutter_y)
  local cw, ch = uw / cols, uh / rows
  local head, tail = nil, nil
  if #state.pending_writes > 0 then
    for _, wn in ipairs(state.pending_writes) do
      head, tail = append_node(head, tail, wn)
    end
    state.pending_writes = {}
  end
  local lpages = {}
  for idx, entry in ipairs(slots) do
    if entry then
      local r, c = compute_slot_rc(cfg, idx - 1)
      local cx = cfg.margin_x + c * (cw + cfg.gutter_x) + cw * 0.5
      local cy = cfg.margin_y + (rows - 1 - r) * (ch + cfg.gutter_y) + ch * 0.5
      local placed = place_entry(entry, cfg, cx, cy, cw, ch, scratch_box)
      head, tail = append_node(head, tail, placed)
      lpages[#lpages + 1] = tostring(entry.seq)
    end
  end
  local sheet_h = make_hlist(head, sw, sh, 0, 0)
  state.sheet_count = state.sheet_count + 1
  return {
    node = sheet_h,
    sheet_number = state.sheet_count,
    sheet_width = sw,
    sheet_height = sh,
    slot_count = #slots,
    logical_pages = table.concat(lpages, ","),
  }
end

local function free_pool()
  for _, entry in ipairs(state.pool) do
    if entry.node then
      direct.flush_list(entry.node)
      entry.node = nil
    end
  end
  state.pool = {}
  state.ready_slots = {}
end

local function flush_ready_window(cfg, scratch_box, force_partial)
  local cap = sheet_capacity(cfg)
  while #state.ready_slots >= cap
    or (force_partial and #state.ready_slots > 0) do
    local batch = {}
    local take = math.min(cap, #state.ready_slots)
    for _ = 1, take do
      batch[#batch + 1] = table.remove(state.ready_slots, 1)
    end
    local sheet = build_sheet(batch, cfg, scratch_box)
    state.pending_sheets[#state.pending_sheets + 1] = sheet
  end
end

local function build_batch_sequence(cfg)
  local seq = {}
  local order = parse_order_spec(cfg.order_spec)
  if #order > 0 then
    for _, idx in ipairs(order) do
      local entry = state.pool[idx]
      if entry then
        for _ = 1, cfg.duplicate do
          seq[#seq + 1] = entry
        end
      end
    end
  else
    for _, entry in ipairs(state.pool) do
      if page_selected(cfg, entry.seq) then
        for _ = 1, cfg.duplicate do
          seq[#seq + 1] = entry
        end
      elseif cfg.discard_writes == "flush" then
        collect_writes(entry.node, state.pending_writes)
      end
    end
  end
  if cfg.reverse then
    local n = #seq
    for i = 1, math.floor(n / 2) do
      seq[i], seq[n - i + 1] = seq[n - i + 1], seq[i]
    end
  end
  local mult = cfg.pad_to_multiple or 1
  if mult > 1 and #seq > 0 then
    local rem = #seq % mult
    if rem ~= 0 then
      for _ = 1, (mult - rem) do
        seq[#seq + 1] = false
      end
    end
  end
  return seq
end

function M.capture(box_num, scratch_box)
  local raw = detach_box(box_num)
  if not raw then
    return
  end
  local lw, lh = tex.pagewidth, tex.pageheight
  local norm = normalize_page(raw, lw, lh)
  state.logical_seq = state.logical_seq + 1
  local entry = {
    seq = state.logical_seq,
    node = norm,
    lw = lw,
    lh = lh,
    emitted_once = false,
    xform_id = nil,
  }
  local cfg = state.cfg
  if needs_batch_mode(cfg) then
    state.pool[#state.pool + 1] = entry
    return
  end
  if not page_selected(cfg, entry.seq) then
    if cfg.discard_writes == "flush" then
      collect_writes(entry.node, state.pending_writes)
    end
    direct.flush_list(entry.node)
    return
  end
  state.pool[#state.pool + 1] = entry
  for _ = 1, cfg.duplicate do
    state.ready_slots[#state.ready_slots + 1] = entry
  end
  local cap = sheet_capacity(cfg)
  if #state.ready_slots >= cap then
    flush_ready_window(cfg, scratch_box, false)
    if #state.ready_slots == 0 then
      free_pool()
    end
  end
end

function M.flush(scratch_box)
  local cfg = state.cfg
  if needs_batch_mode(cfg) then
    local seq = build_batch_sequence(cfg)
    if is_booklet(cfg) then
      emit_booklet_sheets(seq, cfg, scratch_box)
      free_pool()
      state.pending_writes = {}
      return
    end
    local cap = sheet_capacity(cfg)
    local idx = 1
    while idx <= #seq do
      local batch = {}
      for _ = 1, cap do
        if idx <= #seq then
          batch[#batch + 1] = seq[idx]
          idx = idx + 1
        end
      end
      local sheet = build_sheet(batch, cfg, scratch_box)
      state.pending_sheets[#state.pending_sheets + 1] = sheet
    end
  else
    flush_ready_window(cfg, scratch_box, true)
  end
  free_pool()
  state.pending_writes = {}
end

function M.pop_sheet(target_box)
  if #state.pending_sheets == 0 then
    state.current_meta = nil
    tex.sprint("0")
    return
  end
  local sheet = table.remove(state.pending_sheets, 1)
  state.current_meta = sheet
  tex.box[target_box] = direct.tonode(sheet.node)
  tex.sprint("1")
end

function M.apply_sheet_pagesize()
  local m = state.current_meta
  if not m then
    return
  end
  state.saved_pw = tex.pagewidth
  state.saved_ph = tex.pageheight
  tex.pagewidth = m.sheet_width
  tex.pageheight = m.sheet_height
end

function M.restore_pagesize()
  if state.saved_pw and state.saved_ph then
    tex.pagewidth = state.saved_pw
    tex.pageheight = state.saved_ph
    state.saved_pw = nil
    state.saved_ph = nil
  end
end

function M.finalize_sheet(sheet_box, hook_box)
  local sheet = detach_box(sheet_box)
  if not sheet then
    return
  end
  local meta = state.current_meta
  local sh = meta and meta.sheet_height or tex.pageheight
  local sw = meta and meta.sheet_width or tex.pagewidth
  local hbox = detach_box(hook_box)
  if hbox then
    local wrapped = make_hlist(hbox, 0, 0, 0, -sh)
    local list = direct.getlist(sheet)
    if list then
      local tail = direct.tail(list)
      direct.setlink(tail, wrapped)
    else
      direct.setlist(sheet, wrapped)
    end
  end
  local ho, vo = pdf.getorigin()
  local dx = ho + tex.hoffset
  local dy = vo + tex.voffset
  direct.setshift(sheet, -dx)
  local vh, vt = append_node(nil, nil, make_kern(-dy))
  vh, vt = append_node(vh, vt, sheet)
  local out = make_vlist(vh, sw, 0, 0, 0)
  tex.box[sheet_box] = direct.tonode(out)
end

function M.get_meta(key)
  local m = state.current_meta
  if not m then
    return ""
  end
  if key == "sheet-number" then
    return tostring(m.sheet_number)
  elseif key == "sheet-width" then
    return string.format("%.5fpt", m.sheet_width / 65536.0)
  elseif key == "sheet-height" then
    return string.format("%.5fpt", m.sheet_height / 65536.0)
  elseif key == "slot-count" then
    return tostring(m.slot_count)
  elseif key == "logical-pages" then
    return m.logical_pages
  elseif key == "sheet-side" then
    return m.sheet_side or "single"
  end
  return ""
end

function M.push_scope()
  state.stack[#state.stack + 1] = {
    cfg = copy_table(state.cfg),
    logical_seq = state.logical_seq,
  }
  state.cfg = default_cfg()
  state.cfg.active = true
  state.logical_seq = 0
end

function M.pop_scope()
  local prev = table.remove(state.stack)
  if prev then
    state.cfg = prev.cfg
    state.logical_seq = prev.logical_seq
  else
    state.cfg = default_cfg()
    state.logical_seq = 0
  end
  return state.cfg.active
end

function M.set_opt(key, val)
  state.cfg[key] = val
end

function M.set_nup(spec)
  if not spec or spec == "" or spec == "none" then
    state.cfg.nup_rows = 1
    state.cfg.nup_cols = 1
    return
  end
  local r, c = spec:lower():match("^(%d+)x(%d+)$")
  if r and c then
    state.cfg.nup_rows = math.max(1, tonumber(r))
    state.cfg.nup_cols = math.max(1, tonumber(c))
  end
end

function M.set_trim(l, b, r, t)
  state.cfg.trim_l = l
  state.cfg.trim_b = b
  state.cfg.trim_r = r
  state.cfg.trim_t = t
end

function M.is_active()
  return state.cfg.active
end

function M.reset_sheet_count()
  state.sheet_count = 0
end

return M
