extends Node
## Global settings, bilingual strings and small shared helpers.
## Autoloaded as "Globals".

signal language_changed

const SETTINGS_PATH := "user://settings.cfg"

const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_ENEMY := 4
const LAYER_INTERACT := 8

var lang: String = "bn"
var sensitivity: float = 1.0
var master_volume: float = 0.9
var use_external_models: bool = true
var subtitles: bool = true
var graphics_quality: String = "high"

# mission flags (reset by main.gd)
var eva_free: bool = false
var boss_dead: bool = false

var TEXT: Dictionary = {
	# ---- menu ----
	"game_title": {"bn": "ঢাকা ২০৯৯", "en": "DHAKA 2099"},
	"game_subtitle": {"bn": "রাকিবের প্রতিশোধ", "en": "RAKIB'S RECKONING"},
	"tagline": {"bn": "ধ্বংস শহরে একা এক মিশন — ইভাকে ফিরিয়ে আনতে হবে।", "en": "One man. One dead city. Bring Eva home."},
	"btn_start": {"bn": "মিশন শুরু", "en": "START MISSION"},
	"btn_howto": {"bn": "নিয়ন্ত্রণ", "en": "CONTROLS"},
	"btn_quit": {"bn": "বের হও", "en": "QUIT"},
	"btn_resume": {"bn": "চালিয়ে যাও", "en": "RESUME"},
	"btn_restart": {"bn": "আবার শুরু", "en": "RETRY"},
	"btn_menu": {"bn": "মূল মেনু", "en": "MAIN MENU"},
	"btn_back": {"bn": "ফিরে যাও", "en": "BACK"},
	"models_on": {"bn": "3D মডেল: চালু", "en": "3D MODELS: ON"},
	"models_off": {"bn": "3D মডেল: বন্ধ", "en": "3D MODELS: OFF"},
	"btn_lang": {"bn": "ENGLISH", "en": "বাংলা"},
	"btn_settings": {"bn": "সেটিংস", "en": "SETTINGS"},
	"settings_title": {"bn": "সেটিংস", "en": "SETTINGS"},
	"lbl_sens": {"bn": "মাউস/টাচ সংবেদনশীলতা", "en": "LOOK SENSITIVITY"},
	"lbl_vol": {"bn": "সাউন্ড ভলিউম", "en": "MASTER VOLUME"},
	"lbl_subtitles": {"bn": "সাবটাইটেল", "en": "SUBTITLES"},
	"lbl_quality": {"bn": "গ্রাফিক্স মান", "en": "GRAPHICS QUALITY"},
	"quality_high": {"bn": "উচ্চ (High)", "en": "HIGH"},
	"quality_fast": {"bn": "দ্রুত (Fast)", "en": "FAST"},
	"on_text": {"bn": "চালু", "en": "ON"},
	"off_text": {"bn": "বন্ধ", "en": "OFF"},
	"paused": {"bn": "বিরতি", "en": "PAUSED"},
	"menu_tip": {"bn": "টিপস: মাথায় গুলি করলে দ্বিগুণ ক্ষতি। কভার নাও, রিলোড করো, বাঁচো।", "en": "Tip: headshots deal double damage. Use cover, reload, survive."},
	"controls_kb": {
		"bn": "WASD হাঁটা  •  মাউস তাকানো  •  বাম ক্লিক গুলি  •  ডান ক্লিক এম  •  R রিলোড  •  Space লাফ  •  Shift দৌড়  •  E সংগ্রহ  •  Esc বিরতি",
		"en": "WASD move  •  Mouse look  •  LMB fire  •  RMB aim  •  R reload  •  Space jump  •  Shift sprint  •  E interact  •  Esc pause"
	},
	"controls_touch": {
		"bn": "মোবাইলে: বাম জয়স্টিক = চলা, ডান পাশে ড্র্যাগ = তাকানো, বাটন = গুলি/লাফ/রিলোড।",
		"en": "Mobile: left stick moves, drag the right side to look, buttons fire/jump/reload."
	},

	# ---- hud ----
	"health": {"bn": "স্বাস্থ্য", "en": "HEALTH"},
	"armor": {"bn": "আর্মার", "en": "ARMOR"},
	"ammo": {"bn": "গোলা", "en": "AMMO"},
	"objective": {"bn": "মিশন", "en": "OBJECTIVE"},
	"clues": {"bn": "ক্লু", "en": "CLUES"},
	"reloading": {"bn": "রিলোড হচ্ছে…", "en": "RELOADING…"},
	"no_ammo": {"bn": "গোলা শেষ", "en": "OUT OF AMMO"},
	"prompt_clue": {"bn": "[E] ক্লু সংগ্রহ করো", "en": "[E] Collect clue"},
	"prompt_free": {"bn": "[E] ইভাকে মুক্ত করো", "en": "[E] Free Eva"},
	"prompt_door": {"bn": "[E] দরজা খোলো", "en": "[E] Open gate"},
	"dist": {"bn": "%d মি", "en": "%d m"},

	# ---- objective texts ----
	"obj_find_clues": {"bn": "শহরে ছড়ানো ৩টি ক্লু খুঁজে বের করো", "en": "Find the 3 clues hidden across the city"},
	"obj_go_hq": {"bn": "ডন আজগরের ঘাঁটিতে যাও", "en": "Reach Don Azgar's compound"},
	"obj_kill_boss": {"bn": "ডন আজগরকে শেষ করো", "en": "Take down Don Azgar"},
	"obj_rescue": {"bn": "ইভাকে খাঁচা থেকে মুক্ত করো", "en": "Free Eva from the cage"},
	"obj_done": {"bn": "শহর ছেড়ে বেরিয়ে যাও", "en": "Get out of the city"},
	"clue_fmt": {"bn": "ক্লু %d/৩", "en": "CLUES %d/3"},

	# ---- places ----
	"area1": {"bn": "পুরাতন বাজার", "en": "OLD MARKET"},
	"area2": {"bn": "ধ্বংস হাসপাতাল", "en": "RUINED HOSPITAL"},
	"area3": {"bn": "রেডিও টাওয়ার", "en": "RADIO TOWER"},
	"area_hq": {"bn": "ডনের ঘাঁটি", "en": "DON'S COMPOUND"},

	# ---- story ----
	"intro1": {"bn": "২০৯৯। ঢাকা এখন কংক্রিটের কবরস্থান।", "en": "2099. Dhaka is a graveyard of concrete."},
	"intro2": {"bn": "তিন দিন আগে ডন আজগরের লোকেরা ইভাকে তুলে নিয়ে গেছে।", "en": "Three days ago Don Azgar's men took Eva."},
	"intro3": {"bn": "সে জানে ওরা কোথায় লুকিয়ে আছে। শহরে ছড়িয়ে আছে তিনটি ক্লু — খুঁজে বের কর।", "en": "She knows where they hide. Three clues are scattered across the city — find them."},
	"intro4": {"bn": "রাকিব: আমি একা যাব। ফিরব ইভাকে নিয়েই।", "en": "RAKIB: I go alone. And I come back with her."},

	"clue1_lore": {
		"bn": "ইভার ভাঙা ক্যামেরা। শেষ ছবিতে আজগরের কনভয় — হাসপাতালের রাস্তা দিয়ে যাচ্ছে।",
		"en": "Eva's shattered camera. Her last photo: Azgar's convoy heading past the hospital."
	},
	"clue2_lore": {
		"bn": "এক তথ্যদাতার রক্তমাখা নোট: «পুরনো রেডিও টাওয়ার। কোড ৭৭।»",
		"en": "A bloodstained informant's note: \"Old radio tower. Code 77.\""
	},
	"clue3_lore": {
		"bn": "টাওয়ারের রেডিও লগ: «বন্দী জীবিত। ঘাঁটি — নদীর ধারের সিমেন্ট ফ্যাক্টরি।»",
		"en": "Tower radio log: \"Hostage alive. Compound — the cement factory by the river.\""
	},
	"clue1_short": {"bn": "ক্লু ১: কনভয়ের রুট", "en": "CLUE 1: CONVOY ROUTE"},
	"clue2_short": {"bn": "ক্লু ২: রেডিও কোড", "en": "CLUE 2: RADIO CODE"},
	"clue3_short": {"bn": "ক্লু ৩: ঘাঁটির অবস্থান", "en": "CLUE 3: COMPOUND LOCATION"},

	"radio_start": {"bn": "রেডিও: রাকিব, শুনছ? সিগন্যাল ভালো নেই। ক্লু খোঁজো।", "en": "RADIO: Rakib, do you copy? Signal is bad. Find those clues."},
	"radio_clue": {"bn": "রেডিও: ভালো কাজ। বাকি ক্লুগুলোও খুঁজে বের করো।", "en": "RADIO: Good work. Keep hunting the rest."},
	"radio_all": {"bn": "রেডিও: তিনটি ক্লু মিলে গেছে। ঘাঁটি নদীর ধারে, সিমেন্ট ফ্যাক্টরিতে।", "en": "RADIO: All three clues line up. The compound is the cement factory by the river."},
	"radio_boss": {"bn": "রেডিও: ওরা তোকে দেখেছে! প্রস্তুত হ।", "en": "RADIO: They spotted you! Get ready."},
	"radio_rescue": {"bn": "রেডিও: ইভা জীবিত! বের করে আন।", "en": "RADIO: Eva is alive! Get her out."},

	"don_taunt1": {"bn": "ডন আজগর: রাকিব! তুই এখনো বেঁচে? ইভা আমার অতিথি।", "en": "DON AZGAR: Rakib! Still breathing? Eva is my guest."},
	"don_taunt2": {"bn": "ডন আজগর: ওকে নিতে হলে আমার লাশের উপর দিয়ে যেতে হবে!", "en": "DON AZGAR: You want her? You walk over my corpse!"},
	"don_taunt3": {"bn": "ডন আজগর: শেষ দেখে যাও, নায়ক!", "en": "DON AZGAR: Say your prayers, hero!"},
	"don_dead": {"bn": "ডন আজগর: তুই… ইভা… পেছনের ঘরে…", "en": "DON AZGAR: You… Eva… the back room…"},
	"eva_free": {"bn": "ইভা: রাকিব! জানতাম তুমি আসবে।", "en": "EVA: Rakib! I knew you'd come."},
	"ending": {"bn": "ডন আজগর শেষ। ইভা মুক্ত। ধ্বংস শহরের আকাশে আবার ভোর।", "en": "Don Azgar is finished. Eva is free. Dawn breaks over the dead city."},
	"gameover": {"bn": "তুমি পড়ে গেলে। শহর তোমাকে গিলে ফেলল।", "en": "You went down. The city swallowed you."},
	"victory": {"bn": "মিশন সম্পন্ন", "en": "MISSION COMPLETE"},
	"kills": {"bn": "শত্রু নিহত", "en": "ENEMIES DOWN"},
	"accuracy": {"bn": "নির্ভুলতা", "en": "ACCURACY"},
	"time_label": {"bn": "সময়", "en": "TIME"},
	"restart_hint": {"bn": "[R] আবার শুরু", "en": "[R] Retry"},
	"headshot_msg": {"bn": "হেডশট! -%d", "en": "HEADSHOT! -%d"},
	"hit_msg": {"bn": "-%d", "en": "-%d"},
	"kill_msg": {"bn": "শত্রু নিহত!", "en": "ELIMINATED!"},
	"weapon_unlock": {"bn": "নতুন অস্ত্র পাওয়া গেছে: %s", "en": "WEAPON UNLOCKED: %s"},
	"cage_locked": {"bn": "খাঁচা তালাবদ্ধ — আগে ডন আজগরকে হারাও!", "en": "Cage locked — defeat Don Azgar first!"},
	"need_clues_hq": {"bn": "ডনের ঘাঁটিতে ঢুকে পড়েছ! সাবধান, আজগর ভেতরেই আছে!", "en": "You entered Don's compound early! Watch out!"},
	"weapon_hint": {"bn": "[1-4] অস্ত্র বদল", "en": "[1-4] Switch weapon"},
	"boss_name": {"bn": "ডন আজগর", "en": "DON AZGAR"},
	"player_name": {"bn": "রাকিব", "en": "RAKIB"},
}


