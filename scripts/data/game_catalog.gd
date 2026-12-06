class_name GameCatalog
extends RefCounted

## Single source of truth for all gloves, rings, enemies, and curses from the GDD.


class GloveDef extends RefCounted:
	var id: String
	var display_name: String
	var color_label: String
	var general_desc: String
	var rock_desc: String

	func _init(p_id: String, p_name: String, p_color: String, p_general: String, p_rock: String) -> void:
		id = p_id
		display_name = p_name
		color_label = p_color
		general_desc = p_general
		rock_desc = p_rock


class RingDef extends RefCounted:
	var id: String
	var display_name: String
	var category: GameTypes.RingCategory
	var shop_cost: int
	var desc: String

	func _init(p_id: String, p_name: String, p_cat: GameTypes.RingCategory, p_cost: int, p_desc: String) -> void:
		id = p_id
		display_name = p_name
		category = p_cat
		shop_cost = p_cost
		desc = p_desc


class EnemyDef extends RefCounted:
	var id: String
	var display_name: String
	var is_boss: bool
	var rock_count: int
	var scissors_count: int
	var paper_count: int
	var mystery_count: int
	var gimmick_desc: String
	var quips: Dictionary

	func _init(
		p_id: String,
		p_name: String,
		p_boss: bool,
		p_rock: int,
		p_scissors: int,
		p_paper: int,
		p_mystery: int,
		p_gimmick: String,
		p_quips: Dictionary
	) -> void:
		id = p_id
		display_name = p_name
		is_boss = p_boss
		rock_count = p_rock
		scissors_count = p_scissors
		paper_count = p_paper
		mystery_count = p_mystery
		gimmick_desc = p_gimmick
		quips = p_quips


class CurseDef extends RefCounted:
	var id: String
	var display_name: String
	var desc: String

	func _init(p_id: String, p_name: String, p_desc: String) -> void:
		id = p_id
		display_name = p_name
		desc = p_desc


static var _gloves: Dictionary = {}
static var _rings: Dictionary = {}
static var _enemies: Dictionary = {}
static var _curses: Dictionary = {}
static var _initialized: bool = false

const DEFAULT_GLOVE_ID := "bare_hands"
const PLAYER_HAND_TEXTURE_PATHS := {
	"bare_hands": {
		GameTypes.Gesture.ROCK: "res://assets/characters/hands/player/rock/rock_bare_hands.png",
		GameTypes.Gesture.SCISSORS: "res://assets/characters/hands/player/scissors/scissors_bare_hands.png",
		GameTypes.Gesture.PAPER: "res://assets/characters/hands/player/paper/paper_bare_hands.png",
	},
	"boxing": {
		GameTypes.Gesture.ROCK: "res://assets/characters/hands/player/rock/rock_boxing.png",
		GameTypes.Gesture.SCISSORS: "res://assets/characters/hands/player/scissors/scissors_boxing.png",
		GameTypes.Gesture.PAPER: "res://assets/characters/hands/player/paper/paper_boxing.png",
	},
	"iron": {
		GameTypes.Gesture.ROCK: "res://assets/characters/hands/player/rock/rock_iron.png",
		GameTypes.Gesture.SCISSORS: "res://assets/characters/hands/player/scissors/scissors_iron.png",
		GameTypes.Gesture.PAPER: "res://assets/characters/hands/player/paper/paper_iron.png",
	},
	"medic": {
		GameTypes.Gesture.ROCK: "res://assets/characters/hands/player/rock/rock_medic.png",
		GameTypes.Gesture.SCISSORS: "res://assets/characters/hands/player/scissors/scissors_medic.png",
		GameTypes.Gesture.PAPER: "res://assets/characters/hands/player/paper/paper_medic.png",
	},
	"magician": {
		GameTypes.Gesture.ROCK: "res://assets/characters/hands/player/rock/rock_magician.png",
		GameTypes.Gesture.SCISSORS: "res://assets/characters/hands/player/scissors/scissors_magician.png",
		GameTypes.Gesture.PAPER: "res://assets/characters/hands/player/paper/paper_magician.png",
	},
}
const RING_COLORS := {
	"coal": Color("47444f"),
	"needle": Color("7ce8ff"),
	"gold": Color("ffd23f"),
	"ember": Color("ff6b2b"),
	"mirror": Color("d8ecff"),
	"nail": Color("e63956"),
	"tense": Color("ff47a3"),
	"chain": Color("5b8cff"),
	"glass": Color("7af5ff"),
	"spring": Color("4de878"),
	"inverted_ring": Color("b85cff"),
	"magnet": Color("ff4d6d"),
}
## Scissors thumb overlay does not exist (thumb is occluded behind fingers in Scissors pose).
const PLAYER_RING_OVERLAY_PATHS := {
	GameTypes.Gesture.ROCK: {
		GameTypes.Finger.THUMB: "res://assets/characters/hands/player/rock/rings/rock_thumb.png",
		GameTypes.Finger.INDEX: "res://assets/characters/hands/player/rock/rings/rock_index.png",
		GameTypes.Finger.MIDDLE: "res://assets/characters/hands/player/rock/rings/rock_middle.png",
		GameTypes.Finger.RING: "res://assets/characters/hands/player/rock/rings/rock_ring.png",
		GameTypes.Finger.PINKY: "res://assets/characters/hands/player/rock/rings/rock_pinky.png",
	},
	GameTypes.Gesture.SCISSORS: {
		GameTypes.Finger.INDEX: "res://assets/characters/hands/player/scissors/rings/scissors_index.png",
		GameTypes.Finger.MIDDLE: "res://assets/characters/hands/player/scissors/rings/scissors_middle.png",
		GameTypes.Finger.RING: "res://assets/characters/hands/player/scissors/rings/scissors_ring.png",
		GameTypes.Finger.PINKY: "res://assets/characters/hands/player/scissors/rings/scissors_pinky.png",
	},
	GameTypes.Gesture.PAPER: {
		GameTypes.Finger.THUMB: "res://assets/characters/hands/player/paper/rings/paper_thumb.png",
		GameTypes.Finger.INDEX: "res://assets/characters/hands/player/paper/rings/paper_index.png",
		GameTypes.Finger.MIDDLE: "res://assets/characters/hands/player/paper/rings/paper_middle.png",
		GameTypes.Finger.RING: "res://assets/characters/hands/player/paper/rings/paper_ring.png",
		GameTypes.Finger.PINKY: "res://assets/characters/hands/player/paper/rings/paper_pinky.png",
	},
}


