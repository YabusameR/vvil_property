-- 物件オーナーのサーバー側。額も持ち主も、すべてここで決める(クライアントの申告は、物件の id と、見た額だけ)
local DAY = 86400
local PROPS, state, busy = {}, {}, {}   -- state[id] = { owner, name, value, valuedAt, collectedAt, boughtAt }
for _, p in ipairs(Config.Properties) do PROPS[p.id] = p end
local ready = false

MySQL.ready(function()
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS vvil_property (
        id VARCHAR(40) NOT NULL PRIMARY KEY, owner VARCHAR(50) NOT NULL, owner_name VARCHAR(100) NULL,
        base_price INT NOT NULL, value INT NOT NULL, valued_at INT UNSIGNED NOT NULL,
        collected_at INT UNSIGNED NOT NULL, bought_at INT UNSIGNED NOT NULL, INDEX (owner))]])
    -- 買収されたときなどに、持ち主がいなくても受け取れるように、いったんここへ入れる
    MySQL.query.await([[CREATE TABLE IF NOT EXISTS vvil_property_owed (
        id INT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY, citizenid VARCHAR(50) NOT NULL,
        amount INT NOT NULL, note VARCHAR(200) NULL, INDEX (citizenid))]])
    for _, r in ipairs(MySQL.query.await('SELECT * FROM vvil_property') or {}) do
        state[r.id] = { owner = r.owner, name = r.owner_name, value = r.value, valuedAt = r.valued_at, collectedAt = r.collected_at, boughtAt = r.bought_at }
    end
    ready = true
    for _, s in ipairs(GetPlayers()) do PayOwed(tonumber(s)) end
end)

local function me(src)
    local p = exports.qbx_core:GetPlayer(src)
    if not p then return end
    local c = p.PlayerData.charinfo or {}
    local name = ((c.firstname or '') .. ' ' .. (c.lastname or '')):gsub('^%s+', ''):gsub('%s+$', '')
    return p, p.PlayerData.citizenid, name
end

local function srcOf(cid)
    local p = exports.qbx_core:GetPlayerByCitizenId(cid)
    return p and p.PlayerData.source
end

local function notify(src, kind, text, ms)
    TriggerClientEvent('ox_lib:notify', src, { title = '物件', type = kind, description = text, duration = ms or 7000 })
end

-- 今の評価額: 買収で上がった分は、日ごとに下がる(元の値段より下にはならない)
local function valueOf(id, now)
    local s, base = state[id], PROPS[id].price
    if not s then return base end
    return math.max(base, math.floor(s.value * (1 - Config.DecayPerDay) ^ ((now - s.valuedAt) / DAY)))
end

local function incomeOf(id, now)
    local s, p = state[id], PROPS[id]
    if not s then return 0 end
    return math.floor(p.price * p.rate * math.min(Config.MaxDays, math.max(0, now - s.collectedAt) / DAY))
end

local function takeoverOf(id, now) return math.ceil(valueOf(id, now) * Config.TakeoverRatio) end

function PayOwed(src)
    local p, cid = me(src)
    if not p then return end
    for _, r in ipairs(MySQL.query.await('SELECT id, amount, note FROM vvil_property_owed WHERE citizenid = ?', { cid }) or {}) do
        -- 先に消してから払う(二重に払わない)
        if MySQL.update.await('DELETE FROM vvil_property_owed WHERE id = ?', { r.id }) == 1 then
            if p.Functions.AddMoney('bank', r.amount, 'vvil_property:sold') then
                notify(src, 'inform', r.note or ('$%d を受け取りました。'):format(r.amount), 15000)
            else
                MySQL.insert.await('INSERT INTO vvil_property_owed (citizenid, amount, note) VALUES (?, ?, ?)', { cid, r.amount, r.note })
            end
        end
    end
end

local function count(cid)
    local n = 0
    for _, s in pairs(state) do if s.owner == cid then n = n + 1 end end
    return n
end

local function near(src, id)
    return #(GetEntityCoords(GetPlayerPed(src)) - PROPS[id].coords) <= Config.Range + 3.0
end

lib.callback.register('vvil_property:list', function(src)
    local _, cid = me(src)
    if not cid or not ready then return end
    local now, out = os.time(), {}
    for _, p in ipairs(Config.Properties) do
        local s = state[p.id]
        out[#out + 1] = {
            id = p.id, owner = s and s.name or nil, mine = s ~= nil and s.owner == cid, base = p.price,
            daily = math.floor(p.price * p.rate), income = s and s.owner == cid and incomeOf(p.id, now) or nil,
            price = s and takeoverOf(p.id, now) or p.price,
            protect = s and math.max(0, s.boughtAt + Config.ProtectHours * 3600 - now) or 0,
        }
    end
    return out
end)

