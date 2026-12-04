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


static func _ensure_init() -> void:
	if _initialized:
		return
	_initialized = true

	for g in [
		GloveDef.new("bare_hands", "Tangan Kosong", "Pucat / Monokrom", "+2 Koin tiap menang adu suit.", "+10 Base Damage."),
		GloveDef.new("boxing", "Sarung Tinju", "Merah Menyala", "+5 Base Damage semua gestur.", "x2 Total Damage; Batu vs Batu dihitung Menang."),
		GloveDef.new("iron", "Sarung Besi", "Biru Metalik", "Tiap Seri, simpan +20 Base Damage untuk serangan menang berikutnya.", "Jika kalah pakai Batu, damage masuk berkurang 50%."),
		GloveDef.new("medic", "Sarung Medis", "Putih & Toska", "Mengungkap 1 gestur yang pasti tidak keluar giliran ini. Menang pakai Kertas 3x dalam satu laga memulihkan +20 HP.", "Menang pakai Batu memulihkan +10 HP."),
		GloveDef.new("magician", "Sarung Pesulap", "Ungu & Emas", "Tangan Kanan bisa memutar Segitiga Hukum (1x per laga) sebelum menggebrak bel.", "Jika menang pakai Batu saat Segitiga Terbalik, hasilkan x2 Total Damage."),
	]:
		_gloves[g.id] = g

	for r in [
		RingDef.new("coal", "Cincin Batu Bara", GameTypes.RingCategory.FLAT, 6, "+15 Damage."),
		RingDef.new("needle", "Cincin Jarum", GameTypes.RingCategory.FLAT, 7, "+20 Damage jika dipasang di Telunjuk atau Tengah."),
		RingDef.new("gold", "Cincin Emas", GameTypes.RingCategory.ECONOMY, 8, "+3 Koin. Tambah +2 Damage per Koin yang dimiliki."),
		RingDef.new("ember", "Cincin Bara Api", GameTypes.RingCategory.SCALING, 8, "Dapat +5 Damage permanen tiap kali menang."),
		RingDef.new("mirror", "Cincin Cermin", GameTypes.RingCategory.TRIGGER, 9, "Meniru efek cincin di sebelah kirinya."),
		RingDef.new("nail", "Cincin Paku", GameTypes.RingCategory.ADD_MULT, 7, "+2 Mult."),
		RingDef.new("tense", "Cincin Tegang", GameTypes.RingCategory.ADD_MULT, 8, "+3 Mult jika HP nyawa aktif <= 25, atau +5 Mult di Nyawa terakhir."),
		RingDef.new("chain", "Cincin Rantai", GameTypes.RingCategory.ADD_MULT, 8, "+1 Mult untuk tiap jari terbuka di sebelah kirinya."),
		RingDef.new("glass", "Cincin Kaca", GameTypes.RingCategory.MUL_MULT, 9, "x2 Total Mult, hancur jika kalah saat jari ini terbuka."),
		RingDef.new("spring", "Cincin Pegas", GameTypes.RingCategory.MUL_MULT, 9, "x2.5 Total Mult jika menang tepat setelah hasil Seri."),
		RingDef.new("inverted_ring", "Cincin Terbalik", GameTypes.RingCategory.MUL_MULT, 10, "x2 Total Mult selama Segitiga Hukum Terbalik."),
		RingDef.new("magnet", "Cincin Magnet", GameTypes.RingCategory.TACTICAL, 8, "30% peluang membuang 1 gestur acak dari kantong musuh setelah giliran selesai."),
	]:
		_rings[r.id] = r

	for e in [
		EnemyDef.new("bruiser", "Si Pukul", false, 4, 1, 1, 0, "Jika menang pakai Batu, giliran depan pemain dilarang pakai Batu.", {
			"intro": ["Tangan kecil. Gampang patah.", "Siapin plester, bocah!", "Satu tinju cukup buatmu.", "Jangan kedip, nanti pingsan!"],
			"poke": ["Jangan sentuh!", "Mau patah jarimu?!", "Berani colek, ku-geprek!", "Heh, nyari masalah?"],
			"win": ["Kena telak, haha!", "Keras kan batuku?", "Tulangmu bunyi tuh!", "Lemah banget tangkisanmu!"],
			"hurt": ["Cih... lumayan juga!", "Baru pemanasan, jangan senang!", "Sial, licin banget tanganmu!", "Aw! Kurang ajar!"],
			"draw": ["Seri? Nggak seru!", "Tahan juga kau...", "Ayo adu lagi, jangan kabur!"],
			"enrage": ["Stok penuh! Siap kuhancurkan!", "Sekarang aku serius!"],
		}),
		EnemyDef.new("tailor", "Si Penjahit", false, 1, 4, 1, 0, "Jika menang lawan Gunting/Kertas, mengunci 1 jari hingga laga selesai.", {
			"intro": ["Jari rapi... boleh kupotong?", "Jarumku sudah menunggu.", "Akan kujahit mulutmu juga.", "Boleh kuukur ukuran jarimu?"],
			"poke": ["Hati-hati, ujungnya tajam.", "Jangan gerak saat diukur.", "Mau kutusuk jarum?", "Tanganku bukan buat dicolek."],
			"win": ["Krek. Beres satu.", "Jahitan yang rapi, bukan?", "Benang merahnya cocok untukmu.", "Kena guntingku juga akhirnya!"],
			"hurt": ["Aduh! Kainku sobek!", "Kasar sekali gayamu...", "Nanti kubalas dua kali lipat.", "Cih... merusak polaku!"],
			"draw": ["Pola kita sama? Menarik.", "Belum selesai kuukur...", "Imbang... untuk sementara."],
			"enrage": ["Benang baru terpasang~", "Saatnya jahitan kedua!"],
		}),
		EnemyDef.new("stamper", "Si Stempel", false, 1, 1, 4, 0, "Serangan di bawah 25% HP maksnya dipotong 50%.", {
			"intro": ["Dokumen tidak lengkap.", "Ajukan permohonan kalahmu.", "Loket hanya menerima kekalahan.", "Isi formulir A-3 sebelum main."],
			"poke": ["Dilarang menyentuh petugas!", "Pelanggaran pasal 4 ayat 2.", "Tanda tangan dulu sebelum colek.", "Itu tindakan tidak sah!"],
			"win": ["DITERIMA: Kekalahanmu!", "Stempel merah untukmu.", "Permohonan hidupmu ditolak.", "Cap sah! Giliranmu tumbang."],
			"hurt": ["Revisi... butuh revisi!", "Aduh! Tintaku tumpah!", "Laporan ini tidak valid!", "Berani mengotori berkasku!"],
			"draw": ["Status pending. Ulangi.", "Berkas sama, proses ulang.", "Hasil seri. Antre lagi."],
			"small_hit": ["Ditolak.", "Terlalu lemah. Ditolak!", "Tidak memenuhi syarat minimal!"],
			"enrage": ["Formulir cadangan dibuka!", "Peraturan diperketat!"],
		}),
		EnemyDef.new("mimic", "Si Cermin", false, 2, 2, 2, 0, "Selama masih ada di stok, selalu meniru gestur terakhir pemain.", {
			"intro": ["Tunjukkan tanganmu dulu.", "Aku hanya bayanganmu...", "Tebak, siapa yang asli?", "Kaca tidak pernah berbohong."],
			"poke": ["Menyentuh kaca bisa pecah...", "Apa kau menyentuh dirimu sendiri?", "Dingin kan?", "Hihi... jangan tekan keras-keras."],
			"win": ["Hihi... aku lebih cepat!", "Bayanganmu jauh lebih kuat.", "Ketahuan gerakmu!", "Kau kalah dari dirimu sendiri."],
			"hurt": ["Retak... sedikit retak!", "Berani melukai pantulanmu!", "Khh... cerminku terguncang!", "Sakit... tapi aku masih melihatmu."],
			"draw": ["Sama persis.", "Gerakanmu sudah kubaca.", "Kita masih seirama~", "Pantulan sempurna!"],
			"enrage": ["Cermin kembali utuh!", "Pantulan baru dimulai~"],
		}),
		EnemyDef.new("gambler", "Si Penjudi", false, 1, 1, 1, 2, "4 stok terlihat (min. 1 tiap gestur) + 2 stok tertutup (?). Saat Seri, taruhan damage ke musuh x2, tapi damage masuk ke pemain x1.5.", {
			"intro": ["2 stok [?] ku acak—Batu, Gunting, atau Kertas!", "Berani nebak isi 2 tangan [?] rahasiaku?", "Hati-hati kalau Seri, taruhannya ikut naik!", "Dua stok [?] masih misteri. Ayo tebak!"],
			"poke": ["Eits, jangan ngintip tanganku yang tertutup!", "Dua (?) itu bisa Batu, Gunting, atau Kertas~", "Colek terus? Taruhan seri bisa sakit lho.", "Santai bos, tebak aja sisa tanganku!"],
			"win": ["Kena tipu bluff-ku! HP-mu melayang!", "Haha! Nggak nyangka sama tangan (?) ya?", "Tebakanmu meleset, seranganku telak!", "Taruhanku menang kali ini!"],
			"hurt": ["Whoa, tebakan yang jitu!", "Sial, isi tanganku ketebak juga!", "Beruntung banget kau... awas nanti!", "Aduh! Kena pukul telak kali ini."],
			"draw": ["SERI! Damage ke aku x2, tapi ke kamu x1.5!", "Taruhan naik! Putaran depan makin sakit!", "Seri! Berani adu di taruhan tinggi?", "Dua kali lipat buatku, 1.5x buatmu! Lagi!"],
			"enrage": ["Stok tangan diisi ulang + 2 misteri (?) lagi!", "Putaran baru! Dua tanganku kembali tertutup."],
		}),
		EnemyDef.new("judge", "Hakim Dimensi", true, 3, 3, 3, 0, "Tiap 2 giliran memutar balik Segitiga Hukum atau memutus 1 jalur jadi Seri paksa.", {
			"intro": ["Hukum dasar berlaku di sini.", "Aku penentu menang dan kalah.", "Di hadapan hukum, semua tunduk.", "Patuhi Segitiga atau tumbang."],
			"poke": ["Penghinaan terhadap pengadilan!", "Kau menyentuh sang Hakim?", "Berani sekali tangan fana itu.", "Ketertiban harus dijaga."],
			"win": ["Putusan: Bersalah!", "Hukuman dijatuhkan!", "Logikamu gagal di ruang ini.", "Kebenaran ada di tanganku."],
			"hurt": ["Khh... celah dalam hukumku!", "Pelanggaran tak terduga...", "Menarik... kau menembus putusanku.", "Jangan besar kepala dulu."],
			"draw": ["Keseimbangan tetap terjaga.", "Hukum belum memihak siapa pun.", "Jalan buntu di pengadilan ini."],
			"invert": ["Aturan berubah.", "Segitiga kubalik arahnya!", "Kini yang lemah berkuasa!"],
			"break_edge": ["Satu jalur kupatahkan!", "Hubungan itu kututup paksa!", "Adu ini tak lagi berlaku."],
			"enrage": ["Dekret baru telah turun!", "Hukumku semakin ketat!"],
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
