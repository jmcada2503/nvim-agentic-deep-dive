local M = {}

local MAX_SLUG = 40
local SUFFIX_LEN = 4
local ALPHABET = 'abcdefghijklmnopqrstuvwxyz'

---@param rand fun(): number returns a float in [0, 1)
---@return string
local function suffix(rand)
  local out = {}
  for i = 1, SUFFIX_LEN do
    local n = math.floor(rand() * #ALPHABET) + 1
    out[i] = ALPHABET:sub(n, n)
  end
  return table.concat(out)
end

--- A Deep dive id: a slug of the Feature description plus a short random suffix.
---@param description string
---@param rand? fun(): number
---@return string
function M.dive_id(description, rand)
  rand = rand or math.random
  local slug = description:lower():gsub('[^%w]+', '-'):gsub('^%-+', ''):gsub('%-+$', '')
  slug = slug:sub(1, MAX_SLUG):gsub('%-+$', '')
  if slug == '' then
    slug = 'dive'
  end
  return slug .. '-' .. suffix(rand)
end

return M
