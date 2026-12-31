local esc = { ['"'] = '\\"', ['\\'] = '\\\\', ['\b'] = '\\b', ['\f'] = '\\f', ['\n'] = '\\n', ['\r'] = '\\r', ['\t'] = '\\t' }
local function quote(s)
  return '"' .. tostring(s):gsub('[%z\1-\31\\"]', function(c)
    return esc[c] or string.format('\\u%04x',c:byte())
  end) .. '"'
end

local function strings(value)
  local fields = {}
  if type(value) == 'table' then
    for _, item in ipairs(value) do fields[#fields+1] = quote(item) end
  end
  return '[' .. table.concat(fields, ',') .. ']'
end

function range_event(_, timestamp, event)
  local date, time, offset = tostring(event.TimeCreated or ''):match('^(%d%d%d%d%-%d%d%-%d%d) (%d%d:%d%d:%d%d) ([+-]%d%d%d%d)$')
  local event_time = date and (date .. 'T' .. time .. offset:sub(1,3) .. ':' .. offset:sub(4,5)) or os.date('!%Y-%m-%dT%H:%M:%SZ', math.floor(timestamp))
  local provider = event.ProviderName or ''
  local host = event.Computer or os.getenv('COMPUTERNAME') or '-'
  local code = tonumber(event.EventID) or 0
  local record = tonumber(event.EventRecordID) or 0
  local json = table.concat({
    '"schema_version":"1"', '"os_type":"windows"', '"dataset":"windows.eventlog"',
    '"host_name":'..quote(host), '"event_time":'..quote(event_time),
    '"event_provider":'..quote(provider), '"event_code":'..quote(string.format('%d',code)),
    '"message":'..quote(event.Message or ''), '"Channel":'..quote(event.Channel or ''),
    '"EventID":'..string.format('%d',code), '"RecordNumber":'..string.format('%.0f',record),
    '"StringInserts":'..strings(event.StringInserts)
  }, ',')
  if #json > 59500 then
    print('Range logging: event too large for syslog; original remains in Windows Event Log')
    return -1, 0, 0
  end
  return 2, timestamp, {range_json='{'..json..'}', range_host=host}
end