static func _ensure_init() -> void:
	if _initialized:
		return
	_initialized = true

	for g in [
		GloveDef.new("bare_hands", "Tangan Kosong", "Pucat / Monokrom", "+2 Koin tiap menang adu suit.", "+10 Base Damage (slot Telunjuk & Tengah aktif di Batu, 75% efek)."),
		GloveDef.new("boxing", "Sarung Tinju", "Merah Menyala", "+5 Base Damage semua gestur.", "x2.5 Total Damage; Batu vs Batu dihitung Menang."),
		GloveDef.new("iron", "Sarung Besi", "Biru Metalik", "Tiap Seri, simpan +25 Base Damage untuk serangan menang berikutnya.", "Jika kalah pakai Batu, damage masuk berkurang 50% dan simpan +10 muatan balik."),
		GloveDef.new("medic", "Sarung Medis", "Putih & Toska", "Mengungkap 1 gestur lawan yang pasti tidak keluar giliran ini. Menang pakai Kertas 3x dalam satu laga memulihkan +20 HP.", "Menang pakai Batu +5 Base Damage dan memulihkan +10 HP."),
		GloveDef.new("magician", "Sarung Pesulap", "Ungu & Emas", "Tangan Kanan bisa memutar Segitiga Hukum (1x per laga) sebelum menggebrak bel.", "Jika menang pakai Batu saat Segitiga Terbalik, hasilkan x2 Total Damage."),
	]:
		_gloves[g.id] = g

	for r in [
		RingDef.new("coal", "Cincin Batu Bara", GameTypes.RingCategory.FLAT, 6, "+15 Damage per pemicu (75% di Batu; 2x pemicu di Gunting)."),
		RingDef.new("needle", "Cincin Jarum", GameTypes.RingCategory.FLAT, 7, "+20 Damage jika sumber di Telunjuk atau Tengah (termasuk Cermin; 2x di Gunting)."),
		RingDef.new("gold", "Cincin Emas", GameTypes.RingCategory.ECONOMY, 8, "+3 Koin (maks. 1x per adu). Tambah +1 Damage per Koin per pemicu."),
		RingDef.new("ember", "Cincin Bara Api", GameTypes.RingCategory.SCALING, 8, "+5 Damage permanen per slot sumber (maks. 1x/slot/adu) per pemicu."),
		RingDef.new("mirror", "Cincin Cermin", GameTypes.RingCategory.TRIGGER, 9, "Meniru cincin di sebelah kanannya (arah Jempol), termasuk risiko pecah Kaca & posisi Jarum."),
		RingDef.new("nail", "Cincin Paku", GameTypes.RingCategory.ADD_MULT, 7, "+2 Mult aditif per pemicu (2x pemicu di Gunting)."),
		RingDef.new("tense", "Cincin Tegang", GameTypes.RingCategory.ADD_MULT, 8, "+3 Mult jika HP nyawa aktif <= 25, atau +5 Mult di Nyawa terakhir (per pemicu)."),
		RingDef.new("chain", "Cincin Rantai", GameTypes.RingCategory.ADD_MULT, 8, "+1 Mult untuk tiap jari aktif terbuka di sebelah kanannya per pemicu."),
		RingDef.new("glass", "Cincin Kaca", GameTypes.RingCategory.MUL_MULT, 9, "x1.5 Total Mult per pemicu (maks. 1x/jari); hancur jika kalah saat jari aktif."),
		RingDef.new("spring", "Cincin Pegas", GameTypes.RingCategory.MUL_MULT, 9, "x2 Total Mult per pemicu jika menang tepat setelah hasil Seri (maks. 1x/jari)."),
		RingDef.new("inverted_ring", "Cincin Terbalik", GameTypes.RingCategory.MUL_MULT, 10, "x2 Total Mult per pemicu selama Segitiga Hukum Terbalik (maks. 1x/jari)."),
		RingDef.new("magnet", "Cincin Magnet", GameTypes.RingCategory.TACTICAL, 8, "Saat menang adu suit, 20% peluang membuang 1 kartu acak dari kantong musuh (maks. 1x per adu)."),
	]:
		_rings[r.id] = r

	for e in [
		EnemyDef.new("bruiser", "Si Pukul", false, 4, 1, 1, 0, "Jika menang pakai Batu, giliran depan pemain dilarang pakai Batu.", {
			"intro": ["Tangan segitu mah gampang patah.", "Siapin plester, bocah!", "Sekali hantam juga kelar.", "Jangan kedip, nanti tumbang."],
			"poke": ["Apaan colek-colek?!", "Mau patah jarimu?!", "Berani nyentuh, kugaplok beneran.", "Heh, nyari ribut ya?"],
			"win": ["Kena telak, rasain tuh!", "Keras kan batuku?", "Bunyi tuh tulangmu!", "Lemah banget tangkisanmu."],
			"hurt": ["Waduh, lumayan juga!", "Baru pemanasan, jangan kegeeran!", "Buset, licin bener tanganmu.", "Aw! Kurang ajar nih."],
			"draw": ["Seri? Nggak asyik ah.", "Lumayan alot juga...", "Ayo adu lagi, jangan kabur."],
			"enrage": ["Stok penuh, siap kuhajar!", "Oke, sekarang aku serius."],
		}),
		EnemyDef.new("tailor", "Si Penjahit", false, 1, 4, 1, 0, "Jika menang lawan Gunting/Kertas, mengunci 1 jari hingga laga selesai.", {
			"intro": ["Jarimu rapi... boleh kupotong?", "Jarumku udah siap dari tadi.", "Sekalian kujahit mulutmu ya?", "Boleh kuukur lingkar jarimu sebentar?"],
			"poke": ["Hati-hati, ujungnya tajam.", "Jangan gerak pas lagi diukur.", "Mau coba tusukan jarum?", "Tanganku bukan buat dicolek sembarangan."],
			"win": ["Krek. Beres satu.", "Jahitannya rapi kan?", "Benang merahnya cocok buatmu.", "Kena guntingku juga akhirnya."],
			"hurt": ["Aduh! Kainku sobek...", "Kasar banget mainmu.", "Nanti kubalas dua kali lipat.", "Ih, polaku berantakan semua!"],
			"draw": ["Polanya sama? Kebetulan aja.", "Belum kelar kuukur...", "Seri dulu buat sementara."],
			"enrage": ["Benang baru udah kupasang~", "Waktunya jahitan kedua."],
		}),
		EnemyDef.new("stamper", "Si Stempel", false, 1, 1, 4, 0, "Serangan di bawah 25% HP maksnya dipotong 50%.", {
			"intro": ["Berkas belum lengkap, antre dulu.", "Tolong tanda tangan kekalahanmu.", "Loket ini cuma nerima kalah.", "Isi formulir A-3 sebelum main."],
			"poke": ["Jangan menyentuh petugas loket.", "Pelanggaran pasal 4 ayat 2.", "Tanda tangan dulu sebelum colek.", "Tindakanmu nggak sah."],
			"win": ["Sah. Kekalahanmu diterima.", "Stempel merah buatmu.", "Permohonan hidupmu ditolak.", "Cap basah! Giliranmu tumbang."],
			"hurt": ["Revisi... butuh revisi!", "Aduh! Tintaku tumpah semua.", "Laporan ini nggak valid!", "Berani ngotorin berkasku?!"],
			"draw": ["Status pending. Ulangi.", "Berkas sama, proses ulang.", "Hasil seri. Silakan antre lagi."],
			"small_hit": ["Ditolak.", "Terlalu kecil, ditolak!", "Belum memenuhi syarat minimal."],
			"enrage": ["Formulir cadangan dibuka.", "Aturannya sekarang kuperketat."],
		}),
		EnemyDef.new("mimic", "Si Cermin", false, 2, 2, 2, 0, "Selama masih ada di stok, selalu meniru gestur terakhir pemain.", {
			"intro": ["Keluarin tanganmu duluan.", "Aku cuma bayanganmu aja...", "Tebak, siapa yang asli?", "Kaca nggak pernah bohong kok."],
			"poke": ["Nyentuh kaca ntar pecah lho...", "Kamu lagi nyolek diri sendiri ya?", "Dingin kan?", "Hihi... jangan tekan keras-keras."],
			"win": ["Hihi... aku lebih cepet.", "Bayanganmu jauh lebih kuat ternyata.", "Ketebak semua gerakmu.", "Kalah sama diri sendiri nih?"],
			"hurt": ["Retak dikit doang...", "Berani mukul pantulan sendiri?", "Kacanya goyang...", "Sakit, tapi aku masih ngeliat kamu."],
			"draw": ["Persis banget ya?", "Gerakmu udah kebaca.", "Kita masih seirama~", "Pantulan yang pas."],
			"enrage": ["Cerminnya mulus lagi~", "Pantulan baru dimulai."],
		}),
		EnemyDef.new("gambler", "Si Penjudi", false, 1, 1, 1, 2, "4 stok terlihat (min. 1 tiap gestur) + 2 stok tertutup (?). Saat Seri, taruhan damage ke musuh x2, tapi damage masuk ke pemain x1.5.", {
			"intro": ["2 stok [?] ini masih rahasia. Tebak aja isinya!", "Berani nebak 2 tangan [?] ketutupku?", "Awas kalau Seri, taruhannya ikut naik!", "Dua stok [?] masih misteri, ayo tebak!"],
			"poke": ["Eits, jangan ngintip tanganku!", "Dua (?) ini bisa apa aja lho~", "Colek mulu, ntar kalah taruhan lho.", "Santai bos, tebak aja sisanya!"],
			"win": ["Kena bluff-ku kan? Melayang deh HP-mu!", "Haha, ketipu tangan (?) ya?", "Tebakanmu meleset jauh!", "Taruhanku tembus kali ini."],
			"hurt": ["Wah, jitu juga tebakanmu!", "Sial, ketebak isi tanganku.", "Hoki banget sih... awas aja nanti!", "Aduh, kena telak kali ini."],
			"draw": ["SERI! Damage ke aku x2, tapi ke kamu x1.5!", "Taruhan naik, putaran depan makin pedes!", "Seri! Berani main di taruhan tinggi?", "Dua kali lipat buatku, 1.5x buatmu! Gas lagi!"],
			"enrage": ["Stok diisi ulang plus 2 tangan (?) lagi!", "Ronde baru, dua tanganku ketutup lagi."],
		}),
		EnemyDef.new("judge", "Hakim Dimensi", true, 3, 3, 3, 0, "Tiap 2 giliran memutar balik Segitiga Hukum atau memutus 1 jalur jadi Seri paksa.", {
			"intro": ["Di ruang ini, aturanku yang berlaku.", "Aku yang mutusin menang atau kalah.", "Di depan hukum, semua wajib tunduk.", "Ikuti Segitiga atau tumbang di sini."],
			"poke": ["Itu penghinaan di ruang sidang.", "Berani nyentuh Hakim?", "Tangan fana nggak sopan.", "Ketertiban sidang harus dijaga."],
			"win": ["Putusan: bersalah.", "Hukuman langsung dijalankan.", "Logikamu gagal di ruang ini.", "Kebenaran ada di tanganku."],
			"hurt": ["Ada celah di hukumku...", "Pelanggaran nggak terduga.", "Lumayan, bisa nembus putusanku.", "Jangan besar kepala dulu."],
			"draw": ["Keseimbangan masih terjaga.", "Hukum belum berpihak ke siapa pun.", "Sidang jalan buntu sementara."],
			"invert": ["Aturannya berubah.", "Segitiga kubalik arahnya sekarang.", "Yang tadinya lemah sekarang berkuasa."],
			"break_edge": ["Satu jalur kupatahkan.", "Hubungan itu kututup paksa.", "Adu yang itu nggak berlaku lagi."],
			"enrage": ["Dekret baru baru aja turun.", "Hukumannya sekarang makin ketat."],
		}),
		EnemyDef.new("magician", "The Magician", true, 2, 2, 2, 0, "Master of Deception — Sleight of Hand: menyembunyikan 1 kartu (?); Grand Illusion (<40% HP): menyembunyikan 2 kartu (?); Final Act: +25% ATK selama 2 serangan.", {
			"intro": ["Pertunjukan dimulai! Coba tebak kartu mana yang kusembunyikan.", "Master of Deception hadir di panggung! Perhatikan tiap kartu baik-baik.", "Satu kartu tertutup (?) bukan berarti aku main curang... atau mungkin iya?"],
			"poke": ["Eits, jangan rusak properti sulapku!", "Colek pesulap pas lagi show itu nggak sopan.", "Fokus ke kartunya, bukan ke topiku."],
			"win": ["Trik berhasil! Kamu termakan ilusiku.", "Terlalu mudah membaca gerakanmu!", "Abrakadabra—HP-mu melayang!"],
			"hurt": ["Tch... kamu menembus trikku kali ini.", "Boleh juga pengamatanmu, tapi panggung belum selesai.", "Kena tipu oleh gerakanku sendiri... menarik."],
			"draw": ["Seimbang! Tapi matamu tetap harus waspada.", "Kartu terbaca? Belum tentu untuk ronde berikutnya.", "Pemanasan yang bagus untuk penonton."],
			"phase2": ["Grand Illusion! Dua kartu kututup, dan Final Act +25% ATK dimulai!", "Waktunya babak puncak—dua kartu (?) bersembunyi dan pukulanku menguat!"],
			"enrage": ["Tumpukan baru, trik baru! Jangan berkedip.", "Stok diisi ulang—pertunjukan berlanjut lebih sengit!"],
		}),
	]:
		_enemies[e.id] = e

	for c in [
		CurseDef.new("inverted", "Terbalik", "Segitiga Hukum terbalik sepanjang laga."),
		CurseDef.new("stiff", "Kaku", "1 jari acak langsung terkunci sejak giliran pertama."),
		CurseDef.new("venomous", "Berbisa", "Tiap stok kantong musuh diisi ulang, pemain terkena 15 damage racun."),
		CurseDef.new("fog", "Kabut", "Separuh stok kantong musuh berubah menjadi ?."),
		CurseDef.new("steel_plate", "Lapis Baja", "Base damage tangan pemain berkurang 50%."),
		CurseDef.new("ancient", "Purba", "Efek Sarung Tangan nonaktif sepanjang laga."),
	]:
		_curses[c.id] = c


