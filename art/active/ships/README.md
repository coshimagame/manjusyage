# v0.9 採用機体（横・縦）

元の試遊採用記録とPNG原本は `kamahageta/2026-11-21-living-ships` の `ba7caa9`、`art/active/ships/README.md` を参照。今回の6枚は同コミットのPNGと同一バイト。造形寄せの未確定案や旧アトラスではない。

| 操縦士 | 横 | 縦 |
| --- | --- | --- |
| コルミィ | cormii_muu_v02_h.png | cormii_muu_v02_v.png |
| ジヨーザ | jiyoza_muu_v02_h.png | jiyoza_muu_v02_v.png |
| マフィオ | mafio_gold_black_v03_h.png | mafio_gold_black_v02.png |

`art_catalog.gd` の必須リソース。原本を変えず、透明な余白のみ元の指定範囲で切り出す。タイトル・選択・戦闘の見た目を変える作業では、3機の横・縦の実画面を確認すること。Godot実行: `--headless --script tests/test_adopted_pilot_hulls.gd`。
