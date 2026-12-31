extends RefCounted
## 完成図鑑。family が種族特効・防御・撃破／被弾カウントの単位。
## moves は敵1ターンの行動枠、attacks は攻撃枠。鈍足は通常の半分のターンに行動する。
## 木甲・鉄甲ワラジは経験値の指定がないため暫定0。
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
	"うーさーきー": {"hp": 75, "atk": 21, "def": 14, "xp": 500, "family": "rabbit", "level": 2, "moves": 1, "attacks": 1, "shape": "rabbit",
		"pal": {"m": "c9b2e6", "h": "e7dbf7", "s": "8f73b4", "x": "6e4e98", "r": "ff8fb2"}},
	"ハージーキー": {"hp": 123, "atk": 33, "def": 23, "xp": 900, "family": "rabbit", "level": 3, "moves": 1, "attacks": 1, "reflect_shots": true, "shape": "rabbit",
		"pal": {"m": "8c6f58", "h": "b8987c", "s": "5a4334", "x": "f2d27a", "r": "f08a74"}},
	"フーセンニャン": {"hp": 400, "atk": 100, "def": 30, "xp": 3000, "family": "rabbit", "level": 4, "moves": 2, "attacks": 1, "reflect_shots": true, "shape": "balloon",
		"pal": {"m": "ff8fb0", "h": "ffc6d6", "s": "d0587e", "x": "f4f0e6", "y": "ffe36e"}},
	"パイナップルン": {"hp": 18, "atk": 5, "def": 6, "xp": 30, "family": "pine", "level": 1, "moves": 1, "attacks": 1, "thorns": [1, 4], "shape": "pine",
		"pal": {"m": "f2c444", "h": "ffe58a", "s": "c28a2a", "x": "a3652a", "y": "69b84a"}},
	"ブルーパイナップルン": {"hp": 50, "atk": 30, "def": 30, "xp": 200, "family": "pine", "level": 2, "moves": 1, "attacks": 1, "thorns": [1, 3], "shape": "pine",
		"pal": {"m": "53aee6", "h": "a1d7f6", "s": "3876ae", "x": "244e83", "y": "94d28c"}},
	"枯れパイナップルン": {"hp": 60, "atk": 34, "def": 30, "xp": 500, "family": "pine", "level": 3, "moves": 1, "attacks": 1, "thorns": [3, 5], "shape": "pine",
		"pal": {"m": "c59a5e", "h": "edd08c", "s": "8a6337", "x": "694629", "y": "94955b"}},
	"腐れパイナップルン": {"hp": 300, "atk": 80, "def": 50, "xp": 3000, "family": "pine", "level": 4, "moves": 1, "attacks": 1, "thorns": [1, 2], "shape": "pine",
		"pal": {"m": "6c584c", "h": "b69a83", "s": "51433d", "x": "392c2c", "y": "87935b"}},
	"ローン": {"hp": 30, "atk": 10, "def": 5, "xp": 40, "family": "dragon", "level": 1, "moves": 1, "attacks": 1, "flank": true, "shape": "dragon",
		"pal": {"m": "e9915c", "h": "ffc08a", "s": "b05a3c", "x": "ffe6b0", "y": "fff3d2"}},
	"青ローン": {"hp": 40, "atk": 15, "def": 12, "xp": 80, "family": "dragon", "level": 2, "moves": 1, "attacks": 1, "flank": true, "shape": "dragon",
		"pal": {"m": "5e96d8", "h": "9cc5f2", "s": "37609e", "x": "d6ecff", "y": "fff3d2"}},
	"黄ローン": {"hp": 100, "atk": 28, "def": 22, "xp": 1000, "family": "dragon", "level": 3, "moves": 2, "attacks": 1, "flank": true, "shape": "dragon",
		"pal": {"m": "e7b84a", "h": "fff39a", "s": "c16732", "x": "f79247", "y": "fffff1"}},
	"赤ローン": {"hp": 250, "atk": 71, "def": 33, "xp": 5000, "family": "dragon", "level": 4, "moves": 2, "attacks": 2, "flank": true, "shape": "dragon",
		"pal": {"m": "c9493e", "h": "ff9252", "s": "7a2537", "x": "ffde8a", "y": "fff2bc"}},
	"スイルン": {"hp": 20, "atk": 6, "def": 0, "xp": 30, "family": "drop", "level": 1, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 1, "chance": 0.15, "slots": ["剣"]}, "shape": "drop",
		"pal": {"m": "6fc6e8", "h": "c3efff", "s": "3e8fba", "x": "245d86"}},
	"パシャルン": {"hp": 80, "atk": 25, "def": 0, "xp": 450, "family": "drop", "level": 2, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 1, "chance": 0.15, "slots": ["剣", "盾"]}, "shape": "drop",
		"pal": {"m": "7cb4f1", "h": "c5daff", "s": "4c73b7", "x": "304889"}},
	"ドロルン": {"hp": 120, "atk": 40, "def": 0, "xp": 1002, "family": "drop", "level": 3, "moves": 1, "attacks": 1, "float": true, "rust": {"amount": 2, "chance": 0.05, "slots": ["剣", "盾"]}, "shape": "drop",
		"pal": {"m": "9368c4", "h": "d3affc", "s": "644698", "x": "503a64", "y": "d1e68c"}},
	"バチャルン": {"hp": 350, "atk": 69, "def": 2, "xp": 20000, "family": "drop", "level": 4, "moves": 2, "attacks": 1, "float": true, "rust": {"amount": 3, "chance": 0.1, "slots": ["剣", "盾"]}, "shape": "drop",
		"pal": {"m": "dc5679", "h": "ffafb0", "s": "9b2950", "x": "5a2849", "y": "f3db69"}},
	"見習いまんじゅう兵の亡骸": {"hp": 25, "atk": 18, "def": 10, "xp": 80, "family": "soldier", "level": 1, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "c9b7a2", "h": "e6d8c5", "s": "8f7b68", "x": "6d7c8c", "y": "d94f4f", "e": "7de0ff"}},
	"まんじゅう兵の亡骸": {"hp": 100, "atk": 35, "def": 25, "xp": 400, "family": "soldier", "level": 2, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "a69988", "h": "d1c9b4", "s": "756c72", "x": "535764", "y": "bf6054", "e": "78e8c7"}},
	"上級まんじゅう兵の亡骸": {"hp": 250, "atk": 65, "def": 50, "xp": 8000, "family": "soldier", "level": 3, "moves": 12, "attacks": 1, "shape": "soldier",
		"pal": {"m": "b5acc5", "h": "e8e0fa", "s": "6d607c", "x": "716280", "y": "6dc5d9", "e": "bfff76"}},
	"達人まんじゅう兵の亡骸": {"hp": 600, "atk": 160, "def": 60, "xp": 100000, "family": "soldier", "level": 4, "moves": 2, "attacks": 2, "shape": "soldier",
		"pal": {"m": "eacd86", "h": "ffeed1", "s": "94614b", "x": "66415e", "y": "e75155", "e": "ffab99"}},
	"やまー子分": {"hp": 25, "atk": 10, "def": 6, "xp": 100, "family": "yama", "level": 1, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "8aa56b", "h": "b6cc90", "s": "5e7748", "x": "3c2a2a", "y": "f4f4f4"}},
	"イエローやまー": {"hp": 33, "atk": 18, "def": 10, "xp": 200, "family": "yama", "level": 2, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "d9b84a", "h": "f3dc84", "s": "a2842c", "x": "3c2a2a", "y": "fffbe6"}},
	"レッドやまー": {"hp": 60, "atk": 22, "def": 16, "xp": 400, "family": "yama", "level": 3, "moves": 1, "attacks": 1, "shape": "mountain",
		"pal": {"m": "c95547", "h": "ec8a72", "s": "8d3330", "x": "2a1a1a", "y": "fff0e0"}},
	"火山": {"hp": 250, "atk": 50, "def": 30, "xp": 1000, "family": "yama", "level": 4, "moves": 1, "attacks": 1, "smith": 3, "shape": "mountain",
		"pal": {"m": "5c4650", "h": "85697a", "s": "3a2a34", "x": "ffcf5a", "y": "ff5a2e"}},
	"餅小魚": {"hp": 21, "atk": 14, "def": 5, "xp": 50, "family": "fish", "level": 1, "moves": 1, "attacks": 1, "swim": true, "prey": true, "shape": "fish",
		"pal": {"m": "8addc8", "h": "c2f4e1", "s": "4fa1a3", "x": "ffcc81", "y": "e4f9d1"}},
	"餅魚": {"hp": 26, "atk": 40, "def": 9, "xp": 600, "family": "fish", "level": 2, "moves": 1, "attacks": 1, "swim": true, "shape": "fish",
		"pal": {"m": "76b3dc", "h": "bee9f3", "s": "4673a2", "x": "eab5eb", "y": "dbf2f8"}},
	"餅青魚": {"hp": 30, "atk": 70, "def": 10, "xp": 1000, "family": "fish", "level": 3, "moves": 1, "attacks": 1, "swim": true, "shape": "fish",
		"pal": {"m": "4a8de5", "h": "9aeaf5", "s": "405498", "x": "f6be74", "y": "88e4e1"}},
	"餅ザメ": {"hp": 255, "atk": 120, "def": 20, "xp": 8000, "family": "fish", "level": 4, "moves": 2, "attacks": 1, "swim": true, "shape": "fish",
		"pal": {"m": "7784ae", "h": "d3eaf4", "s": "3b467a", "x": "cd545d", "y": "f7f3d8"}},
	"カイルン": {"hp": 125, "atk": 40, "def": 20, "xp": 500, "family": "shell", "level": 1, "moves": 1, "attacks": 1, "slow": true, "hunt": true, "shape": "shell",
		"pal": {"m": "f1d6c4", "h": "fff0e6", "s": "c49c8a", "x": "d2847a", "y": "9fd0c6"}},
	"オウルン": {"hp": 130, "atk": 50, "def": 30, "xp": 600, "family": "shell", "level": 2, "moves": 1, "attacks": 1, "slow": true, "hunt": true, "shape": "shell",
		"pal": {"m": "f2cf6b", "h": "fff0b0", "s": "bf9437", "x": "a0562f", "y": "e7a2c6"}},
	"オイルン": {"hp": 200, "atk": 70, "def": 40, "xp": 2500, "family": "shell", "level": 3, "moves": 1, "attacks": 1, "slow": true, "hunt": true, "shape": "shell",
		"pal": {"m": "987ba1", "h": "eecfd8", "s": "624566", "x": "ed8861", "y": "f6ba84"}},
	"ハマルン": {"hp": 300, "atk": 300, "def": 50, "xp": 15000, "family": "shell", "level": 4, "moves": 1, "attacks": 1, "slow": true, "hunt": true, "shape": "shell",
		"pal": {"m": "cab46b", "h": "ffe8bf", "s": "864447", "x": "96e5dd", "y": "d44f6a"}},
	"マネキネコ": {"hp": 25, "atk": 9, "def": 12, "xp": 60, "family": "thief", "level": 1, "moves": 1, "attacks": 1, "steal": 200, "shape": "cat",
		"pal": {"m": "fbf6ee", "h": "ffffff", "s": "d6cbbd", "x": "e2483d", "y": "ffcf4a"}},
	"スーパーマネキネコ": {"hp": 50, "atk": 26, "def": 15, "xp": 200, "family": "thief", "level": 2, "moves": 1, "attacks": 1, "steal": 500, "shape": "cat",
		"pal": {"m": "ffd86a", "h": "fff0b0", "s": "d1a43a", "x": "4b55c8", "y": "ffffff"}},
	"ウルトラマネキネコ": {"hp": 130, "atk": 36, "def": 25, "xp": 1300, "family": "thief", "level": 3, "moves": 1, "attacks": 1, "steal": 1000, "shape": "cat",
		"pal": {"m": "edbb53", "h": "fff0a4", "s": "af6843", "x": "c22757", "y": "81dfb0"}},
	"レジェンダリーマネキネコ": {"hp": 350, "atk": 65, "def": 40, "xp": 8000, "family": "thief", "level": 4, "moves": 1, "attacks": 1, "steal": 2500, "shape": "cat",
		"pal": {"m": "575072", "h": "bcb4cd", "s": "38364b", "x": "f65d5f", "y": "ffe677"}},
	"青猫": {"hp": 40, "atk": 14, "def": 10, "xp": 80, "family": "cat", "level": 1, "moves": 2, "attacks": 1, "shape": "cat",
		"pal": {"m": "7ab7e0", "h": "bcdef4", "s": "4682ae", "x": "8d688c", "y": "fdedd8"}},
	"緑猫": {"hp": 80, "atk": 23, "def": 19, "xp": 200, "family": "cat", "level": 2, "moves": 2, "attacks": 1, "shape": "cat",
		"pal": {"m": "8ab96d", "h": "cfe4a9", "s": "577f54", "x": "896d82", "y": "fceda2"}},
	"紫猫": {"hp": 130, "atk": 33, "def": 26, "xp": 900, "family": "cat", "level": 3, "moves": 2, "attacks": 1, "shape": "cat",
		"pal": {"m": "a586cf", "h": "d7bdeb", "s": "685597", "x": "a8618d", "y": "fff0ca"}},
	"ずんだねこる": {"hp": 150, "atk": 30, "def": 30, "xp": 1500, "family": "cat", "level": 4, "moves": 2, "attacks": 2, "growth": true, "shape": "cat",
		"pal": {"m": "8aca57", "h": "e3f292", "s": "418651", "x": "e68869", "y": "ffe594"}},
	"爆弾まんじゅう": {"hp": 20, "atk": 10, "def": 10, "xp": 50, "family": "bomb", "level": 1, "moves": 1, "attacks": 1, "blast": 1, "shape": "bomb",
		"pal": {"m": "41495b", "h": "78879b", "s": "293142", "x": "ff9650", "y": "f4d879"}},
	"TNTまんじゅう": {"hp": 75, "atk": 17, "def": 15, "xp": 500, "family": "bomb", "level": 2, "moves": 1, "attacks": 1, "blast": 2, "shape": "bomb",
		"pal": {"m": "cd443c", "h": "ff8a5f", "s": "792d40", "x": "3b435a", "y": "ffeb83"}},
	"フンスト": {"hp": 45, "atk": 20, "def": 10, "xp": 100, "family": "funst", "level": 1, "moves": 1, "attacks": 1, "shot_immune": true, "shape": "funst",
		"pal": {"m": "d38573", "h": "f3b89c", "s": "9b595f", "x": "ffd8a0", "y": "fbecb6"}},
	"エンスト": {"hp": 70, "atk": 28, "def": 19, "xp": 300, "family": "funst", "level": 2, "moves": 1, "attacks": 1, "shot_immune": true, "shape": "funst",
		"pal": {"m": "7da2ae", "h": "bdd4d0", "s": "496b83", "x": "a9e2d4", "y": "d6f0e3"}},
	"カエスト": {"hp": 110, "atk": 36, "def": 24, "xp": 700, "family": "funst", "level": 3, "moves": 1, "attacks": 1, "shot_immune": true, "shape": "funst",
		"pal": {"m": "bb9365", "h": "e8c492", "s": "84614b", "x": "e6a792", "y": "fff0bb"}},
	"スリープキャット": {"hp": 100, "atk": 20, "def": 40, "xp": 300, "family": "sleep_cat", "level": 1, "moves": 1, "attacks": 1, "sleep": 5, "shape": "cat",
		"pal": {"m": "8d8cb9", "h": "bdb8dc", "s": "59577e", "x": "ffbeac", "y": "fcdda4"}},
	"スイミンキャット": {"hp": 140, "atk": 35, "def": 22, "xp": 2000, "family": "sleep_cat", "level": 2, "moves": 1, "attacks": 1, "sleep": 5, "shape": "cat",
		"pal": {"m": "755793", "h": "c9ace0", "s": "474276", "x": "7ddacc", "y": "ffc880"}},
	"スネーク": {"hp": 30, "atk": 15, "def": 15, "xp": 120, "family": "snake", "level": 1, "moves": 1, "attacks": 1, "shape": "snake",
		"pal": {"m": "7cbf6a", "h": "b4e39a", "s": "4a8445", "x": "f2d35a", "r": "e2483d"}},
	"スーパースネーク": {"hp": 45, "atk": 25, "def": 20, "xp": 200, "family": "snake", "level": 2, "moves": 1, "attacks": 1, "shape": "snake",
		"pal": {"m": "64aca8", "h": "b7ecdb", "s": "327578", "x": "f6bf5a", "r": "e54a41"}},
	"ハイパースネーク": {"hp": 160, "atk": 45, "def": 35, "xp": 4000, "family": "snake", "level": 3, "moves": 1, "attacks": 1, "shape": "snake",
		"pal": {"m": "b363ae", "h": "faacca", "s": "62386d", "x": "f7d37e", "r": "e54a41"}},
	"ドリンク": {"hp": 20, "atk": 5, "def": 7, "xp": 80, "family": "drink", "level": 1, "moves": 1, "attacks": 1, "heal": 20, "heal_area": "near", "shape": "drink",
		"pal": {"m": "69baba", "h": "c6ebeb", "s": "465e69", "x": "e87d93", "y": "f0dd95"}},
	"ブラウンドリンク": {"hp": 30, "atk": 10, "def": 10, "xp": 120, "family": "drink", "level": 2, "moves": 1, "attacks": 1, "heal": 60, "heal_area": "near", "shape": "drink",
		"pal": {"m": "ac7955", "h": "e4b776", "s": "6d4d51", "x": "edcc92", "y": "db896e"}},
	"グリーンドリンク": {"hp": 35, "atk": 15, "def": 20, "xp": 500, "family": "drink", "level": 3, "moves": 1, "attacks": 1, "heal": 80, "heal_area": "room", "shape": "drink",
		"pal": {"m": "52c483", "h": "a6ebaa", "s": "31715d", "x": "fa995e", "y": "f2e78e"}},
	"ストーン": {"hp": 36, "atk": 17, "def": 17, "xp": 100, "family": "stone", "level": 1, "moves": 1, "attacks": 1, "shape": "stone",
		"pal": {"m": "a8999d", "h": "d3bcc0", "s": "776a82", "x": "c27f77", "y": "f0ddd3"}},
	"ロック": {"hp": 50, "atk": 25, "def": 25, "xp": 200, "family": "stone", "level": 2, "moves": 1, "attacks": 1, "shape": "stone",
		"pal": {"m": "9287ac", "h": "b7abd1", "s": "65597d", "x": "f9cc76", "y": "e9d3df"}},
	"アイアン": {"hp": 160, "atk": 60, "def": 36, "xp": 2900, "family": "stone", "level": 3, "moves": 1, "attacks": 1, "shape": "stone",
		"pal": {"m": "8390a5", "h": "caddeb", "s": "48516a", "x": "e15d50", "y": "fffae7"}},
	"ダイヤ": {"hp": 200, "atk": 70, "def": 40, "xp": 4000, "family": "stone", "level": 4, "moves": 1, "attacks": 1, "shape": "stone",
		"pal": {"m": "6ed8df", "h": "ecffff", "s": "5983c8", "x": "6644a8", "y": "cff6fe"}},
	"モグルン": {"hp": 40, "atk": 17, "def": 10, "xp": 100, "family": "mogu", "level": 1, "moves": 1, "attacks": 1, "burrow": "9d6744", "shape": "mole",
		"pal": {"m": "b98772", "h": "efcba0", "s": "86564a", "x": "553c3e", "y": "e3a98a"}},
	"モグラン": {"hp": 107, "atk": 31, "def": 19, "xp": 300, "family": "mogu", "level": 2, "moves": 1, "attacks": 1, "burrow": "9d6744", "shape": "mole",
		"pal": {"m": "946f65", "h": "d0b79a", "s": "654b47", "x": "403338", "y": "f1a879"}},
	"セン": {"hp": 10, "atk": 60, "def": 60, "xp": 1000, "family": "stick", "level": 1, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "d499be", "h": "f3c0d8", "s": "8e5b8a", "x": "6b6685", "y": "ffcc70", "e": "fbdca1"}},
	"ボウ": {"hp": 10, "atk": 100, "def": 100, "xp": 2000, "family": "stick", "level": 2, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "80a698", "h": "d1e9c4", "s": "34635e", "x": "e0b366", "y": "cc6741", "e": "ffffff"}},
	"スティック": {"hp": 10, "atk": 200, "def": 200, "xp": 3000, "family": "stick", "level": 3, "moves": 1, "attacks": 1, "shape": "soldier",
		"pal": {"m": "415672", "h": "c1d7d1", "s": "30304c", "x": "f26666", "y": "ffefad", "e": "ffde41"}},
	"レインボーまんじゅう": {"hp": 150, "atk": 40, "def": 30, "xp": 1600, "family": "aurora", "level": 1, "moves": 2, "attacks": 1, "shape": "aurora",
		"pal": {"m": "f2a08a", "h": "ffe8a2", "s": "cb669d", "x": "56d4cc", "y": "b09bed"}},
	"ライトニングまんじゅう": {"hp": 150, "atk": 55, "def": 36, "xp": 3000, "family": "aurora", "level": 2, "moves": 2, "attacks": 1, "shape": "aurora",
		"pal": {"m": "e4b146", "h": "fff7b9", "s": "b06438", "x": "8da7ff", "y": "eeefff"}},
	"スパークダルマ": {"hp": 120, "atk": 20, "def": 28, "xp": 1500, "family": "daruma", "level": 1, "moves": 1, "attacks": 1, "pierce_shield": true, "shape": "daruma",
		"pal": {"m": "edb848", "h": "ffe288", "s": "b86b3c", "x": "fff9cc", "y": "3d82ad"}},
	"ファイアーダルマ": {"hp": 150, "atk": 30, "def": 32, "xp": 3000, "family": "daruma", "level": 2, "moves": 1, "attacks": 1, "pierce_shield": true, "shape": "daruma",
		"pal": {"m": "da4935", "h": "ff9559", "s": "95293f", "x": "ffe4a3", "y": "4b2844"}},
	"木甲ワラジ": {"hp": 50, "atk": 10, "def": 49, "xp": 0, "family": "waraji", "level": 1, "moves": 1, "attacks": 1, "flammable": true, "shape": "waraji",
		"pal": {"m": "aa804a", "h": "e3c278", "s": "6c4839", "x": "abcd66", "y": "feefb3"}},
	"鉄甲ワラジ": {"hp": 80, "atk": 12, "def": 60, "xp": 0, "family": "waraji", "level": 2, "moves": 1, "attacks": 1, "flammable": true, "shape": "waraji",
		"pal": {"m": "698198", "h": "b6d2d7", "s": "414964", "x": "f2a548", "y": "ffb977"}},
	"静電気": {"hp": 120, "atk": 30, "def": 25, "xp": 800, "family": "electric", "level": 1, "moves": 1, "attacks": 1, "shape": "electric",
		"pal": {"m": "a499d8", "h": "e8dfff", "s": "725492", "x": "ffe55a", "y": "ffffae"}},
	"電気": {"hp": 150, "atk": 45, "def": 25, "xp": 4500, "family": "electric", "level": 2, "moves": 1, "attacks": 1, "shape": "electric",
		"pal": {"m": "ebbc3e", "h": "fff7ac", "s": "bb7131", "x": "7baafe", "y": "fdfdff"}},
}

## HP・攻撃力・防御力のいずれかが未指定。固有能力を保管し、出現候補には含めない。
const PENDING := {
	"ダイナマイトまんじゅう": {"family": "bomb", "level": 3, "moves": 1, "attacks": 1, "blast": 3},
	"地雷まんじゅう": {"family": "bomb", "level": 4, "moves": 1, "attacks": 1, "blast": 4},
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
		"赤ローン","バチャルン","上級まんじゅう兵の亡骸","餅ザメ","レジェンダリーマネキネコ"]],
	[2147483647, ["ずんだもち超","きなこもち超","あんこもち超","食虫くさー","腐れパイナップルン","フーセンニャン","ハージーキー","火山","オウルン","紫猫",
		"達人まんじゅう兵の亡骸","ハマルン"]],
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