static func get_glove(id: String) -> GloveDef:
	_ensure_init()
	return _gloves.get(id, null)


static func all_gloves() -> Array:
	_ensure_init()
	return _gloves.values()


static func get_ring(id: String) -> RingDef:
	_ensure_init()
	return _rings.get(id, null)


static func all_rings() -> Array:
	_ensure_init()
	return _rings.values()


static func get_enemy(id: String) -> EnemyDef:
	_ensure_init()
	return _enemies.get(id, null)


static func regular_enemies() -> Array:
	_ensure_init()
	var out: Array = []
	for e in _enemies.values():
		if not e.is_boss:
			out.append(e)
	return out


static func get_curse(id: String) -> CurseDef:
	_ensure_init()
	return _curses.get(id, null)


static func all_curses() -> Array:
	_ensure_init()
	return _curses.values()


## Enemy HP scaling from GDD section 7: round(60 * 1.85^(L-1)), Elite 1.5x, Boss 2.2x.
static func enemy_max_hp(layer: int, encounter: GameTypes.EncounterType) -> int:
	var raw_base := 60.0 * pow(1.85, float(maxi(layer - 1, 0)))
	match encounter:
		GameTypes.EncounterType.NORMAL:
			return int(round(raw_base))
		GameTypes.EncounterType.ELITE:
			return int(round(raw_base * 1.5))
		GameTypes.EncounterType.BOSS:
			return int(round(raw_base * 2.2))
	return int(round(raw_base))