-- 同じ物件・同じ人の操作が重ならないようにして実行する
local function locked(src, id, fn)
    if not ready or type(id) ~= 'string' or not PROPS[id] then return false, 'その物件はありません。' end
    if busy[id] or busy[src] then return false, '手続き中です。少し待ってください。' end
    if not near(src, id) then return false, '物件の前で手続きしてください。' end
    busy[id], busy[src] = true, true
    local ok, a, b = pcall(fn)
    busy[id], busy[src] = nil, nil
    if not ok then print('[vvil_property] ' .. tostring(a)) return false, 'うまくいきませんでした。' end
    return a, b
end

-- 買う・買収する。seen は画面に出ていた額(それより高くなっていたら止める)
lib.callback.register('vvil_property:buy', function(src, id, seen)
    return locked(src, id, function()
        local p, cid, name = me(src)
        if not p then return false, 'キャラクターが読み込まれていません。' end
        local now, s, prop = os.time(), state[id], PROPS[id]
        if s and s.owner == cid then return false, 'もうあなたの物件です。' end
        if count(cid) >= Config.MaxOwned then return false, ('持てる物件は %d軒までです。'):format(Config.MaxOwned) end
        if s and now < s.boughtAt + Config.ProtectHours * 3600 then return false, '買われたばかりなので、まだ買収できません。' end
        local price = s and takeoverOf(id, now) or prop.price
        if price > (tonumber(seen) or 0) then return false, ('値段が $%d に変わっています。もう一度見てください。'):format(price) end
        if (p.PlayerData.money.bank or 0) < price then return false, ('銀行に $%d 必要です。'):format(price) end
        if not p.Functions.RemoveMoney('bank', price, 'vvil_property:buy') then return false, '支払いできませんでした。' end

        local queries = { { query = [[REPLACE INTO vvil_property (id, owner, owner_name, base_price, value, valued_at, collected_at, bought_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)]], values = { id, cid, name, prop.price, price, now, now, now } } }
        local old, pay = s and s.owner, 0
        if s then
            pay = math.floor(price * Config.SellerShare) + incomeOf(id, now)
            queries[2] = { query = 'INSERT INTO vvil_property_owed (citizenid, amount, note) VALUES (?, ?, ?)',
                values = { old, pay, ('%s が %s に買収されました。代金と、たまっていた売上で $%d が銀行に入りました。'):format(prop.label, name, pay) } }
        end
        local done, res = pcall(MySQL.transaction.await, queries)
        if not done or not res then
            p.Functions.AddMoney('bank', price, 'vvil_property:refund')
            return false, '記録できなかったので、代金を戻しました。'
        end
        state[id] = { owner = cid, name = name, value = price, valuedAt = now, collectedAt = now, boughtAt = now }
        if old then
            local os_ = srcOf(old)
            if os_ then PayOwed(os_) end
        end
        TriggerClientEvent('vvil_property:changed', -1)
        notify(-1, 'inform', s and ('%s が %s を $%d で買収しました！'):format(name, prop.label, price) or ('%s が %s のオーナーになりました。'):format(name, prop.label), 10000)
        return true, ('%s を買いました。1日に $%d の売上が入ります。'):format(prop.label, math.floor(prop.price * prop.rate))
    end)
end)

lib.callback.register('vvil_property:collect', function(src, id)
    return locked(src, id, function()
        local p, cid = me(src)
        local s, now = state[id], os.time()
        if not p or not s or s.owner ~= cid then return false, 'あなたの物件ではありません。' end
        local amount = incomeOf(id, now)
        if amount < 1 then return false, 'まだ売上がたまっていません。' end
        if MySQL.update.await('UPDATE vvil_property SET collected_at = ? WHERE id = ? AND owner = ?', { now, id, cid }) ~= 1 then return false, '受け取れませんでした。' end
        s.collectedAt = now
        p.Functions.AddMoney('bank', amount, 'vvil_property:income')
        return true, ('売上 $%d を銀行に入れました。'):format(amount)
    end)
end)

lib.callback.register('vvil_property:sell', function(src, id)
    return locked(src, id, function()
        local p, cid = me(src)
        local s, now = state[id], os.time()
        if not p or not s or s.owner ~= cid then return false, 'あなたの物件ではありません。' end
        local amount = math.floor(PROPS[id].price * Config.SellBack) + incomeOf(id, now)
        if MySQL.update.await('DELETE FROM vvil_property WHERE id = ? AND owner = ?', { id, cid }) ~= 1 then return false, '売れませんでした。' end
        state[id] = nil
        p.Functions.AddMoney('bank', amount, 'vvil_property:sellback')
        TriggerClientEvent('vvil_property:changed', -1)
        return true, ('%s を市に売り、たまっていた売上と合わせて $%d を受け取りました。'):format(PROPS[id].label, amount)
    end)
end)

AddEventHandler('QBCore:Server:PlayerLoaded', function(p)
    local src = p and p.PlayerData and p.PlayerData.source
    if src then SetTimeout(8000, function() if ready and GetPlayerPed(src) ~= 0 then PayOwed(src) end end) end
end)
