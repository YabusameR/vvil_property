-- 物件オーナーのクライアント側: 地図の印、店の前の [E]、/property の一覧
local blips, byId, info = {}, {}, {}
for _, p in ipairs(Config.Properties) do byId[p.id] = p end
local openOne

local function money(n)
    local s = tostring(math.floor(n)):reverse():gsub('(%d%d%d)', '%1,'):reverse():gsub('^,', '')
    return '$' .. s
end

local function refresh()
    local list = lib.callback.await('vvil_property:list', false)
    if not list then return end
    info = {}
    for _, i in ipairs(list) do
        info[i.id] = i
        local p = byId[i.id]
        if not blips[i.id] then
            local b = AddBlipForCoord(p.coords.x, p.coords.y, p.coords.z)
            SetBlipSprite(b, 374) SetBlipScale(b, 0.7) SetBlipAsShortRange(b, true)
            blips[i.id] = b
        end
        SetBlipColour(blips[i.id], i.mine and 2 or (i.owner and 1 or 0))   -- 自分=緑、他人=赤、空き=白
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName('物件: ' .. p.label)
        EndTextCommandSetBlipName(blips[i.id])
    end
    return list
end

local function result(ok, msg)
    lib.notify({ title = '物件', type = ok and 'success' or 'error', description = msg })
    refresh()
end

local function confirm(text)
    return lib.alertDialog({ header = '物件', content = text, centered = true, cancel = true, labels = { confirm = 'はい', cancel = 'やめる' } }) == 'confirm'
end

openOne = function(id)
    if not refresh() then return end
    local i, p = info[id], byId[id]
    local o = { { title = i.owner and ('オーナー: ' .. i.owner) or '空き物件', readOnly = true, icon = 'user',
        description = ('1日の売上 %s（%d日分までたまる）'):format(money(i.daily), Config.MaxDays) } }
    if i.mine then
        o[#o + 1] = { title = ('売上を受け取る（%s）'):format(money(i.income or 0)), icon = 'sack-dollar', disabled = (i.income or 0) < 1,
            onSelect = function() result(lib.callback.await('vvil_property:collect', false, id)) end }
        o[#o + 1] = { title = '市に売る', icon = 'right-from-bracket', description = ('%s で売り戻す'):format(money(i.base * Config.SellBack)),
            onSelect = function() if confirm(('%s を売りますか？'):format(p.label)) then result(lib.callback.await('vvil_property:sell', false, id)) end end }
        o[#o + 1] = { title = ('ほかの人が買収する額: %s'):format(money(i.price)), icon = 'triangle-exclamation', readOnly = true }
    else
        local h = math.ceil(i.protect / 3600)
        o[#o + 1] = { title = (i.owner and '買収する（%s）' or '買う（%s）'):format(money(i.price)), icon = i.owner and 'handshake-slash' or 'key',
            disabled = i.protect > 0, description = i.protect > 0 and ('買われたばかりです。あと約%d時間は買収できません'):format(h) or '銀行のお金で払います',
            onSelect = function()
                if confirm(('%s を %s で%sしますか？'):format(p.label, money(i.price), i.owner and '買収' or '購入')) then
                    result(lib.callback.await('vvil_property:buy', false, id, i.price))
                end
            end }
    end
    lib.registerContext({ id = 'vvil_property_one', title = p.label, options = o })
    lib.showContext('vvil_property_one')
end

RegisterCommand('property', function()
    local list = refresh()
    if not list then return end
    local o = {}
    for _, i in ipairs(list) do
        local p = byId[i.id]
        o[#o + 1] = { title = p.label, icon = i.mine and 'house-circle-check' or (i.owner and 'house-lock' or 'house'),
            description = ('%s / 1日 %s\n%s'):format(i.mine and 'あなたの物件' or (i.owner and ('オーナー %s・買収 %s'):format(i.owner, money(i.price)) or ('空き・' .. money(i.price))),
                money(i.daily), i.mine and ('たまった売上 ' .. money(i.income or 0)) or '選ぶと地図に目的地が出ます'),
            onSelect = function()
                SetNewWaypoint(p.coords.x, p.coords.y)
                lib.notify({ title = '物件', type = 'inform', description = p.label .. ' を目的地にしました。' })
            end }
    end
    lib.registerContext({ id = 'vvil_property_list', title = '物件の一覧', options = o })
    lib.showContext('vvil_property_list')
end, false)
TriggerEvent('chat:addSuggestion', '/property', '買える物件と、持ち主・売上の一覧')

for _, p in ipairs(Config.Properties) do
    local shown = false
    local function hide() if shown then shown = false lib.hideTextUI() end end
    lib.points.new({ coords = p.coords, distance = 15.0, onExit = hide, nearby = function(self)
        DrawMarker(29, p.coords.x, p.coords.y, p.coords.z + 0.3, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.6, 0.6, 0.6, 90, 200, 120, 160, false, true, 2, false, nil, nil, false)
        if self.currentDistance <= Config.Range and not cache.vehicle and not lib.getOpenContextMenu() then
            if not shown then shown = true lib.showTextUI('[E] ' .. p.label) end
            if IsControlJustReleased(0, 38) then hide() CreateThread(function() openOne(p.id) end) end
        else hide() end
    end })
end

RegisterNetEvent('vvil_property:changed', refresh)
RegisterNetEvent('QBCore:Client:OnPlayerLoaded', function() Wait(3000) refresh() end)
CreateThread(function() Wait(3000) if LocalPlayer.state.isLoggedIn then refresh() end end)
AddEventHandler('onResourceStop', function(r)
    if r == GetCurrentResourceName() then lib.hideTextUI() for _, b in pairs(blips) do RemoveBlip(b) end end
end)