## Enemy attack damage scaling from GDD section 7.
static func enemy_base_attack(layer: int) -> int:
	if layer <= 3:
		return 25
	if layer <= 5:
		return 30
	return 30 + 5 * int((layer - 4) / 2)


## Controlled Endless-only HP scaling: fair early battles, smooth multi-cycle escalation, bounded growth in deep endless.
static func endless_enemy_max_hp(battle_num: int, encounter: GameTypes.EncounterType) -> int:
	var b := maxi(battle_num, 1)
	var raw_base: float
	if b <= 15:
		raw_base = 60.0 * pow(1.205, float(b - 1))
	else:
		var pivot := 60.0 * pow(1.205, 14.0)
		raw_base = pivot * pow(1.11, float(b - 15))
	var mult := 1.0
	match encounter:
		GameTypes.EncounterType.ELITE:
			mult = 1.5
		GameTypes.EncounterType.BOSS:
			mult = 2.2
	return mini(int(round(raw_base * mult)), 999999999)


## Controlled Endless-only ATK scaling: fair opener (25), then gradual steps (+5 every 6 battles) capped cleanly at 75.
static func endless_enemy_base_attack(battle_num: int) -> int:
	var b := maxi(battle_num, 1)
	if b <= 6:
		return 25
	var tier := int((b - 1) / 6)
	return mini(25 + 5 * tier, 75)


