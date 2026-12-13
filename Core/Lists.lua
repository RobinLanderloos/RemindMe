-- Search over pick-list items (ADR 0009). Pure Lua.
--   items = { { value, label, detail } }: the query matches label or detail.
local addonName, ns = ...

local Lists = {}
ns.Lists = Lists

-- Matching items in order, at most `limit`, and how many matched in all.
function Lists.Filter(items, query, limit)
  query = (type(query) == "string" and query or ""):lower():match("^%s*(.-)%s*$")
  local found, total = {}, 0
  for _, item in ipairs(items or {}) do
    local hit = query == ""
      or (item.label or ""):lower():find(query, 1, true)
      or (item.detail or ""):lower():find(query, 1, true)
    if hit then
      total = total + 1
      if not limit or #found < limit then found[#found + 1] = item end
    end
  end
  return found, total
end
