# vvil_property

街の店のオーナーになれる FiveM リソースです。

[English](#english)

> **試験版です。** 計算と進行は模擬テストで確かめましたが、ゲーム内ではまだ十分に試していません。

## できること

- 店を買うと、毎日売上がたまる。3日分で止まるので、店へ受け取りに行く
- 1軒に持ち主は1人。評価額の1.5倍を払うと、ほかの人の物件を買収できる
- 買収されると、代金の9割と、たまっていた売上が元の持ち主に入る。いない間でも、次に入ったときに受け取れる
- 買われてから24時間は買収できない。買収で上がった評価額は、少しずつ元に戻る

## 必要なもの

- qbx_core
- ox_lib
- oxmysql

Qbox のサーバー向けです。QBCore と ESX には対応していません。画面の文言は日本語だけです。

## 入れ方

1. `vvil_property` フォルダを `resources` に入れます（フォルダ名は変えないでください）
2. `server.cfg` に、必要なものより後に `ensure vvil_property` を足します

## コマンド

| コマンド | できること |
| --- | --- |
| `/property` | 物件の一覧。選ぶと目的地が出る |

## 設定

物件の場所、値段、売上の割合、1人が持てる数は `config.lua` で変えられます。最初の10軒は、標準の給油所や店の場所です。

## ライセンス

MIT

---

## English

Buy shops around town, collect daily income, and take over properties owned by other players. Made for Qbox. The in-game text is Japanese only. Requires qbx_core, ox_lib, oxmysql. Put the `vvil_property` folder in `resources` and add `ensure vvil_property` after its dependencies. MIT licensed.
