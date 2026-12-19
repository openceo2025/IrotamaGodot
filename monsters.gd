extends RefCounted
## 完成図鑑。family が種族特効・防御・撃破／被弾カウントの単位。
## moves は敵1ターンの行動枠、attacks は攻撃枠。鈍足は通常の半分のターンに行動する。
const MONSTERS := {
	"ずんだもち": {"hp": 5, "atk": 2, "def": 1, "xp": 2, "family": "zunda", "level": 1, "moves": 1, "attacks": 1, "shape": "zunda",
		"pal": {}},
	"ずんだもち中": {"hp": 8, "atk": 4, "def": 3, "xp": 3, "family": "zunda", "level": 2, "moves": 1, "attacks": 1, "shape": "zunda",
		"pal": {"g": "8acb45", "h": "c4e97c", "m": "5f9a37", "l": "34603a"}},
	"ずんだもち大": {"hp": 100, "atk": 35, "def": 20, "xp": 500, "family": "zunda", "level": 3, "moves": 1, "attacks": 1, "shape": "zunda",
		"pal": {"g": "5aa83e", "h": "9bd66a", "m": "3d7a30", "l": "24452a", "u": "ffd55e"}},
	"ずんだもち超": {"hp": 400, "atk": 120, "def": 40, "xp": 1200, "family": "zunda", "level": 4, "moves": 1, "attacks": 1, "shape": "zunda",
		"pal": {"g": "3e8f5e", "h": "7fc99a", "m": "2b6a47", "l": "193b2c", "r": "ff6d8a"}},
	"きなこもち": {"hp": 10, "atk": 3, "def": 2, "xp": 5, "family": "kinako", "level": 1, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "きなこ", "count": 6, "chance": 0.02}, "shape": "mochi",
		"pal": {"m": "ebcb87", "h": "fbe7b5", "s": "bd9354", "x": "c08a3e"}},
	"きなこもち中": {"hp": 23, "atk": 6, "def": 8, "xp": 50, "family": "kinako", "level": 2, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "きなこ", "count": 6, "chance": 0.02}, "shape": "mochi",
		"pal": {"m": "e0b468", "h": "f4d798", "s": "a7783c", "x": "8f5f2a"}},
	"きなこもち大": {"hp": 80, "atk": 20, "def": 23, "xp": 400, "family": "kinako", "level": 3, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "大きなきなこ", "count": 6, "chance": 0.02}, "shape": "mochi",
		"pal": {"m": "d29a4c", "h": "eec07f", "s": "93622c", "x": "6e441e"}},
	"きなこもち超": {"hp": 300, "atk": 30, "def": 50, "xp": 2000, "family": "kinako", "level": 4, "moves": 1, "attacks": 1, "powder": true, "loot": {"kind": "大きなきなこ", "count": 6, "chance": 0.02}, "shape": "mochi",
		"pal": {"m": "c27f39", "h": "e3a868", "s": "7b4b20", "x": "fff0c0"}},
	"あんこもち": {"hp": 20, "atk": 12, "def": 7, "xp": 45, "family": "anko", "level": 1, "moves": 1, "attacks": 1, "shape": "mochi",
		"pal": {"m": "7a4a6b", "h": "a7769a", "s": "4f2b47", "x": "f3e3ea", "r": "e36f8c"}},
	"あんこもち中": {"hp": 34, "atk": 18, "def": 15, "xp": 125, "family": "anko", "level": 2, "moves": 1, "attacks": 1, "shape": "mochi",
		"pal": {"m": "6a3557", "h": "985d86", "s": "421c3a", "x": "ffd36e", "r": "e36f8c"}},
	"あんこもち大": {"hp": 125, "atk": 47, "def": 25, "xp": 600, "family": "anko", "level": 3, "moves": 1, "attacks": 1, "shape": "mochi",
		"pal": {"m": "57264a", "h": "854a76", "s": "33122c", "x": "ff9a5c", "r": "ff5c7a"}},
	"あんこもち超": {"hp": 450, "atk": 150, "def": 60, "xp": 6000, "family": "anko", "level": 4, "moves": 1, "attacks": 1, "shape": "mochi",
		"pal": {"m": "3f1937", "h": "6e3a62", "s": "220a1e", "x": "ff5252", "r": "ff5c7a"}},
	"くさー": {"hp": 5, "atk": 7, "def": 0, "xp": 5, "family": "sprout", "level": 1, "moves": 1, "attacks": 1, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}, "shape": "sprout",
		"pal": {"m": "7fc444", "h": "c3ec7d", "s": "4c8a36", "x": "fbf6e4", "y": "d8c9a8"}},
	"くさくさ": {"hp": 40, "atk": 20, "def": 10, "xp": 200, "family": "sprout", "level": 2, "moves": 1, "attacks": 1, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}, "shape": "sprout",
		"pal": {"m": "4fa548", "h": "93d877", "s": "2d6a33", "x": "eef4d8", "y": "b9c79a"}},
	"枯れクサー": {"hp": 111, "atk": 30, "def": 14, "xp": 250, "family": "sprout", "level": 3, "moves": 2, "attacks": 1, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}, "shape": "sprout",
		"pal": {"m": "b99a52", "h": "dcc485", "s": "7d6236", "x": "efe2c2", "y": "a8916a"}},
	"食虫くさー": {"hp": 500, "atk": 100, "def": 20, "xp": 4000, "family": "sprout", "level": 4, "moves": 2, "attacks": 2, "loot": {"kind": "くさ", "count": 6, "chance": 0.05}, "shape": "sprout",
		"pal": {"m": "c0405a", "h": "ef7d8d", "s": "7c2340", "x": "f7f0d6", "y": "6ba04a"}},
	"うーきーさー": {"hp": 15, "atk": 9, "def": 4, "xp": 15, "family": "rabbit", "level": 1, "moves": 1, "attacks": 1, "shape": "rabbit",
		"pal": {"m": "f3e6ef", "h": "ffffff", "s": "c6a9bf", "x": "ff9aae", "r": "ff9aae"}},
	"うーさーきー": {"hp": 75, "atk": 30, "def": 17, "xp": 500, "family": "rabbit", "level": 2, "moves": 1, "attacks": 1, "shape": "rabbit",
		"pal": {"m": "c9b2e6", "h": "e7dbf7", "s": "8f73b4", "x": "6e4e98", "r": "ff8fb2"}},
	"ハージーキー": {"hp": 200, "atk": 80, "def": 10, "xp": 1500, "family": "rabbit", "level": 3, "moves": 1, "attacks": 1, "reflect_shots": true, "shape": "rabbit",
		"pal": {"m": "8c6f58", "h": "b8987c", "s": "5a4334", "x": "f2d27a", "r": "f08a74"}},
	"フーセンニャン": {"hp": 400, "atk": 100, "def": 30, "xp": 3000, "family": "rabbit", "level": 4, "moves": 2, "attacks": 1, "reflect_shots": true, "shape": "balloon",
		"pal": {"m": "ff8fb0", "h": "ffc6d6", "s": "d0587e", "x": "f4f0e6", "y": "ffe36e"}},
	"パイナップルン": {"hp": 18, "atk": 5, "def": 6, "xp": 30, "family": "pine", "level": 1, "moves": 1, "attacks": 1, "thorns": [1,4], "shape": "pine",
		"pal": {"m": "f2c444", "h": "ffe58a", "s": "c28a2a", "x": "a3652a", "y": "69b84a"}},
	"ブルーパイナップルン": {"hp": 50, "atk": 30, "def": 30, "xp": 200, "family": "pine", "level": 2, "moves": 1, "attacks": 1, "thorns": [1,3], "shape": "pine",
		"pal": {"m": "53aee6", "h": "a1d7f6", "s": "3876ae", "x": "244e83", "y": "94d28c"}},
	"枯れパイナップルン": {"hp": 60, "atk": 34, "def": 30, "xp": 500, "family": "pine", "level": 3, "moves": 1, "attacks": 1, "thorns": [3,5], "shape": "pine",
		"pal": {"m": "c59a5e", "h": "edd08c", "s": "8a6337", "x": "694629", "y": "94955b"}},
	"ローン": {"hp": 30, "atk": 10, "def": 5, "xp": 40, "family": "dragon", "level": 1, "moves": 1, "attacks": 1, "flank": true, "shape": "dragon",
		"pal": {"m": "e9915c", "h": "ffc08a", "s": "b05a3c", "x": "ffe6b0", "y": "fff3d2"}},
	"青ローン": {"hp": 40, "atk": 15, "def": 12, "xp": 80, "family": "dragon", "level": 2, "moves": 1, "attacks": 1, "flank": true, "shape": "dragon",
		"pal": {"m": "5e96d8", "h": "9cc5f2", "s": "37609e", "x": "d6ecff", "y": "fff3d2"}},
	"スイルン": {"hp": 20, "atk": 6, "def": 0, "xp": 30, "family": "drop", "level": 1, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 1, "chance": 0.25, "slots": ["剣"]}, "shape": "drop",
		"pal": {"m": "6fc6e8", "h": "c3efff", "s": "3e8fba", "x": "245d86"}},
	"パシャルン": {"hp": 80, "atk": 25, "def": 0, "xp": 450, "family": "drop", "level": 2, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 1, "chance": 0.25, "slots": ["剣", "盾"]}, "shape": "drop",
		"pal": {"m": "7cb4f1", "h": "c5daff", "s": "4c73b7", "x": "304889"}},
	"見習いまんじゅう兵の亡骸": {"hp": 25, "atk": 18, "def": 10, "xp": 80, "family": "soldier", "level": 1, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "c9b7a2", "h": "e6d8c5", "s": "8f7b68", "x": "6d7c8c", "y": "d94f4f", "e": "7de0ff"}},
	"まんじゅう兵の亡骸": {"hp": 100, "atk": 35, "def": 25, "xp": 400, "family": "soldier", "level": 2, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "a69988", "h": "d1c9b4", "s": "756c72", "x": "535764", "y": "bf6054", "e": "78e8c7"}},
	"やまー子分": {"hp": 25, "atk": 10, "def": 6, "xp": 100, "family": "yama", "level": 1, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "8aa56b", "h": "b6cc90", "s": "5e7748", "x": "3c2a2a", "y": "f4f4f4"}},
	"イエローやまー": {"hp": 33, "atk": 18, "def": 10, "xp": 200, "family": "yama", "level": 2, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "d9b84a", "h": "f3dc84", "s": "a2842c", "x": "3c2a2a", "y": "fffbe6"}},
	"レッドやまー": {"hp": 60, "atk": 22, "def": 16, "xp": 400, "family": "yama", "level": 3, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "c95547", "h": "ec8a72", "s": "8d3330", "x": "2a1a1a", "y": "fff0e0"}},
	"火山": {"hp": 250, "atk": 60, "def": 30, "xp": 1000, "family": "yama", "level": 4, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "5c4650", "h": "85697a", "s": "3a2a34", "x": "ffcf5a", "y": "ff5a2e"}},
	"餅小魚": {"hp": 21, "atk": 14, "def": 5, "xp": 50, "family": "fish", "level": 1, "moves": 1, "attacks": 1, "swim": true, "prey": true, "shape": "fish",
		"pal": {"m": "8addc8", "h": "c2f4e1", "s": "4fa1a3", "x": "ffcc81", "y": "e4f9d1"}},
	"餅魚": {"hp": 26, "atk": 40, "def": 9, "xp": 600, "family": "fish", "level": 2, "moves": 1, "attacks": 1, "swim": true, "shape": "fish",
		"pal": {"m": "76b3dc", "h": "bee9f3", "s": "4673a2", "x": "eab5eb", "y": "dbf2f8"}},
	"カイルン": {"hp": 125, "atk": 40, "def": 20, "xp": 500, "family": "shell", "level": 1, "moves": 1, "attacks": 1, "slow": true, "shape": "shell",
		"pal": {"m": "f1d6c4", "h": "fff0e6", "s": "c49c8a", "x": "d2847a", "y": "9fd0c6"}},
	"オウルン": {"hp": 130, "atk": 50, "def": 30, "xp": 600, "family": "shell", "level": 2, "moves": 1, "attacks": 1, "slow": true, "shape": "shell",
		"pal": {"m": "f2cf6b", "h": "fff0b0", "s": "bf9437", "x": "a0562f", "y": "e7a2c6"}},
	"マネキネコ": {"hp": 25, "atk": 9, "def": 12, "xp": 60, "family": "thief", "level": 1, "moves": 1, "attacks": 1, "steal": 200, "shape": "cat",
		"pal": {"m": "fbf6ee", "h": "ffffff", "s": "d6cbbd", "x": "e2483d", "y": "ffcf4a"}},
	"スーパーマネキネコ": {"hp": 50, "atk": 26, "def": 15, "xp": 200, "family": "thief", "level": 2, "moves": 1, "attacks": 1, "steal": 500, "shape": "cat",
		"pal": {"m": "ffd86a", "h": "fff0b0", "s": "d1a43a", "x": "4b55c8", "y": "ffffff"}},
	"青猫": {"hp": 40, "atk": 20, "def": 10, "xp": 80, "family": "cat", "level": 1, "moves": 2, "attacks": 1, "shape": "cat",
		"pal": {"m": "7ab7e0", "h": "bcdef4", "s": "4682ae", "x": "8d688c", "y": "fdedd8"}},
	"緑猫": {"hp": 80, "atk": 30, "def": 19, "xp": 200, "family": "cat", "level": 2, "moves": 2, "attacks": 1, "shape": "cat",
		"pal": {"m": "8ab96d", "h": "cfe4a9", "s": "577f54", "x": "896d82", "y": "fceda2"}},
	"紫猫": {"hp": 130, "atk": 39, "def": 26, "xp": 900, "family": "cat", "level": 3, "moves": 2, "attacks": 1, "shape": "cat",
		"pal": {"m": "a586cf", "h": "d7bdeb", "s": "685597", "x": "a8618d", "y": "fff0ca"}},
	"フンスト": {"hp": 45, "atk": 20, "def": 10, "xp": 100, "family": "funst", "level": 1, "moves": 1, "attacks": 1, "shot_immune": true, "shape": "funst",
		"pal": {"m": "d38573", "h": "f3b89c", "s": "9b595f", "x": "ffd8a0", "y": "fbecb6"}},
	"エンスト": {"hp": 70, "atk": 28, "def": 19, "xp": 300, "family": "funst", "level": 2, "moves": 1, "attacks": 1, "shot_immune": true, "shape": "funst",
		"pal": {"m": "7da2ae", "h": "bdd4d0", "s": "496b83", "x": "a9e2d4", "y": "d6f0e3"}},
	"カエスト": {"hp": 110, "atk": 36, "def": 24, "xp": 700, "family": "funst", "level": 3, "moves": 1, "attacks": 1, "shot_immune": true, "shape": "funst",
		"pal": {"m": "bb9365", "h": "e8c492", "s": "84614b", "x": "e6a792", "y": "fff0bb"}},
	"スリープキャット": {"hp": 100, "atk": 20, "def": 40, "xp": 300, "family": "sleep_cat", "level": 1, "moves": 1, "attacks": 1, "sleep": 5, "shape": "cat",
		"pal": {"m": "8d8cb9", "h": "bdb8dc", "s": "59577e", "x": "ffbeac", "y": "fcdda4"}},
	"スネーク": {"hp": 75, "atk": 25, "def": 15, "xp": 120, "family": "snake", "level": 1, "moves": 1, "attacks": 1, "shape": "snake",
		"pal": {"m": "7cbf6a", "h": "b4e39a", "s": "4a8445", "x": "f2d35a", "r": "e2483d"}},
	"ストーン": {"hp": 36, "atk": 17, "def": 17, "xp": 100, "family": "stone", "level": 1, "moves": 1, "attacks": 1, "shape": "stone",
		"pal": {"m": "a8999d", "h": "d3bcc0", "s": "776a82", "x": "c27f77", "y": "f0ddd3"}},
	"ロック": {"hp": 50, "atk": 25, "def": 25, "xp": 200, "family": "stone", "level": 2, "moves": 1, "attacks": 1, "shape": "stone",
		"pal": {"m": "9287ac", "h": "b7abd1", "s": "65597d", "x": "f9cc76", "y": "e9d3df"}},
	"セン": {"hp": 10, "atk": 60, "def": 60, "xp": 1000, "family": "stick", "level": 1, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "d499be", "h": "f3c0d8", "s": "8e5b8a", "x": "6b6685", "y": "ffcc70", "e": "fbdca1"}},
	"腐れパイナップルン": {"hp": 300, "atk": 80, "def": 50, "xp": 3000, "family": "pine", "level": 4, "moves": 1, "attacks": 1, "thorns": [1,2], "shape": "pine",
		"pal": {"m": "6c584c", "h": "b69a83", "s": "51433d", "x": "392c2c", "y": "87935b"}},
	"爆弾まんじゅう": {"hp": 20, "atk": 10, "def": 10, "xp": 50, "family": "bomb", "level": 1, "moves": 1, "attacks": 1, "blast": 1, "shape": "bomb",
		"pal": {"m": "41495b", "h": "78879b", "s": "293142", "x": "ff9650", "y": "f4d879"}},
	"ドリンク": {"hp": 20, "atk": 5, "def": 7, "xp": 80, "family": "drink", "level": 1, "moves": 1, "attacks": 1, "heal": 20, "heal_area": "near", "shape": "drink",
		"pal": {"m": "69baba", "h": "c6ebeb", "s": "465e69", "x": "e87d93", "y": "f0dd95"}},
	"ブラウンドリンク": {"hp": 30, "atk": 10, "def": 10, "xp": 120, "family": "drink", "level": 2, "moves": 1, "attacks": 1, "heal": 60, "heal_area": "near", "shape": "drink",
		"pal": {"m": "ac7955", "h": "e4b776", "s": "6d4d51", "x": "edcc92", "y": "db896e"}},
	"モグルン": {"hp": 40, "atk": 17, "def": 10, "xp": 100, "family": "mogu", "level": 1, "moves": 1, "attacks": 1, "shape": "mole",
		"pal": {"m": "b98772", "h": "efcba0", "s": "86564a", "x": "553c3e", "y": "e3a98a"}},
	"モグラン": {"hp": 107, "atk": 31, "def": 19, "xp": 300, "family": "mogu", "level": 2, "moves": 1, "attacks": 1, "shape": "mole",
		"pal": {"m": "946f65", "h": "d0b79a", "s": "654b47", "x": "403338", "y": "f1a879"}},
}

