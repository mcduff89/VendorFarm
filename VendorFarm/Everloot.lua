-- VendorFarm: drop rates measured on WoW Forever, read at runtime from Tnny's Mob Loot when it's
-- installed (its ForeverData.lua: Everloot contributors, everloot.app, CC BY-SA 4.0). Nothing is copied
-- into VendorFarm; each mob's Everloot kills are blended in like another player's synced kills.
local _, ns = ...

local parsed = {}
local coinBy = {}

-- Typical coin for a normal mob of this level, from the CMaNGOS data (median), for mobs
-- Everloot has drops for but the database doesn't know (Everloot doesn't record coin).
function ns.CoinForLevel(l)
  if not l then return 0 end
  l = math.floor(l + 0.5)
  if coinBy[l] then return coinBy[l] end
  local list = {}
  for _, m in ipairs(ns.Parse()) do
    if m.rank == 0 and m.map <= 1 and m.coin > 0 and m.minL <= l and m.maxL >= l then list[#list + 1] = m.coin end
  end
  table.sort(list)
  coinBy[l] = list[math.max(1, math.floor(#list / 2))] or 0
  return coinBy[l]
end

-- Typical item value per kill (median, vendor/AH prices) for a normal mob of this level.
local lootBy = {}
function ns.LootForLevel(l)
  if not l then return 0 end
  l = math.floor(l + 0.5)
  if lootBy[l] then return lootBy[l] end
  local list = {}
  for _, m in ipairs(ns.Parse()) do
    if m.rank == 0 and m.map <= 1 and m.minL <= l and m.maxL >= l then
      local v = m.rest or 0
      for _, it in ipairs(m.items) do v = v + it[2] * (ns.ItemValue(it[1])) end
      list[#list + 1] = v
    end
  end
  table.sort(list)
  lootBy[l] = list[math.max(1, math.floor(#list / 2))] or 0
  return lootBy[l]
end

function ns.EverlootAvailable()
  local F = _G.TnnysMobLoot_Forever
  return F and F.npc and true or false, F and F.asOf
end

-- { k = kills, c = coin, i = { [item] = drops } } for one mob, or nil.
function ns.EverlootRecord(id)
  if VendorFarmDB and VendorFarmDB.everloot == false then return end
  local F = _G.TnnysMobLoot_Forever
  local raw = F and F.npc and F.npc[id]
  if not raw then return end
  local r = parsed[id]
  if r == nil then
    r = false
    local list = type(raw) == "table" and raw[2] or raw
    local k, items = 0, {}
    for item, _, drops, kills in tostring(list or ""):gmatch("(%d+):([%d.]+):(%d+):(%d+)") do
      kills = tonumber(kills)
      if kills > k then k = kills end
      items[tonumber(item)] = tonumber(drops)
    end
    if k > 0 then
      local m = ns.IndexMobs and ns.IndexMobs()[id]
      local coin
      if m and not m.observedOnly then coin = m.coin
      else coin = ns.CoinForLevel(m and m.minL and (m.minL + m.maxL) / 2) end
      r = { k = k, c = (coin or 0) * k, i = items, sk = 0, s = {} }
    end
    parsed[id] = r
  end
  return r or nil
end
