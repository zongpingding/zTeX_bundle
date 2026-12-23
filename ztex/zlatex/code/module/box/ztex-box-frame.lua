-- This is file 'ztex-box-frame.lua' of ztex bundle.
-- The following code is experimental and will likely change.
-- Copyright 2024, 2025, 2026 Zongping Ding.
--
-- This work may be distributed and/or modified under the
-- conditions of the LaTeX Project Public License, either
-- version 1.3 of this license or any later version.

local M = _G.ztex_box_frame
if M then
  return M
end

M = {}
_G.ztex_box_frame = M

local HLIST_ID = node.id("hlist")
local VLIST_ID = node.id("vlist")
local RULE_ID  = node.id("rule")
local GLUE_ID  = node.id("glue")
local KERN_ID  = node.id("kern")
local INS_ID   = node.id("ins")
local SP_TO_BP = 72 / (72.27 * 65536)

local FRAME_ATTR = luatexbase.new_attribute("ztex_box_frame")
local EDGE_ATTR  = luatexbase.new_attribute("ztex_box_frame_edge")
local HOIST_ATTR = luatexbase.new_attribute("ztex_box_hoist")

M.frame_attr = FRAME_ATTR
M.edge_attr  = EDGE_ATTR
M.hoist_attr = HOIST_ATTR

local frames = {}
local callbacks_registered = false

local function parse_rgb(spec)
  if not spec or spec == "" or spec == "none" then
    return nil
  end
  local s = spec:gsub(",", " "):gsub("^%s+", ""):gsub("%s+$", "")
  if s == "" then
    return nil
  end
  return s
end

function M.register(id, cfg)
  frames[id] = {
    x_left      = cfg.x_left or 0,
    width       = cfg.width or 0,
    pad_top     = cfg.pad_top or 0,
    pad_bottom  = cfg.pad_bottom or 0,
    rule_left   = cfg.rule_left or 0,
    rule_right  = cfg.rule_right or 0,
    rule_top    = cfg.rule_top or 0,
    rule_bottom = cfg.rule_bottom or 0,
    open_breaks = cfg.open_breaks and true or false,
    bg_rgb      = parse_rgb(cfg.bg_rgb),
    rule_rgb    = parse_rgb(cfg.rule_rgb),
  }
end

local function node_vspan(n)
  local id = n.id
  if id == HLIST_ID or id == VLIST_ID or id == RULE_ID then
    return (n.height or 0) + (n.depth or 0)
  elseif id == GLUE_ID then
    return n.width or 0
  elseif id == KERN_ID then
    return n.kern or 0
  end
  return 0
end

