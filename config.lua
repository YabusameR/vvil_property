Config = {}
-- 1人が持てる数 / 売上がたまる上限(日) / 買われてから買収できるようになるまで(時間)
Config.MaxOwned = 5
Config.MaxDays = 3
Config.ProtectHours = 24
-- 買収の額 = 今の評価額 × TakeoverRatio。払った額の SellerShare が元の持ち主に入る(残りは消える)
Config.TakeoverRatio = 1.5
Config.SellerShare = 0.9
-- 買収で上がった評価額は、1日にこの割合ずつ下がり、元の値段まで戻る
Config.DecayPerDay = 0.10
-- 市に売り戻すときの額(元の値段に対する割合)
Config.SellBack = 0.9
Config.Range = 3.0
-- price: 元の値段($) / rate: 1日の売上(値段に対する割合) / 座標は、給油所・店・洗車場の設定にあるもの
Config.Properties = {
    { id = 'wash_innocence', label = 'イノセンス通りの洗車場',     price = 30000,  rate = 0.050, coords = vec3(25.29, -1391.96, 29.33) },
    { id = 'gas_grove',      label = 'グローブ通りのガソリンスタンド', price = 40000,  rate = 0.048, coords = vec3(-71.28, -1761.16, 29.48) },
    { id = 'liquor_sandy',   label = 'サンディ海岸の酒屋',         price = 50000,  rate = 0.046, coords = vec3(1392.562, 3604.684, 34.980) },
    { id = 'store_paleto',   label = 'パレト湾のコンビニ',         price = 65000,  rate = 0.044, coords = vec3(1728.66, 6414.16, 35.03) },
    { id = 'gas_strawberry', label = 'ストロベリーのガソリンスタンド', price = 85000,  rate = 0.042, coords = vec3(264.74, -1260.98, 29.18) },
    { id = 'wash_seoul',     label = 'リトルソウルの洗車場',       price = 110000, rate = 0.040, coords = vec3(-699.62, -932.7, 19.01) },
    { id = 'gas_mirror',     label = 'ミラーパークのガソリンスタンド', price = 150000, rate = 0.038, coords = vec3(1181.27, -329.57, 69.18) },
    { id = 'store_vinewood', label = 'バインウッドのコンビニ',     price = 220000, rate = 0.036, coords = vec3(373.55, 325.56, 103.56) },
    { id = 'cloth_burton',   label = 'バートンの洋服店',           price = 330000, rate = 0.033, coords = vec3(-168.73, -301.41, 39.73) },
    { id = 'cloth_rockford', label = 'ロックフォードの高級洋服店', price = 500000, rate = 0.030, coords = vec3(-705.5, -149.22, 37.42) },
}