## 基礎能力の空欄に既存値がない個体。勝手に数値を補わず、確定した固有能力を保つ。
## 名前・HP・攻撃・防御・経験値が決まるまで出現しない。
const PENDING := {
	"黄ローン": {"family": "dragon", "level": 3, "moves": 2, "attacks": 1, "flank": true},
	"赤ローン": {"family": "dragon", "level": 4, "moves": 2, "attacks": 2, "flank": true},
	"ドロルン": {"family": "drop", "level": 3, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 2, "chance": 0.4, "slots": ["剣", "盾"]}},
	"バチャルン": {"family": "drop", "level": 4, "moves": 2, "attacks": 1, "float": true, "rust": {"amount": 3, "chance": 0.5, "slots": ["剣", "盾"]}},
	"上級まんじゅう兵の亡骸": {"family": "soldier", "level": 3, "moves": 12, "attacks": 1},
	"達人まんじゅう兵の亡骸": {"family": "soldier", "level": 4, "moves": 2, "attacks": 2},
	"餅青魚": {"family": "fish", "level": 3, "moves": 1, "attacks": 1, "swim": true},
	"餅ザメ": {"family": "fish", "level": 4, "moves": 2, "attacks": 1, "swim": true},
	"オイルン": {"family": "shell", "level": 3, "moves": 1, "attacks": 1, "slow": true},
	"ハマルン": {"family": "shell", "level": 4, "moves": 1, "attacks": 1, "slow": true},
	"ウルトラマネキネコ": {"family": "thief", "level": 3, "moves": 1, "attacks": 1, "steal": 1000},
	"レジェンダリーマネキネコ": {"family": "thief", "level": 4, "moves": 1, "attacks": 1, "steal": 2500},
	"赤猫": {"family": "cat", "level": 4, "moves": 2, "attacks": 2},
	"TNTまんじゅう": {"family": "bomb", "level": 2, "moves": 1, "attacks": 1, "blast": 2},
	"ダイナマイトまんじゅう": {"family": "bomb", "level": 3, "moves": 1, "attacks": 1, "blast": 3},
	"地雷まんじゅう": {"family": "bomb", "level": 4, "moves": 1, "attacks": 1, "blast": 4},
	"ファイスト": {"family": "funst", "level": 4, "moves": 1, "attacks": 1, "shot_immune": true},
	"スイミンキャット": {"family": "sleep_cat", "level": 2, "moves": 1, "attacks": 1, "sleep": 5},
	"バクスイキャット": {"family": "sleep_cat", "level": 3, "moves": 1, "attacks": 1, "sleep": 5},
	"エンミンキャット": {"family": "sleep_cat", "level": 4, "moves": 1, "attacks": 1, "sleep": 5},
	"スーパースネーク": {"family": "snake", "level": 2, "moves": 1, "attacks": 1},
	"ハイパースネーク": {"family": "snake", "level": 3, "moves": 1, "attacks": 1},
	"ウルトラスネーク": {"family": "snake", "level": 4, "moves": 1, "attacks": 1},
	"グリーンドリンク": {"family": "drink", "level": 3, "moves": 1, "attacks": 1, "heal": 80, "heal_area": "room"},
	"ヒールドリンク": {"family": "drink", "level": 4, "moves": 1, "attacks": 1, "heal": -1, "heal_area": "floor"},
	"アイアン": {"family": "stone", "level": 3, "moves": 1, "attacks": 1},
	"ダイヤ": {"family": "stone", "level": 4, "moves": 1, "attacks": 1},
	"モグルン系（名前未定Lv3）": {"family": "mogu", "level": 3, "moves": 1, "attacks": 1},
	"モグルン系（名前未定Lv4）": {"family": "mogu", "level": 4, "moves": 1, "attacks": 1},
	"ボウ": {"family": "stick", "level": 2, "moves": 1, "attacks": 1},
	"スティック": {"family": "stick", "level": 3, "moves": 1, "attacks": 1},
	"スティッカー": {"family": "stick", "level": 4, "moves": 1, "attacks": 1},
}

