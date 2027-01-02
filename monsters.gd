extends RefCounted
## 完成図鑑。family が種族特効・防御・撃破／被弾カウントの単位。
## moves は敵1ターンの行動枠、attacks は攻撃枠。鈍足は通常の半分のターンに行動する。
## 木甲・鉄甲ワラジは経験値の指定がないため暫定0。
const MONSTERS := {
	"ずんだもち": {"hp": 5, "atk": 2, "def": 1, "xp": 2, "family": "zunda", "level": 1, "moves": 1, "attacks": 1},
	"ずんだもち中": {"hp": 8, "atk": 4, "def": 3, "xp": 3, "family": "zunda", "level": 2, "moves": 1, "attacks": 1},
	"ずんだもち大": {"hp": 100, "atk": 35, "def": 20, "xp": 500, "family": "zunda", "level": 3, "moves": 1, "attacks": 1},
	"ずんだもち超": {"hp": 400, "atk": 120, "def": 40, "xp": 1200, "family": "zunda", "level": 4, "moves": 1, "attacks": 1},
	"きなこもち": {"hp": 10, "atk": 3, "def": 2, "xp": 5, "family": "kinako", "level": 1, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "きなこ", "count": 6, "chance": 0.02}},
	"きなこもち中": {"hp": 23, "atk": 6, "def": 8, "xp": 50, "family": "kinako", "level": 2, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "きなこ", "count": 6, "chance": 0.02}},
	"きなこもち大": {"hp": 80, "atk": 20, "def": 23, "xp": 400, "family": "kinako", "level": 3, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "大きなきなこ", "count": 6, "chance": 0.02}},
	"きなこもち超": {"hp": 300, "atk": 30, "def": 50, "xp": 2000, "family": "kinako", "level": 4, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "大きなきなこ", "count": 6, "chance": 0.02}},
	"あんこもち": {"hp": 20, "atk": 12, "def": 7, "xp": 45, "family": "anko", "level": 1, "moves": 1, "attacks": 1},
	"あんこもち中": {"hp": 34, "atk": 18, "def": 15, "xp": 125, "family": "anko", "level": 2, "moves": 1, "attacks": 1},
	"あんこもち大": {"hp": 125, "atk": 47, "def": 25, "xp": 600, "family": "anko", "level": 3, "moves": 1, "attacks": 1},
	"あんこもち超": {"hp": 450, "atk": 150, "def": 60, "xp": 6000, "family": "anko", "level": 4, "moves": 1, "attacks": 1},
	"くさー": {"hp": 5, "atk": 7, "def": 0, "xp": 5, "family": "sprout", "level": 1, "moves": 1, "attacks": 1, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}},
	"くさくさ": {"hp": 40, "atk": 20, "def": 10, "xp": 200, "family": "sprout", "level": 2, "moves": 1, "attacks": 1, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}},
	"枯れクサー": {"hp": 111, "atk": 30, "def": 14, "xp": 250, "family": "sprout", "level": 3, "moves": 2, "attacks": 1, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}},
	"食虫くさー": {"hp": 500, "atk": 100, "def": 20, "xp": 4000, "family": "sprout", "level": 4, "moves": 2, "attacks": 2, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}},
	"うーきーさー": {"hp": 15, "atk": 9, "def": 4, "xp": 15, "family": "rabbit", "level": 1, "moves": 1, "attacks": 1},
	"うーさーきー": {"hp": 75, "atk": 21, "def": 14, "xp": 500, "family": "rabbit", "level": 2, "moves": 1, "attacks": 1},
	"ハージーキー": {"hp": 123, "atk": 33, "def": 23, "xp": 900, "family": "rabbit", "level": 3, "moves": 1, "attacks": 1, "reflect_shots": true},
	"フーセンニャン": {"hp": 400, "atk": 100, "def": 30, "xp": 3000, "family": "rabbit", "level": 4, "moves": 2, "attacks": 1, "reflect_shots": true},
	"パイナップルン": {"hp": 18, "atk": 5, "def": 6, "xp": 30, "family": "pine", "level": 1, "moves": 1, "attacks": 1, "thorns": [1, 4]},
	"ブルーパイナップルン": {"hp": 50, "atk": 30, "def": 30, "xp": 200, "family": "pine", "level": 2, "moves": 1, "attacks": 1, "thorns": [1, 3]},
	"枯れパイナップルン": {"hp": 60, "atk": 34, "def": 30, "xp": 500, "family": "pine", "level": 3, "moves": 1, "attacks": 1, "thorns": [3, 5]},
	"腐れパイナップルン": {"hp": 300, "atk": 80, "def": 50, "xp": 3000, "family": "pine", "level": 4, "moves": 1, "attacks": 1, "thorns": [1, 2]},
	"ローン": {"hp": 30, "atk": 10, "def": 5, "xp": 40, "family": "dragon", "level": 1, "moves": 1, "attacks": 1, "flank": true},
	"青ローン": {"hp": 40, "atk": 15, "def": 12, "xp": 80, "family": "dragon", "level": 2, "moves": 1, "attacks": 1, "flank": true},
	"黄ローン": {"hp": 100, "atk": 28, "def": 22, "xp": 1000, "family": "dragon", "level": 3, "moves": 2, "attacks": 1, "flank": true},
	"赤ローン": {"hp": 250, "atk": 71, "def": 33, "xp": 5000, "family": "dragon", "level": 4, "moves": 2, "attacks": 2, "flank": true},
	"スイルン": {"hp": 20, "atk": 6, "def": 0, "xp": 30, "family": "drop", "level": 1, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 1, "chance": 0.15, "slots": ["剣"]}},
	"パシャルン": {"hp": 80, "atk": 25, "def": 0, "xp": 450, "family": "drop", "level": 2, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 1, "chance": 0.15, "slots": ["剣", "盾"]}},
	"ドロルン": {"hp": 120, "atk": 40, "def": 0, "xp": 1002, "family": "drop", "level": 3, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 2, "chance": 0.05, "slots": ["剣", "盾"]}},
	"バチャルン": {"hp": 350, "atk": 69, "def": 2, "xp": 20000, "family": "drop", "level": 4, "moves": 2, "attacks": 1, "float": true, "rust": {"amount": 3, "chance": 0.1, "slots": ["剣", "盾"]}},
	"見習いまんじゅう兵の亡骸": {"hp": 25, "atk": 18, "def": 10, "xp": 80, "family": "soldier", "level": 1, "moves": 1, "attacks": 1},
	"まんじゅう兵の亡骸": {"hp": 100, "atk": 35, "def": 25, "xp": 400, "family": "soldier", "level": 2, "moves": 1, "attacks": 1},
	"上級まんじゅう兵の亡骸": {"hp": 250, "atk": 65, "def": 50, "xp": 8000, "family": "soldier", "level": 3, "moves": 12, "attacks": 1},
	"達人まんじゅう兵の亡骸": {"hp": 600, "atk": 160, "def": 60, "xp": 100000, "family": "soldier", "level": 4, "moves": 2, "attacks": 2},
	"やまー子分": {"hp": 25, "atk": 10, "def": 6, "xp": 100, "family": "yama", "level": 1, "moves": 1, "attacks": 1},
	"イエローやまー": {"hp": 33, "atk": 18, "def": 10, "xp": 200, "family": "yama", "level": 2, "moves": 1, "attacks": 1},
	"レッドやまー": {"hp": 60, "atk": 22, "def": 16, "xp": 400, "family": "yama", "level": 3, "moves": 1, "attacks": 1},
	"火山": {"hp": 250, "atk": 50, "def": 30, "xp": 1000, "family": "yama", "level": 4, "moves": 1, "attacks": 1, "smith": 3},
	"餅小魚": {"hp": 11, "atk": 5, "def": 0, "xp": 50, "family": "fish", "level": 1, "moves": 1, "attacks": 1, "swim": true, "prey": true},
	"餅魚": {"hp": 26, "atk": 40, "def": 9, "xp": 600, "family": "fish", "level": 2, "moves": 1, "attacks": 1, "swim": true},
	"餅青魚": {"hp": 30, "atk": 70, "def": 10, "xp": 1000, "family": "fish", "level": 3, "moves": 1, "attacks": 1, "swim": true},
	"餅ザメ": {"hp": 255, "atk": 120, "def": 20, "xp": 8000, "family": "fish", "level": 4, "moves": 2, "attacks": 1, "swim": true},
	"カイルン": {"hp": 125, "atk": 40, "def": 20, "xp": 500, "family": "shell", "level": 1, "moves": 1, "attacks": 1, "slow": true, "hunt": true},
	"オイルン": {"hp": 130, "atk": 50, "def": 30, "xp": 600, "family": "shell", "level": 2, "moves": 1, "attacks": 1, "slow": true, "hunt": true},
	"オウルン": {"hp": 200, "atk": 70, "def": 40, "xp": 2500, "family": "shell", "level": 3, "moves": 1, "attacks": 1, "slow": true, "hunt": true},
	"ハマルン": {"hp": 300, "atk": 300, "def": 50, "xp": 15000, "family": "shell", "level": 4, "moves": 1, "attacks": 1, "slow": true, "hunt": true},
	"マネキネコ": {"hp": 25, "atk": 9, "def": 12, "xp": 60, "family": "thief", "level": 1, "moves": 1, "attacks": 1, "steal": 200},
	"スーパーマネキネコ": {"hp": 50, "atk": 26, "def": 15, "xp": 200, "family": "thief", "level": 2, "moves": 1, "attacks": 1, "steal": 500},
	"ウルトラマネキネコ": {"hp": 130, "atk": 36, "def": 25, "xp": 1300, "family": "thief", "level": 3, "moves": 1, "attacks": 1, "steal": 1000},
	"レジェンダリーマネキネコ": {"hp": 350, "atk": 65, "def": 40, "xp": 8000, "family": "thief", "level": 4, "moves": 1, "attacks": 1, "steal": 2500},
	"青猫": {"hp": 40, "atk": 14, "def": 10, "xp": 80, "family": "cat", "level": 1, "moves": 2, "attacks": 1},
	"緑猫": {"hp": 80, "atk": 23, "def": 19, "xp": 200, "family": "cat", "level": 2, "moves": 2, "attacks": 1},
	"紫猫": {"hp": 130, "atk": 33, "def": 26, "xp": 900, "family": "cat", "level": 3, "moves": 2, "attacks": 1},
	"ずんだねこる": {"hp": 150, "atk": 30, "def": 30, "xp": 1500, "family": "cat", "level": 4, "moves": 2, "attacks": 2, "growth": true},
	"爆弾まんじゅう": {"hp": 20, "atk": 10, "def": 10, "xp": 50, "family": "bomb", "level": 1, "moves": 1, "attacks": 1, "blast": 1},
	"TNTまんじゅう": {"hp": 75, "atk": 17, "def": 15, "xp": 500, "family": "bomb", "level": 2, "moves": 1, "attacks": 1, "blast": 2},
	"ダイナマイトまんじゅう": {"hp": 180, "atk": 45, "def": 38, "xp": 7000, "family": "bomb", "level": 3, "moves": 1, "attacks": 1, "blast": 3},
	"地雷まんじゅう": {"hp": 400, "atk": 80, "def": 50, "xp": 30000, "family": "bomb", "level": 4, "moves": 1, "attacks": 1, "blast": 4},
	"フンスト": {"hp": 45, "atk": 20, "def": 10, "xp": 100, "family": "funst", "level": 1, "moves": 1, "attacks": 1, "shot_immune": true},
	"エンスト": {"hp": 70, "atk": 28, "def": 19, "xp": 300, "family": "funst", "level": 2, "moves": 1, "attacks": 1, "shot_immune": true},
	"カエスト": {"hp": 110, "atk": 36, "def": 24, "xp": 700, "family": "funst", "level": 3, "moves": 1, "attacks": 1, "shot_immune": true},
	"スリープキャット": {"hp": 100, "atk": 20, "def": 40, "xp": 300, "family": "sleep_cat", "level": 1, "moves": 1, "attacks": 1, "sleep": 5},
	"スイミンキャット": {"hp": 140, "atk": 35, "def": 22, "xp": 2000, "family": "sleep_cat", "level": 2, "moves": 1, "attacks": 1, "sleep": 5},
	"スネーク": {"hp": 30, "atk": 15, "def": 15, "xp": 120, "family": "snake", "level": 1, "moves": 1, "attacks": 1},
	"スーパースネーク": {"hp": 45, "atk": 25, "def": 20, "xp": 200, "family": "snake", "level": 2, "moves": 1, "attacks": 1},
	"ハイパースネーク": {"hp": 160, "atk": 45, "def": 35, "xp": 4000, "family": "snake", "level": 3, "moves": 1, "attacks": 1},
	"ドリンク": {"hp": 20, "atk": 5, "def": 7, "xp": 80, "family": "drink", "level": 1, "moves": 1, "attacks": 1, "heal": 20, "heal_area": "near"},
	"ブラウンドリンク": {"hp": 30, "atk": 10, "def": 10, "xp": 120, "family": "drink", "level": 2, "moves": 1, "attacks": 1, "heal": 60, "heal_area": "near"},
	"グリーンドリンク": {"hp": 35, "atk": 15, "def": 20, "xp": 500, "family": "drink", "level": 3, "moves": 1, "attacks": 1, "heal": 80, "heal_area": "room"},
	"ストーン": {"hp": 36, "atk": 17, "def": 17, "xp": 100, "family": "stone", "level": 1, "moves": 1, "attacks": 1},
	"ロック": {"hp": 50, "atk": 25, "def": 25, "xp": 200, "family": "stone", "level": 2, "moves": 1, "attacks": 1},
	"アイアン": {"hp": 160, "atk": 60, "def": 36, "xp": 2900, "family": "stone", "level": 3, "moves": 1, "attacks": 1},
	"ダイヤ": {"hp": 200, "atk": 70, "def": 40, "xp": 4000, "family": "stone", "level": 4, "moves": 1, "attacks": 1},
	"モグルン": {"hp": 40, "atk": 17, "def": 10, "xp": 100, "family": "mogu", "level": 1, "moves": 1, "attacks": 1, "burrow": "9d6744"},
	"モグラン": {"hp": 107, "atk": 31, "def": 19, "xp": 300, "family": "mogu", "level": 2, "moves": 1, "attacks": 1, "burrow": "9d6744"},
	"セン": {"hp": 10, "atk": 60, "def": 60, "xp": 1000, "family": "stick", "level": 1, "moves": 1, "attacks": 1},
	"ボウ": {"hp": 10, "atk": 100, "def": 100, "xp": 2000, "family": "stick", "level": 2, "moves": 1, "attacks": 1},
	"スティック": {"hp": 10, "atk": 200, "def": 200, "xp": 3000, "family": "stick", "level": 3, "moves": 1, "attacks": 1},
	"レインボーまんじゅう": {"hp": 150, "atk": 40, "def": 30, "xp": 1600, "family": "aurora", "level": 1, "moves": 2, "attacks": 1},
	"ライトニングまんじゅう": {"hp": 150, "atk": 55, "def": 36, "xp": 3000, "family": "aurora", "level": 2, "moves": 2, "attacks": 1},
	"スパークダルマ": {"hp": 120, "atk": 20, "def": 28, "xp": 1500, "family": "daruma", "level": 1, "moves": 1, "attacks": 1, "pierce_shield": true},
	"ファイアーダルマ": {"hp": 150, "atk": 30, "def": 32, "xp": 3000, "family": "daruma", "level": 2, "moves": 1, "attacks": 1, "pierce_shield": true},
	"木甲ワラジ": {"hp": 50, "atk": 10, "def": 49, "xp": 0, "family": "waraji", "level": 1, "moves": 1, "attacks": 1, "flammable": true},
	"鉄甲ワラジ": {"hp": 80, "atk": 12, "def": 60, "xp": 0, "family": "waraji", "level": 2, "moves": 1, "attacks": 1, "flammable": true},
	"静電気": {"hp": 120, "atk": 30, "def": 25, "xp": 800, "family": "electric", "level": 1, "moves": 1, "attacks": 1},
	"電気": {"hp": 150, "atk": 45, "def": 25, "xp": 4500, "family": "electric", "level": 2, "moves": 1, "attacks": 1},
}

