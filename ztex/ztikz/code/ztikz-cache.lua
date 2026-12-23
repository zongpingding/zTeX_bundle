-- Copyright (C) 2026 Zongping Ding. LPPL 1.3c or later; maintained.
-- Filesystem transactions, atomic locking, and multi-backend cache maintenance.
-- Run with texlua; no Python or CAS is needed.
local lfs = require('lfs')
local md5 = require('md5')
local M = {checkpoint = function() end}

local root = 'ztikz_output'
local wolfram_data = root .. '/mma_data'
local python_data = root .. '/python_data'
local index = root .. '/ztikz.hash'
local lock_dir = root .. '/.ztikz-cache.lock'
local lock_stale_seconds = 120
local lock_wait_seconds = 10

local function digest(s) return md5.sumhexa(s):upper() end
local function read(path)
  local f = io.open(path, 'rb')
  if not f then return nil end
  local value = f:read('*a'); f:close(); return value
end
local function hash(path) local s = read(path); return s and digest(s) end
local function regular(path)
  return lfs.symlinkattributes(path, 'mode') == 'file'
end
local function safe(path)
  assert(not path:find('..', 1, true), 'parent traversal is unsupported')
  local current = ''
  for part in path:gmatch('[^/]+') do
    current = current == '' and part or current .. '/' .. part
    local mode = lfs.symlinkattributes(current, 'mode')
    assert(mode ~= 'link', 'symlink is unsupported: ' .. current)
    if current ~= path then
      assert(mode == 'directory', 'not a directory: ' .. current)
    end
  end
  local mode = lfs.symlinkattributes(path, 'mode')
  assert(mode == nil or mode == 'file', 'not a regular file: ' .. path)
end
local function write(path, value)
  safe(path)
  local f = assert(io.open(path, 'wb'))
  assert(f:write(value)); assert(f:close())
end
local function remove(path)
  safe(path)
  if regular(path) then assert(os.remove(path)) end
end
local function replace(source, target)
  safe(source); safe(target)
  -- Both paths are on the same filesystem. Never remove the old destination
  -- as a fallback if rename fails (e.g. on an unverified platform).
  assert(os.rename(source, target))
end
local function copy(source, target)
  safe(source)
  write(target, assert(read(source), 'missing source: ' .. source))