## 18F以降の仮配置。新規の能力を確認できるよう、系統と強さを深さごとに分けた。
const DEEP_TABLE := [
	[22, ["餅小魚","餅魚","モグラン","パシャルン","エンスト","パイナップルン","ずんだもち大","くさくさ","緑猫","青ローン","まんじゅう兵の亡骸","ブルーパイナップルン"]],
	[32, ["パシャルン","ずんだもち大","きなこもち大","あんこもち大","枯れクサー","枯れパイナップルン","カエスト","紫猫","セン","カイルン","餅魚","ハージーキー"]],
	[45, ["ずんだもち大","きなこもち大","あんこもち大","枯れクサー","枯れパイナップルン","カエスト","紫猫","セン","オウルン","ハージーキー","火山"]],
	[60, ["ずんだもち超","きなこもち大","あんこもち大","きなこもち超","食虫くさー","フーセンニャン","セン","オウルン","火山"]],
	[2147483647, ["ずんだもち超","きなこもち超","あんこもち超","食虫くさー","腐れパイナップルン","フーセンニャン","ハージーキー","火山","オウルン","紫猫"]],
]

static func family_of(kind: String) -> String:
	if kind == "まんじゅうキング": return "king"
	return MONSTERS.get(kind, PENDING.get(kind, {})).get("family", "")