local function extract_from_list(head, out)
  local cur = head
  while cur do
    local nxt = cur.next
    local id = cur.id
    if id == INS_ID then
      head = node.remove(head, cur)
      cur.next = nil
      cur.prev = nil
      out[#out + 1] = cur
    elseif (id == HLIST_ID or id == VLIST_ID) and cur.list then
      cur.list = extract_from_list(cur.list, out)
    end
    cur = nxt
  end
  return head
end

local function should_hoist(n)
  local h = node.get_attribute(n, HOIST_ATTR)
  return h and h == 1
end

local function hoist_vlist(head)
  local cur = head
  while cur do
    local nxt = cur.next
    local id = cur.id
    if (id == HLIST_ID or id == VLIST_ID) and cur.list and should_hoist(cur) then
      local out = {}
      cur.list = extract_from_list(cur.list, out)
      local after = cur
      for i = 1, #out do
        head = node.insert_after(head, after, out[i])
        after = out[i]
      end
    end
    cur = nxt
  end
  return head
end

function M.buildpage_hoist()
  local head = tex.lists.contrib_head
  if head then
    tex.lists.contrib_head = hoist_vlist(head)
  end
end

function M.pre_output_hoist(head)
  if not head then
    return head
  end
  return hoist_vlist(head)
end

local function scan_page_frames(head)
  local by_id = {}
  local order = {}
  local y = 0
  local cur = head
  while cur do
    local span = node_vspan(cur)
    local fid = node.get_attribute(cur, FRAME_ATTR)
    if fid and frames[fid] then
      local edge = node.get_attribute(cur, EDGE_ATTR) or 0
      local rec = by_id[fid]
      if not rec then
        rec = {
          id = fid, first_node = cur,
          y_top = y, y_bot = y + span,
          has_start = false, has_end = false,
        }
        by_id[fid] = rec
        order[#order + 1] = rec
      else
        if y + span > rec.y_bot then
          rec.y_bot = y + span
        end
      end
      if edge == 1 then
        rec.has_start = true
      elseif edge == 2 then
        rec.has_end = true
      end
    end
    y = y + span
    cur = cur.next
  end
  return order
end

local function fmt(x)
  return string.format("%.4f", x)
end

local function add_rect(cmds, x, y, w, h)
  if w > 0 and h > 0 then
    cmds[#cmds + 1] = fmt(x) .. " " .. fmt(y) .. " "
      .. fmt(w) .. " " .. fmt(h) .. " re f"
  end
end

local function slice_vertical_rules(cfg, rec)
  local state = (rec.has_start and rec.has_end) and "whole"
    or (rec.has_start and "first")
    or (rec.has_end and "last")
    or "middle"
  local top_w, bot_w = cfg.rule_top, cfg.rule_bottom
  if cfg.open_breaks then
    if state == "middle" or state == "last" then top_w = 0 end
    if state == "first" or state == "middle" then bot_w = 0 end
  end
  return top_w, bot_w
end

local function build_frame_pdf(cfg, rec)
  local top_w, bot_w = slice_vertical_rules(cfg, rec)
  local y_top_draw = rec.has_start and rec.y_top
    or (rec.y_top - cfg.pad_top - top_w)
  local y_bot_draw = rec.has_end and rec.y_bot
    or (rec.y_bot + cfg.pad_bottom + bot_w)
  local h_bp = (y_bot_draw - y_top_draw) * SP_TO_BP
  local w_bp = cfg.width * SP_TO_BP
  if h_bp <= 0 or w_bp <= 0 then
    return nil
  end
  local x0 = cfg.x_left * SP_TO_BP
  local y0 = (rec.y_top - y_top_draw) * SP_TO_BP - h_bp
  local cmds = { "q" }
  if cfg.bg_rgb then
    cmds[#cmds + 1] = cfg.bg_rgb .. " rg"
    add_rect(cmds, x0, y0, w_bp, h_bp)
  end
  if cfg.rule_rgb then
    local lw = cfg.rule_left * SP_TO_BP
    local rw = cfg.rule_right * SP_TO_BP
    local tw = top_w * SP_TO_BP
    local bw = bot_w * SP_TO_BP
    if lw > 0 or rw > 0 or tw > 0 or bw > 0 then
      cmds[#cmds + 1] = cfg.rule_rgb .. " rg"
      add_rect(cmds, x0, y0, lw, h_bp)
      add_rect(cmds, x0 + w_bp - rw, y0, rw, h_bp)
      add_rect(cmds, x0, y0 + h_bp - tw, w_bp, tw)
      add_rect(cmds, x0, y0, w_bp, bw)
    end
  end
  if #cmds == 1 then
    return nil
  end
  cmds[#cmds + 1] = "Q"
  return table.concat(cmds, " ")
end

local function make_literal_hlist(cmd)
  local w = node.new("whatsit", "pdf_literal")
  w.mode = 0
  w.data = cmd
  local h = node.new(HLIST_ID)
  h.dir = "TLT"
  h.width = 0
  h.height = 0
  h.depth = 0
  h.list = w
  return h
end

function M.draw_page(head)
  if not head then
    return head
  end
  local spans = scan_page_frames(head)
  for i = 1, #spans do
    local rec = spans[i]
    local cfg = frames[rec.id]
    local cmd = cfg and build_frame_pdf(cfg, rec)
    if cmd then
      head = node.insert_before(head, rec.first_node, make_literal_hlist(cmd))
    end
  end
  return head
end

function M.ensure_callbacks()
  if callbacks_registered then
    return
  end
  callbacks_registered = true
  local core = _G.ztex_lua_core
  if core then
    core.register_pre_output("ztex.box.frame.hoist", 10, M.pre_output_hoist)
    core.register_pre_output("ztex.box.frame.draw", 30, M.draw_page)
  end
  luatexbase.add_to_callback(
    "buildpage_filter",
    M.buildpage_hoist,
    "ztex.box.frame.buildpage_hoist"
  )
end

M.ensure_callbacks()

return M