end
local function ishash(s) return #s == 32 and s:match('^%x+$') ~= nil end
local function lines(s)
  local out = {}
  for line in (s or ''):gmatch('([^\n]*)\n?') do
    out[#out+1] = line:gsub('\r$', '')
  end
  if out[#out] == '' then table.remove(out) end
  return out
end
local function basename(id)
  assert(ishash(id), 'expected a 32-digit request Hash')
  return wolfram_data .. '/' .. id
end

-- Atomic directory lock with stale-lock reclamation.
local function sleep_brief()
  local stop = os.clock() + 0.05
  while os.clock() < stop do end
end
local function reclaim_stale_lock()
  local mode = lfs.symlinkattributes(lock_dir, 'mode')
  if mode ~= 'directory' then return false end
  local stamp = read(lock_dir .. '/owner')
  local ts = stamp and tonumber(stamp:match('^ts=(%d+)'))
  local mtime = lfs.attributes(lock_dir, 'modification') or 0
  if os.time() - (ts or mtime) >= lock_stale_seconds then
    os.remove(lock_dir .. '/owner')
    return lfs.rmdir(lock_dir) == true
  end
  return false
end
function M.acquire_lock(timeout_s)
  if lfs.symlinkattributes(root, 'mode') ~= 'directory' then return false end
  local deadline = os.time() + (timeout_s or lock_wait_seconds)
  while true do
    if lfs.mkdir(lock_dir) then
      local f = io.open(lock_dir .. '/owner', 'wb')
      if f then f:write('ts=' .. tostring(os.time()) .. '\n'); f:close() end
      return true
    end
    reclaim_stale_lock()
    if os.time() >= deadline then
      error('timed out waiting for cache lock: ' .. lock_dir)
    end
    sleep_brief()
  end
end
function M.release_lock()
  if lfs.symlinkattributes(lock_dir, 'mode') == 'directory' then
    os.remove(lock_dir .. '/owner')
    lfs.rmdir(lock_dir)
  end
end
function M.with_lock(fn)
  local held = M.acquire_lock()
  local ok, res = pcall(fn)
  if held then M.release_lock() end
  if not ok then error(res, 0) end
  return res
end

-- Same journal format as the native TeX writer. A complete marker commits the
-- already-closed candidate; readers can use it even before mirror replacement.
function M.index_source()
  safe(index)
  local marker = read(index .. '.transaction')
  if not marker or marker == '' then return index end
  local a = lines(marker)
  if #a ~= 4 or a[1] ~= 'ZTEX-INDEX-1' or a[4] ~= 'END'
      or not ishash(a[2]) or not ishash(a[3]) then
    return index
  end
  for _, path in ipairs({index .. '.pending', index, index .. '.previous'}) do
    safe(path)
    local h = hash(path)
    if h == a[3] or (path ~= index .. '.pending' and h == a[2]) then
      return path
    end
  end
  error('index transaction has no intact candidate or previous version')
end
function M.recover_index()
  local source = M.index_source()
  if source ~= index then
    copy(source, index .. '.recover')
    replace(index .. '.recover', index)
  end
  if regular(index .. '.transaction') then remove(index .. '.transaction') end
end
function M.commit_index(value)
  M.recover_index()
  local previous = read(index) or ''
  write(index .. '.previous', previous)
  write(index .. '.pending', value)
  M.checkpoint('index-candidate')
  write(index .. '.transaction',
    'ZTEX-INDEX-1\n' .. digest(previous) .. '\n' .. digest(value) .. '\nEND\n')
  M.checkpoint('index-marker')
  replace(index .. '.pending', index)
  M.checkpoint('index-replaced')
  remove(index .. '.transaction')
end

-- Wolfram receipt and transaction recovery/publication.
local function wolfram_receipt(base, id)
  local s = read(base .. '.ok')
  if not s then return nil end
  local version, h, policy, artifact, status =
    s:match('^([^|\r\n]+)|([^|\r\n]+)|([^|\r\n]+)|([^|\r\n]+)|([^|\r\n]+)%s*$')
  if version ~= 'ZTEX-WOLFRAM-6' or h ~= id or not ishash(policy or '')
      or not ishash(artifact or '') or not ishash(status or '') then
    return nil
  end
  return {policy=policy, artifact=artifact, status=status}
end
local function wolfram_valid(base, ext, id)
  local r = wolfram_receipt(base, id)
  return r and hash(base .. '.' .. ext) == r.artifact
    and hash(base .. '.status') == r.status
end
local function wolfram_owner(base, id)
  local marker = lines(read(base .. '.prune-owner'))
  if #marker == 6 and marker[1] == 'ZTEX-PRUNE-OWNER-1' and marker[2] == id
      and (marker[3] == 'txt' or marker[3] == 'pdf') and ishash(marker[4])
      and marker[5] == 'ZTEX-WOLFRAM-6' and marker[6] == 'END' then
    local current = hash(base .. '.ok')
    if not current or current == marker[4] then
      return marker[3], marker[4]
    end
  end
  local r = wolfram_receipt(base, id)
  if r then
    for _, ext in ipairs({'txt', 'pdf'}) do
      if regular(base .. '.' .. ext)
          and hash(base .. '.' .. ext) == r.artifact then
        return ext, hash(base .. '.ok')
      end
    end
  end
end

-- Python v3 receipt and ownership inspection.
local function python_receipt(base, id)
  local s = read(base .. '.ok')
  if not s then return nil end
  local p = '^([^|\r\n]+)|([^|\r\n]+)|([^|\r\n]+)|([^|\r\n]+)'
    .. '|([^|\r\n]+)|([^|\r\n]+)|([^|\r\n]+)%s*$'
  local ver, h, kind, name_id, artifact, status, target = s:match(p)
  if ver ~= 'ZTEX-PYTHON-3' or h ~= id or not ishash(name_id or '')
      or not ishash(artifact or '') or not ishash(status or '')
      or not target or target == '' or target:find('[/\\]') then
    return nil
  end
  return {
    kind=kind, name_id=name_id, artifact=artifact,
    status=status, target=target,
  }
end
local function python_owner(base, id)
  local marker = lines(read(base .. '.prune-owner'))
  if #marker == 6 and marker[1] == 'ZTEX-PRUNE-OWNER-1' and marker[2] == id
      and marker[3] ~= '' and not marker[3]:find('[/\\]')
      and ishash(marker[4]) and marker[5] == 'ZTEX-PYTHON-3'
      and marker[6] == 'END' then
    local current = hash(base .. '.ok')
    if not current or current == marker[4] then
      return marker[3], marker[4]
    end
  end
  local r = python_receipt(base, id)
  if r then
    local art_path = python_data .. '/' .. r.target
    if regular(art_path) and hash(art_path) == r.artifact then
      return r.target, hash(base .. '.ok')
    end
  end
end

local function transaction(base)
  local s = read(base .. '.transaction')
  if not s then return nil end
  local a = lines(s)
  assert(#a == 6 and a[1] == 'ZTEX-PUBLISH-1' and ishash(a[2])
    and (a[3] == 'txt' or a[3] == 'pdf') and ishash(a[4])
    and (a[5] == 'old' or a[5] == 'new') and a[6] == 'END',
    'invalid publication journal')
  return a
end
local function clean_transaction(base, ext)
  remove(base .. '.transaction')
  for _, suffix in ipairs({'.rollback.ok', '.rollback.status',
      '.rollback.' .. ext, '.recover', '.next.ok', '.pending.receipt'}) do
    remove(base .. suffix)
  end
end
function M.recover(id)
  local base = basename(id)
  safe(base .. '.transaction')
  local t = transaction(base)
  if not t then return end
  assert(t[2] == id, 'publication journal Hash mismatch')
  local ext = t[3]
  if wolfram_valid(base, ext, id) and hash(base .. '.ok') == t[4] then
    clean_transaction(base, ext); return
  end
  if t[5] == 'old' then
    assert(wolfram_valid(base .. '.rollback', ext, id),
      'previous result is not intact')
    for _, suffix in ipairs({'.' .. ext, '.status', '.ok'}) do
      copy(base .. '.rollback' .. suffix, base .. '.recover')
      replace(base .. '.recover', base .. suffix)
      M.checkpoint('rollback' .. suffix)
    end
    assert(wolfram_valid(base, ext, id), 'rollback validation failed')
  else
    for _, suffix in ipairs({'.ok', '.status', '.' .. ext}) do
      remove(base .. suffix)
    end
  end
  clean_transaction(base, ext)
end

local function prepare_publish_backup(base, ext, id, new_receipt)
  local old = wolfram_valid(base, ext, id)
  if old then
    for _, suffix in ipairs({'.' .. ext, '.status', '.ok'}) do
      copy(base .. suffix, base .. '.rollback' .. suffix)
    end
    assert(wolfram_valid(base .. '.rollback', ext, id),
      'backup validation failed')
  end
  write(base .. '.next.ok', new_receipt)
  M.checkpoint('publish-backup')
  write(base .. '.transaction.next', table.concat({
    'ZTEX-PUBLISH-1', id, ext, digest(new_receipt),
    old and 'old' or 'new', 'END', ''}, '\n'))
  replace(base .. '.transaction.next', base .. '.transaction')
  M.checkpoint('publish-journal')
end
function M.publish(id, ext, policy, artifact_digest, status_digest)
  assert(ext == 'txt' or ext == 'pdf', 'unsupported output format')
  assert(ishash(policy) and ishash(artifact_digest) and ishash(status_digest),
    'invalid digest')
  local base = basename(id)
  M.recover(id)
  assert(hash(base .. '.pending.' .. ext) == artifact_digest,
    'candidate changed')
  assert(hash(base .. '.pending.status') == status_digest,
    'candidate status changed')
  local new_receipt = 'ZTEX-WOLFRAM-6|' .. id .. '|' .. policy .. '|'
    .. artifact_digest .. '|' .. status_digest .. '\n'
  prepare_publish_backup(base, ext, id, new_receipt)
  replace(base .. '.pending.status', base .. '.status')
  M.checkpoint('publish-status')
  replace(base .. '.pending.' .. ext, base .. '.' .. ext)
  M.checkpoint('publish-artifact')
  replace(base .. '.next.ok', base .. '.ok')
  M.checkpoint('publish-receipt')
  assert(wolfram_valid(base, ext, id), 'publication validation failed')
  clean_transaction(base, ext)
end

local function parse_index(s)
  local records, labels = {}, {}
  for _, line in ipairs(lines(s)) do
    line = line:match('^%s*(.-)%s*$')
    if line ~= '' then
      local label, history = line:match('^(.*):([^:]*)$')
      assert(label and label:match('%S') and history ~= '',
        'invalid index record; normalize the index before pruning')
      assert(not history:match('^%s*,') and not history:match(',%s*$')
        and not history:match(',%s*,'), 'invalid index history')
      if not records[label] then
        labels[#labels+1] = label; records[label] = {}
      end
      local r = records[label]
      for item in history:gmatch('[^,]+') do
        item = item:match('^%s*(.-)%s*$')
        assert(item:match('^[A-Za-z0-9-]+$'), 'invalid index Hash')
        for j=#r,1,-1 do if r[j] == item then table.remove(r, j) end end
        r[#r+1] = item
      end
    end
  end
  return records, labels
end

local wolfram_owned_suffix = {
  ['ok']=true, ['status']=true, ['wls']=true, ['source.wls']=true,
  ['log']=true, ['pending.ok']=true, ['pending.status']=true,
  ['pending.exit']=true, ['rollback.ok']=true, ['rollback.status']=true,
  ['next.ok']=true, ['transaction.next']=true, ['recover']=true,
  ['prune-owner']=true, ['prune-owner.next']=true,
}
local python_owned_suffix = {
  ['ok']=true, ['status']=true, ['py']=true, ['source.py']=true,
  ['log']=true, ['done']=true, ['exit']=true, ['out']=true,
  ['prune-owner']=true, ['prune-owner.next']=true,
}

local function record_owner(owned, proof, meta, id, val, d, backend, dir, proto)
  if val then
    owned[id] = val; proof[id] = d
    meta[id] = {backend=backend, dir=dir, proto=proto}
  end
end

local function check_scan_dir(dir, label, require_dir)
  if lfs.symlinkattributes(dir, 'mode') == 'directory' then return true end
  if require_dir then
    error(label .. ' output directory is missing or is a symlink')
  end
  return false
end

local function scan_wolfram(owned, proof, files, meta, require_dir)
  if not check_scan_dir(wolfram_data, 'Wolfram', require_dir) then return end
  safe(wolfram_data .. '/.prune-check')
  for name in lfs.dir(wolfram_data) do
    local id, suffix = name:match('^(%x+)%.(.+)$')
    if id and ishash(id) then
      if suffix == 'transaction' then
        error('unfinished publication for ' .. id .. '; recover it before pruning')
      end
      local path = wolfram_data .. '/' .. name
      if (suffix == 'ok' or suffix == 'prune-owner') and regular(path) then
        local ext, d = wolfram_owner(wolfram_data .. '/' .. id, id)
        record_owner(owned, proof, meta, id, ext, d, 'wolfram',
          wolfram_data, 'ZTEX-WOLFRAM-6')
      end
      if regular(path) then
        files[#files+1] = {
          id=id, path=path, suffix=suffix, name=name, backend='wolfram',
        }
      end
    end
  end
end

local function scan_python(owned, proof, files, meta, require_dir)
  if not check_scan_dir(python_data, 'Python', require_dir) then return end
  safe(python_data .. '/.prune-check')
  for name in lfs.dir(python_data) do
    local path = python_data .. '/' .. name
    local id, suffix = name:match('^(%x+)%.(.+)$')
    if id and ishash(id) and regular(path) then
      if suffix == 'ok' or suffix == 'prune-owner' then
        local target, d = python_owner(python_data .. '/' .. id, id)
        record_owner(owned, proof, meta, id, target, d, 'python',
          python_data, 'ZTEX-PYTHON-3')
      end
      files[#files+1] = {
        id=id, path=path, suffix=suffix, name=name, backend='python',
      }
    else
      local pid = name:match('^(%x+)_')
      if pid and ishash(pid) and regular(path) then
        files[#files+1] = {
          id=pid, path=path, suffix=nil, name=name, backend='python',
        }
      end
    end
  end
end

local function load_pins(pins, protected, pinned)
  if not pins then return end
  safe(pins)
  for _, id in ipairs(lines(assert(read(pins), 'missing pins file'))) do
    assert(ishash(id), 'invalid pinned Hash')
    protected[id] = true; pinned[id] = true
  end
end

local function filter_history(records, labels, owned, keep, pinned, protected)
  local output, removed, entries = {}, 0, {}
  for _, label in ipairs(labels) do
    local r, retained, n = records[label], {}, 0
    for j=#r,1,-1 do
      local id = r[j]
      if owned[id] then n = n + 1 end
      if not owned[id] or keep == 'all' or n <= tonumber(keep)
          or pinned[id] then
        table.insert(retained, 1, id); protected[id] = true
      else
        removed = removed + 1
        entries[#entries+1] = {label=label, hash=id}
      end
    end
    output[#output+1] = label .. ':' .. table.concat(retained, ',')
  end
  return output, removed, entries
end

local function is_eligible_entry(entry, owned, meta)
  local owner_val = owned[entry.id]
  local info = meta[entry.id]
  if not (owner_val and info and info.backend == entry.backend) then
    return false
  end
  if entry.backend == 'wolfram' then
    local ext, sfx = owner_val, entry.suffix
    return wolfram_owned_suffix[sfx] or sfx == ext
      or sfx == 'pending.' .. ext or sfx == 'rollback.' .. ext
  end
  return (entry.suffix and python_owned_suffix[entry.suffix])
    or entry.name == owner_val
end

local function collect_candidates(files, owned, meta, protected)
  local candidates, bytes = {}, 0
  for _, entry in ipairs(files) do
    if is_eligible_entry(entry, owned, meta) and not protected[entry.id] then
      safe(entry.path)
      entry.digest = hash(entry.path)
      bytes = bytes + lfs.attributes(entry.path, 'size')
      candidates[#candidates+1] = entry
    end
  end
  table.sort(candidates, function(a, b) return a.path < b.path end)
  return candidates, bytes
end

local function ensure_prune_owners(candidates, owned, proof, meta)
  local grouped = {}
  for _, entry in ipairs(candidates) do grouped[entry.id] = true end
  for id in pairs(grouped) do
    local info = meta[id]
    local base = info.dir .. '/' .. id
    local value = table.concat({
      'ZTEX-PRUNE-OWNER-1', id, owned[id], proof[id],
      info.proto, 'END', ''}, '\n')
    if read(base .. '.prune-owner') ~= value then
      write(base .. '.prune-owner.next', value)
      replace(base .. '.prune-owner.next', base .. '.prune-owner')
    end
    local present = false
    for _, entry in ipairs(candidates) do
      if entry.path == base .. '.prune-owner' then
        entry.digest = hash(entry.path); present = true
      end
    end
    if not present then
      candidates[#candidates+1] = {
        id=id, path=base .. '.prune-owner',
        digest=hash(base .. '.prune-owner'), backend=info.backend,
      }
    end
  end
end

local function prune_rank(path)
  if path:match('%.prune%-owner$') then return 3 end
  if path:match('%.ok$') then return 2 end
  return 1
end

local function delete_candidates(candidates, owned)
  table.sort(candidates, function(a, b)
    local ao, bo = prune_rank(a.path), prune_rank(b.path)
    if ao ~= bo then return ao < bo end
    return a.path < b.path
  end)
  for _, entry in ipairs(candidates) do
    safe(entry.path)
    assert(hash(entry.path) == entry.digest, 'candidate changed during pruning')
    remove(entry.path); M.checkpoint('prune-file')
    if entry.path:match('%.prune%-owner$') then
      M.checkpoint('prune-owner')
    elseif entry.path:match('%.ok$') then
      M.checkpoint('prune-receipt')
    elseif (entry.backend == 'wolfram'
        and entry.path:match('%.' .. owned[entry.id] .. '$'))
        or (entry.backend == 'python' and entry.name == owned[entry.id]) then
      M.checkpoint('prune-artifact')
    end
  end
end

local function apply_prune(original, updated, candidates, owned, proof, meta)
  assert((read(M.index_source()) or '') == original,
    'index changed during pruning')
  for _, entry in ipairs(candidates) do
    safe(entry.path)
    assert(hash(entry.path) == entry.digest, 'candidate changed during pruning')
  end
  ensure_prune_owners(candidates, owned, proof, meta)
  if updated ~= original then M.commit_index(updated) end
  M.checkpoint('prune-index')
  delete_candidates(candidates, owned)
end

function M.prune(keep, apply, pins, backend)
  backend = backend or 'wolfram'
  assert(backend == 'wolfram' or backend == 'python' or backend == 'all',
    'backend must be wolfram, python or all')
  assert(keep == 'all' or (keep:match('^[1-9]%d*$') and #keep <= 6),
    'keep must be all or 1--999999')
  safe(index)
  local original = read(M.index_source()) or ''
  local records, labels = parse_index(original)
  local owned, proof, protected, pinned, files, meta = {}, {}, {}, {}, {}, {}
  if backend == 'wolfram' or backend == 'all' then
    scan_wolfram(owned, proof, files, meta, backend == 'wolfram')
  end
  if backend == 'python' or backend == 'all' then
    scan_python(owned, proof, files, meta, backend == 'python')
  end
  load_pins(pins, protected, pinned)
  local output, removed, entries =
    filter_history(records, labels, owned, keep, pinned, protected)
  local candidates, bytes = collect_candidates(files, owned, meta, protected)
  local updated = #output == 0 and '' or table.concat(output, '\n') .. '\n'
  if apply then
    apply_prune(original, updated, candidates, owned, proof, meta)
  end
  return {
    files=candidates, bytes=bytes, history=removed,
    history_entries=entries, applied=apply,
  }
end

local function parse_prune_args(arguments)
  local keep, apply, pins, backend = 'all', false, nil, 'wolfram'
  local i = 2
  while i <= #arguments do
    local option = arguments[i]
    if option == '--apply' then
      apply = true
    elseif option == '--keep' then
      i = i + 1; keep = assert(arguments[i], 'missing keep value')
    elseif option == '--pins' then
      i = i + 1; pins = assert(arguments[i], 'missing pins path')
    elseif option == '--backend' then
      i = i + 1; backend = assert(arguments[i], 'missing backend value')
    else
      error('unknown prune option: ' .. option)
    end
    i = i + 1
  end
  return keep, apply, pins, backend
end

local function run_prune_cli(arguments)
  local keep, apply, pins, backend = parse_prune_args(arguments)
  local report = M.with_lock(function()
    return M.prune(keep, apply, pins, backend)
  end)
  for _, entry in ipairs(report.history_entries) do
    io.write((apply and 'forgot ' or 'history candidate ')
      .. entry.label .. ':' .. entry.hash .. '\n')
  end
  for _, entry in ipairs(report.files) do
    io.write((apply and 'removed ' or 'candidate ') .. entry.path .. '\n')
  end
  io.write(string.format('%s: %d files, %d bytes, %d history entries\n',
    apply and 'applied' or 'preview', #report.files, report.bytes,
    report.history))
end

function M.main(arguments)
  local command = arguments[1]
  if command == 'index-commit' then
    M.with_lock(function()
      local source = M.index_source()
      assert(source ~= index or regular(index .. '.pending'),
        'missing candidate')
      M.recover_index()
    end)
  elseif command == 'recover' then
    M.with_lock(function() M.recover(arguments[2]) end)
  elseif command == 'publish' then
    M.with_lock(function()
      M.publish(arguments[2], arguments[3], arguments[4],
        arguments[5], arguments[6])
    end)
  elseif command == 'prune' then
    run_prune_cli(arguments)
  else
    error('usage: texlua ztikz-cache.lua index-commit | recover HASH'
      .. ' | publish HASH EXT POLICY ARTIFACT STATUS'
      .. ' | prune [--backend wolfram|python|all] [--keep N|all]'
      .. ' [--pins FILE] [--apply]')
  end
  io.write('ZTEX-CACHE-OK\n')
end

if ... == 'module' then return M end
local ok, err = pcall(M.main, arg)
if not ok then
  io.stderr:write('ztikz cache: ' .. tostring(err) .. '\n')
  os.exit(1)
end