## 階層ごとの出現候補（従来の1〜17Fは候補を維持。図鑑にないものは出現しない）。
## 18F以降は上記の仮配置。ここでは能力未確定の名前をフィルターする。
const TABLE := [
	["ずんだもち", "ずんだもち中", "きなこもち", "くさー"],
	["ずんだもち", "ずんだもち中", "きなこもち", "くさー", "うーきーさー"],
	["ずんだもち中", "きなこもち", "くさー", "うーきーさー", "あんこもち", "スイルン", "パイナップルン"],
	["きなこもち中", "あんこもち", "スイルン", "マネキネコ", "やま―子分", "パイナップルン"],
	["きなこもち中", "あんこもち", "スイルン", "マネキネコ", "やま―子分", "パイナップルン", "イエローやま―", "見習いまんじゅう兵の亡骸"],
	["あんこもち中", "スイルン", "マネキネコ", "やま―子分", "パイナップルン", "イエローやま―", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク"],
	["あんこもち中", "やま―子分", "イエローやま―", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "ローン"],
	["あんこもち中", "イエローやま―", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "ローン", "青ローン", "ブラウンドリンク"],
	["イエローやま―", "見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ドリンク", "ブラウンドリンク", "ローン", "青ローン"],
	["見習いまんじゅう兵の亡骸", "爆弾まんじゅう", "ブラウンドリンク", "青ローン", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン"],
	["青ローン", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン", "ストーン", "ロック", "レッドやま―"],
	["スーパーマネキネコ", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン", "ストーン", "ロック", "レッドやま―", "うーさーきー"],
	["スーパーマネキネコ", "青猫", "スネーク", "フンスト", "くさくさ", "モグルン", "ストーン", "ロック", "レッドやま―", "うーさーきー"],
	["スーパーマネキネコ", "青猫", "フンスト", "くさくさ", "ロック", "レッドやま―", "うーさーきー"],
	["スーパーマネキネコ", "青猫", "フンスト", "くさくさ", "ロック", "レッドやま―", "うーさーきー", "火山"],
	["緑猫", "スーパースネーク", "エンスト", "まんじゅう兵の亡骸", "レッドやまー", "うーさーきー", "火山", "ブルーパイナップルン", "スリープキャット"],
	["緑猫", "スーパースネーク", "エンスト"],
]

static func canonical(name: String) -> String:
	return name.replace("―", "ー").replace("—", "ー")

## その階で実際に出現できるモンスター名の一覧。
static func roster(floor_number: int) -> Array:
	if floor_number > TABLE.size():
		for band in DEEP_TABLE:
			if floor_number <= band[0]: return band[1].duplicate()
	var i := clampi(floor_number, 1, TABLE.size()) - 1
	while i >= 0:
		var names := []
		for raw in TABLE[i]:
			var name := canonical(raw)
			if MONSTERS.has(name) and not name in names: names.append(name)
		if not names.is_empty(): return names
		i -= 1
	return ["ずんだもち"]