## HP・攻撃力・防御力のいずれかが未指定。固有能力を保管し、出現候補には含めない。
const PENDING := {
	"ファイスト": {"family": "funst", "level": 4, "moves": 1, "attacks": 1, "shot_immune": true},
	"バクスイキャット": {"family": "sleep_cat", "level": 3, "moves": 1, "attacks": 1, "sleep": 6},
	"エンミンキャット": {"family": "sleep_cat", "level": 4, "moves": 1, "attacks": 1, "sleep": 7},
	"ウルトラスネーク": {"family": "snake", "level": 4, "moves": 1, "attacks": 1},
	"ヒールドリンク": {"family": "drink", "level": 4, "moves": 1, "attacks": 1, "heal": -1, "heal_area": "floor"},
	"ホルルン": {"family": "mogu", "level": 3, "moves": 1, "attacks": 1, "burrow": "b84432"},
	"ホリルン": {"family": "mogu", "level": 4, "moves": 1, "attacks": 1, "burrow": "382a3b"},
	"スティッカー": {"family": "stick", "level": 4, "moves": 1, "attacks": 1},
	"ギャラクシーまんじゅう": {"family": "aurora", "level": 3, "moves": 2, "attacks": 2},
	"コズミックまんじゅう": {"family": "aurora", "level": 4, "moves": 2, "attacks": 2},
	"サンダーダルマ": {"family": "daruma", "level": 3, "moves": 1, "attacks": 1, "pierce_shield": true},
	"エナジーダルマ": {"family": "daruma", "level": 4, "moves": 1, "attacks": 1, "pierce_shield": true},
	"ダイヤワラジ": {"family": "waraji", "level": 3, "moves": 1, "attacks": 1},
	"岩盤ワラジ": {"family": "waraji", "level": 4, "moves": 1, "attacks": 1},
	"エレキ": {"family": "electric", "level": 3, "moves": 1, "attacks": 1},
	"サンダー": {"family": "electric", "level": 4, "moves": 1, "attacks": 1},
}