func _ready() -> void:
	load_settings()


func t(key: String, args: Array = []) -> String:
	var entry: Variant = TEXT.get(key, null)
	var s: String = key
	if entry is Dictionary:
		var d: Dictionary = entry
		s = str(d.get(lang, d.get("bn", key)))
	if not args.is_empty():
		s = s % args
	return s


func toggle_lang() -> void:
	lang = "en" if lang == "bn" else "bn"
	save_settings()
	language_changed.emit()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	lang = str(cfg.get_value("game", "lang", lang))
	sensitivity = float(cfg.get_value("game", "sensitivity", sensitivity))
	master_volume = float(cfg.get_value("game", "volume", master_volume))
	use_external_models = bool(cfg.get_value("game", "external_models", use_external_models))
	subtitles = bool(cfg.get_value("game", "subtitles", subtitles))
	graphics_quality = str(cfg.get_value("game", "quality", graphics_quality))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("game", "lang", lang)
	cfg.set_value("game", "sensitivity", sensitivity)
	cfg.set_value("game", "volume", master_volume)
	cfg.set_value("game", "external_models", use_external_models)
	cfg.set_value("game", "subtitles", subtitles)
	cfg.set_value("game", "quality", graphics_quality)
	cfg.save(SETTINGS_PATH)


func apply_volume() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(master_volume, 0.0, 1.0)))


func format_time(seconds: float) -> String:
	var total := int(seconds)
	return "%02d:%02d" % [total / 60, total % 60]