## Resolves the player hand texture path for a glove ID and gesture, falling back to bare_hands.
static func get_player_hand_texture_path(glove_id: String, gesture: GameTypes.Gesture) -> String:
	var glove_map: Dictionary = PLAYER_HAND_TEXTURE_PATHS.get(glove_id, PLAYER_HAND_TEXTURE_PATHS[DEFAULT_GLOVE_ID])
	var path: String = str(glove_map.get(gesture, ""))
	if path != "" and ResourceLoader.exists(path):
		return path
	var fallback_map: Dictionary = PLAYER_HAND_TEXTURE_PATHS[DEFAULT_GLOVE_ID]
	return str(fallback_map.get(gesture, ""))


## Loads the player hand texture for a glove ID and gesture, gracefully falling back to bare_hands.
static func get_player_hand_texture(glove_id: String, gesture: GameTypes.Gesture) -> Texture2D:
	var primary_map: Dictionary = PLAYER_HAND_TEXTURE_PATHS.get(glove_id, {})
	var primary_path: String = str(primary_map.get(gesture, ""))
	if primary_path != "" and ResourceLoader.exists(primary_path):
		var tex := load(primary_path) as Texture2D
		if tex != null:
			return tex
	var fallback_map: Dictionary = PLAYER_HAND_TEXTURE_PATHS[DEFAULT_GLOVE_ID]
	var fallback_path: String = str(fallback_map.get(gesture, ""))
	if fallback_path != "" and ResourceLoader.exists(fallback_path):
		return load(fallback_path) as Texture2D
	return null


## Returns the authoritative display tint color for a ring ID.
static func get_ring_color(ring_id: String) -> Color:
	return RING_COLORS.get(ring_id, Color("ffd24a"))


## Resolves the player hand ring overlay path for a gesture & finger ("" when intentionally omitted, e.g. Scissors + THUMB).
static func get_player_hand_ring_path(gesture: GameTypes.Gesture, finger_index: int) -> String:
	var gesture_map: Dictionary = PLAYER_RING_OVERLAY_PATHS.get(gesture, {})
	return str(gesture_map.get(finger_index, ""))


## Loads the player hand ring overlay texture for a gesture & finger, returning null safely if omitted or unavailable.
static func get_player_hand_ring_texture(gesture: GameTypes.Gesture, finger_index: int) -> Texture2D:
	var path := get_player_hand_ring_path(gesture, finger_index)
	if path == "" or not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