const CAVE := "まんじゅうの洞窟"
const CASTLE := "根性の城"

## 指定のない51F以降は従来の候補に、性能が確定した深層の種を追加する。
const DEEP_TABLE := [
	[60, ["ずんだもち超","きなこもち大","あんこもち大","きなこもち超","食虫くさー","フーセンニャン","セン","オウルン","火山",
		"赤ローン","バチャルン","上級まんじゅう兵の亡骸","餅ザメ","レジェンダリーマネキネコ","ダイナマイトまんじゅう"]],
	[2147483647, ["ずんだもち超","きなこもち超","あんこもち超","食虫くさー","腐れパイナップルン","フーセンニャン","ハージーキー","火山","オウルン","紫猫",
		"達人まんじゅう兵の亡骸","ハマルン","地雷まんじゅう"]],
]

static func family_of(kind: String) -> String:
	if kind == "まんじゅうキング": return "king"
	return MONSTERS.get(kind, PENDING.get(kind, {})).get("family", "")

const TABLE := [
	["ずんだもち", "ずんだもち中", "きなこもち", "くさー"], # 1F
	["ずんだもち", "ずんだもち中", "きなこもち", "くさー", "うーきーさー"], # 2F
	["ずんだもち中", "きなこもち", "くさー", "うーきーさー", "あんこもち", "スイルン", "パイナップルン"], # 3F
	["きなこもち中", "あんこもち", "スイルン", "マネキネコ", "やまー子分", "パイナップルン"], # 4F
	["きなこもち中", "あんこもち", "スイルン", "マネキネコ", "やまー子分", "パイナップルン", "イエローやまー", "見習いまんじゅう兵の亡骸"], # 5F
	["あんこもち中", "スイルン", "マネキネコ", "やまー子分", "パイナップルン", "イエローやまー", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "セン"], # 6F
	["あんこもち中", "やまー子分", "イエローやまー", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "ローン", "セン"], # 7F
	["あんこもち中", "イエローやまー", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "ローン", "青ローン", "ブラウンドリンク", "セン"], # 8F
	["イエローやまー", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "ブラウンドリンク", "ローン", "青ローン", "セン"], # 9F
	["見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ブラウンドリンク", "青ローン", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン"], # 10F
	["青ローン", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン", "ストーン", "ロック", "レッドやまー"], # 11F
	["スーパーマネキネコ", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン", "ストーン", "ロック", "レッドやまー", "うーさーきー"], # 12F
	["スーパーマネキネコ", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン", "ストーン", "ロック", "レッドやまー", "うーさーきー"], # 13F
	["スーパーマネキネコ", "青猫", "フンスト", "くさくさ", "ロック", "レッドやまー", "うーさーきー"], # 14F
	["スーパーマネキネコ", "青猫", "フンスト", "くさくさ", "ロック", "レッドやまー", "うーさーきー", "火山"], # 15F
	["緑猫", "スーパースネーク", "エンスト", "まんじゅう兵の亡骸", "レッドやまー", "うーさーきー", "火山", "ブルーパイナップルン", "スリープキャット"], # 16F
	["緑猫", "スーパースネーク", "エンスト", "まんじゅう兵の亡骸", "レッドやまー", "うーさーきー", "火山", "ブルーパイナップルン", "スリープキャット"], # 17F
	["緑猫", "スーパースネーク", "エンスト", "まんじゅう兵の亡骸", "レッドやまー", "火山", "ブルーパイナップルン", "スリープキャット", "餅小魚", "カイルン"], # 18F
	["緑猫", "スーパースネーク", "エンスト", "まんじゅう兵の亡骸", "レッドやまー", "火山", "ブルーパイナップルン", "スリープキャット", "餅小魚", "カイルン"], # 19F
	["まんじゅう兵の亡骸", "緑猫", "スーパースネーク", "カイルン", "ずんだもち大", "きなこもち大", "パシャルン", "オウルン"], # 20F
	["まんじゅう兵の亡骸", "緑猫", "スーパースネーク", "カイルン", "ずんだもち大", "きなこもち大", "パシャルン", "オウルン", "枯れクサー"], # 21F
	["まんじゅう兵の亡骸", "ずんだもち大", "きなこもち大", "パシャルン", "オウルン", "枯れクサー"], # 22F
	["まんじゅう兵の亡骸", "ずんだもち大", "きなこもち大", "パシャルン", "オウルン", "枯れクサー", "餅魚", "あんこもち大"], # 23F
	["まんじゅう兵の亡骸", "ずんだもち大", "きなこもち大", "枯れクサー", "餅魚", "あんこもち大", "スリープキャット", "モグラン"], # 24F
	["まんじゅう兵の亡骸", "ずんだもち大", "きなこもち大", "枯れクサー", "あんこもち大", "TNTまんじゅう", "カエスト", "モグラン"], # 25F
	["枯れクサー", "TNTまんじゅう", "カエスト", "スリープキャット", "火山", "枯れパイナップルン", "紫猫", "セン", "モグラン"], # 26F
	["TNTまんじゅう", "カエスト", "火山", "枯れパイナップルン", "紫猫", "セン", "モグラン", "黄ローン"], # 27F
	["セン", "紫猫", "黄ローン", "ハージーキー", "オウルン", "ウルトラマネキネコ", "木甲ワラジ"], # 28F
	["セン", "紫猫", "黄ローン", "ハージーキー", "オウルン", "ウルトラマネキネコ", "木甲ワラジ"], # 29F
	["ボウ", "紫猫", "ウルトラマネキネコ", "レインボーまんじゅう", "グリーンドリンク", "スパークダルマ", "木甲ワラジ", "鉄甲ワラジ", "カエスト", "ドロルン", "静電気"], # 30F
	["ボウ", "紫猫", "ウルトラマネキネコ", "レインボーまんじゅう", "グリーンドリンク", "スパークダルマ", "鉄甲ワラジ", "カエスト", "ドロルン", "静電気"], # 31F
	["ボウ", "レインボーまんじゅう", "スパークダルマ", "鉄甲ワラジ", "カエスト", "オウルン", "静電気"], # 32F
	["ボウ", "レインボーまんじゅう", "スパークダルマ", "鉄甲ワラジ", "カエスト", "オウルン", "静電気"], # 33F
	["ボウ", "レインボーまんじゅう", "グリーンドリンク", "スパークダルマ", "鉄甲ワラジ", "カエスト", "ドロルン"], # 34F
	["ボウ", "レインボーまんじゅう", "グリーンドリンク", "スパークダルマ", "鉄甲ワラジ", "カエスト", "ドロルン"], # 35F
	["ボウ", "レインボーまんじゅう", "グリーンドリンク", "スパークダルマ", "鉄甲ワラジ", "カエスト", "ドロルン", "オイルン"], # 36F
	["スティック", "ライトニングまんじゅう", "アイアン", "ダイヤ", "スイミンキャット", "火山", "ずんだねこる"], # 37F
	["スティック", "ライトニングまんじゅう", "アイアン", "ダイヤ", "スイミンキャット", "火山", "ずんだねこる"], # 38F
	["スティック", "ライトニングまんじゅう", "アイアン", "スイミンキャット", "ずんだねこる"], # 39F
	["スティック", "ライトニングまんじゅう", "スイミンキャット", "ずんだねこる", "ドロルン"], # 40F
	["スティック", "火山", "鉄甲ワラジ", "スイミンキャット", "きなこもち大", "カエスト"], # 41F
	["スティック", "火山", "鉄甲ワラジ", "スイミンキャット", "きなこもち大", "カエスト"], # 42F
	["スティック", "スイミンキャット", "グリーンドリンク", "餅青魚", "オイルン", "ドロルン"], # 43F
	["スティック", "スイミンキャット", "餅青魚", "オイルン", "ドロルン"], # 44F
	["スティック", "スイミンキャット", "餅青魚", "オイルン", "ドロルン", "ハイパースネーク"], # 45F
	["スティック", "レインボーまんじゅう", "スパークダルマ", "ファイアーダルマ", "ハイパースネーク", "ずんだねこる"], # 46F
	["スティック", "レインボーまんじゅう", "スパークダルマ", "ファイアーダルマ", "ハイパースネーク", "ずんだねこる"], # 47F
	["スティック", "レインボーまんじゅう", "ファイアーダルマ", "ずんだねこる", "電気"], # 48F
	["スティック", "レインボーまんじゅう", "ファイアーダルマ", "ずんだねこる", "電気"], # 49F
	["スティック", "アイアン", "ファイアーダルマ", "レインボーまんじゅう", "電気"], # 50F
]

## 11F以降の表が確定するまでは通常ダンジョンの同階層を使う。
const CASTLE_TABLE := [
	["ずんだもち", "ずんだもち中", "きなこもち", "くさー", "うーきーさー"], # 1F
	["ずんだもち中", "きなこもち", "くさー", "うーきーさー", "パイナップルン", "スイルン"], # 2F
	["きなこもち中", "あんこもち", "パイナップルン", "スイルン", "ローン", "やまー子分", "爆弾まんじゅう"], # 3F
	["きなこもち中", "あんこもち", "スイルン", "ローン", "やまー子分", "マネキネコ", "爆弾まんじゅう"], # 4F
	["ローン", "やまー子分", "マネキネコ", "爆弾まんじゅう", "見習いまんじゅう兵の亡骸", "餅小魚", "イエローやまー", "青ローン"], # 5F
	["セン", "爆弾まんじゅう", "餅小魚", "見習いまんじゅう兵の亡骸", "青ローン", "イエローやまー", "スネーク"], # 6F
	["セン", "爆弾まんじゅう", "餅小魚", "青ローン", "イエローやまー", "スネーク", "青猫"], # 7F
	["セン", "餅小魚", "青猫", "ストーン", "木甲ワラジ"], # 8F
	["セン", "餅小魚", "青猫", "ストーン", "木甲ワラジ"], # 9F
	["セン", "餅小魚", "フンスト", "木甲ワラジ", "モグルン", "スーパーマネキネコ"], # 10F
]

static func canonical(name: String) -> String:
	return name.replace("―","ー").replace("—","ー").replace("枯れくさー","枯れクサー")

static func roster(floor_number: int, dungeon_id := CAVE, excluded_family := "") -> Array:
	var f := maxi(1,floor_number)
	var pool: Array = []
	if dungeon_id == CASTLE and f <= CASTLE_TABLE.size():
		pool = CASTLE_TABLE[f-1]
	elif f <= TABLE.size():
		pool = TABLE[f-1]
	else:
		for band in DEEP_TABLE:
			if f <= band[0]:
				pool = band[1]
				break
	var names := []
	for kind in pool:
		if MONSTERS.has(kind) and family_of(kind) != excluded_family: names.append(kind)
	return names
