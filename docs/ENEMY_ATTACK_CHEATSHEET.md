# Panduan & Cheat Sheet Pola Serangan Musuh — BARE HANDS

Dokumen ini disusun langsung dari analisis kode logika pertarungan BARE HANDS agar pemain memahami cara kerja setiap lawan, peluang gesturnya, efek khusus, kelemahan, serta strategi melawannya secara akurat.

**Keterangan Label di Dokumen Ini:**
- **GUARANTEED**: Perilaku pasti (100%) sesuai aturan kode.
- **CONDITIONAL**: Hanya aktif jika syarat tertentu terpenuhi (misalnya hasil kalah, gestur tertentu, atau kondisi giliran).
- **RANDOM**: Dipilih secara acak oleh sistem; tidak memiliki urutan tetap.
- **OBSERVED TENDENCY**: Kecenderungan peluang yang muncul akibat komposisi stok kantong musuh.
- **STRATEGY**: Rekomendasi taktis bagi pemain yang disimpulkan dari mekanik di atas.

---

## 1. Cara Kerja Sistem Dasar Semua Musuh

Sebelum menghadapi musuh tertentu, pahami aturan dasar yang berlaku untuk **seluruh 6 lawan** (`scripts/core/combat_engine.gd`):

1. **Kantong Stok Musuh (*Bag System*) — GUARANTEED**
   - Setiap musuh bertarung menggunakan "kantong" berisi sejumlah gestur tetap (`GameCatalog`, `scripts/data/game_catalog.gd`).
   - Saat sebuah gestur sudah dipakai musuh pada giliran tersebut, stoknya di kantong berkurang **1** (`bag[enemy_slot]["used"] = true`).
   - Panel kanan atas di arena menampilkan **sisa stok Batu, Gunting, Kertas, dan ikon `?` tertutup** di kantong musuh secara langsung (`_refresh_battle()` di `scripts/ui/main_prototype.gd`).
2. **Kapan Musuh Memilih Gestur — GUARANTEED**
   - Musuh **sudah mengunci langkahnya sebelum Anda menekan bel** (`prepare_next_turn()` berjalan di awal laga dan tiap akhir giliran).
   - **Artinya:** Mengubah-ubah pilihan atau mengulur waktu tidak mengubah langkah musuh di giliran itu, **tetapi** `Sarung Medis` dapat langsung membocorkan 1 gestur yang **pasti tidak dipilih** musuh di giliran aktif.
3. **Pengacakan di Dalam Kantong — RANDOM**
   - Kecuali **Si Cermin**, semua musuh mengambil 1 slot tersisa secara **acak seragam** (`_choose_enemy_slot()` di `combat_engine.gd:447-455`).
   - Musuh **tidak memiliki urutan serangan tetap** (mis. tidak ada pola "Batu-Batu-Kertas"). Peluang sebuah gestur keluar persis sama dengan jumlah stok tersisanya dibagi total sisa kantong.
4. **Isi Ulang Kantong (*Enrage*) — GUARANTEED**
   - Begitu seluruh isi kantong habis terpakai, kantong diisi ulang dari awal dan musuh mendapat **1 tumpukan Marah (`enrage_stacks += 1`)** yang menaikkan **ATK musuh sebesar +15 secara permanen** untuk sisa laga (`_fill_bag(true)` di `combat_engine.gd:417-422`).
   - Karena ATK meningkat +15 tiap kantong habis, laga yang terlalu lama membuat musuh jauh lebih mematikan.
5. **Penalti Kalah Memakai Kertas (Berlaku Lawan Siapa Saja) — CONDITIONAL**
   - Jika Anda **KALAH saat memakai Kertas**, **1 jari acak yang terbuka akan terkunci selama 1 giliran** (`_handle_player_lose()` di `combat_engine.gd:362-366`).
   - Jika Anda memakai **Cincin Kaca** pada jari yang terbuka saat kalah, cincin tersebut **pecah permanen** (`combat_engine.gd:355-359`).

> **Catatan Kemunculan Laga (`main_prototype.gd:524-534`):**
> - Laga Normal & Elite memilih secara acak dari **5 musuh reguler** tanpa mengulang musuh yang sama persis dua kali berturut-turut.
> - Laga Boss (tahap 3/3 setiap Lapisan Normal maupun setiap siklus Endless) **selalu melawan Hakim Dimensi**.
> - Endless Mode tidak memiliki musuh baru; ia memakai 6 musuh yang sama dengan HP, ATK dasar, dan jumlah Kutukan yang terus meningkat seiring jumlah laga (`game_catalog.gd:317-340`).

---

## 2. Tabel Perbandingan Cepat Semua Musuh

| Nama Musuh | Tipe | Komposisi Kantong Penuh | Kecenderungan Utama | Efek Khusus / Bahaya Utama | Kelemahan / Eksploitasi |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Si Pukul** (`bruiser`) | Reguler | **4 Batu**, 1 Gunting, 1 Kertas (6 slot) | Sangat berat ke **Batu (66,7%)** | Jika menang pakai **Batu**, giliran depan Anda **dilarang pakai Batu** | Hitung 1 Guntingnya; sisanya **Kertas** aman & dominan |
| **Si Penjahit** (`tailor`) | Reguler | 1 Batu, **4 Gunting**, 1 Kertas (6 slot) | Sangat berat ke **Gunting (66,7%)** | Jika menang lawan **Gunting/Kertas**, **mengunci 1 jari permanen** | Dominasi dengan **Batu**; kalah pakai Batu tidak mengunci jari |
| **Si Stempel** (`stamper`) | Reguler | 1 Batu, 1 Gunting, **4 Kertas** (6 slot) | Sangat berat ke **Kertas (66,7%)** | Serangan Anda `< 25% Max HP` **dipotong 50%** | Spam **Gunting** (trigger cincin 2x tembus ambang 25% HP) |
| **Si Cermin** (`mimic`) | Reguler | 2 Batu, 2 Gunting, 2 Kertas (6 slot) | **Meniru gestur terakhir Anda** | Tidak ada status khusus; mengunci diri lewat peniruan | **100% bisa diprediksi** sejak giliran 2 selama stoknya ada |
| **Si Penjudi** (`gambler`) | Reguler | 4 terlihat (min. 1 tiap jenis + 1 acak) + **2 `?` acak** (6 slot) | Acak dengan informasi tersembunyi | Saat **Seri**: damage ke musuh **x2, x4, x8...**, tapi damage masuk jadi **x1,5** | Perhatikan 4 stok terbuka; `Sarung Medis` tetap bisa mengintip `?` |
| **Hakim Dimensi** (`judge`) | **BOSS** | **3 Batu, 3 Gunting, 3 Kertas** (9 slot) | Seimbang; kantong besar (9 giliran sebelum Enrage) | Tiap **2 giliran (genap)**: 50% **membalik Segitiga** / 50% **memutus 1 jalur jadi Seri** | Giliran 1–2 aturan masih tetap; `Sarung Pesulap` & build Seri/Terbalik sangat kuat |

---

## 3. Analisis Mendalam Tiap Musuh

### A. Si Pukul (`bruiser`)
**Identitas Pertarungan:** Spesialis pukulan berat yang paling sering mengeluarkan **Batu** dan menghukum pemain yang mencoba melawannya memakai **Batu** juga saat ia menang.

**Pola Serangan (`game_catalog.gd:185`, `combat_engine.gd:423-455`):**
- **GUARANTEED (Komposisi Kantong):** 6 slot penuh berisi **4 Batu, 1 Gunting, 1 Kertas**.
- **RANDOM:** Pemilihan dari sisa stok di kantong bersifat acak murni.
- **OBSERVED TENDENCY:** Peluang keluar **Batu = 4/6 (66,7%)**, **Gunting = 1/6 (16,7%)**, **Kertas = 1/6 (16,7%)**. Begitu 1 Gunting dan 1 Kertasnya sudah keluar di giliran awal, semua stok tersisa adalah **100% Batu** hingga kantong habis.

**Mekanik Khusus (`combat_engine.gd:369-370`):**
- **CONDITIONAL:** Jika Si Pukul **menang memakai Batu** (yaitu Anda kalah saat memakai Gunting di aturan Normal), pada giliran berikutnya Anda **dilarang memilih Batu** selama 1 giliran (`forbidden_rock_turns = 1`).
- Jika ia menang memakai Gunting atau Kertas, atau hasil giliran Seri/Menang untuk Anda, larangan Batu **tidak** aktif.

**Kelemahan:**
- Hanya punya **1 Gunting** dan **1 Kertas** dalam satu siklus 6 giliran.
- Setelah 1 Guntingnya terlihat keluar, **Kertas Anda tidak bisa kalah lagi** sepanjang sisa kantong tersebut (paling buruk hanya Seri melawan 1 Kertasnya).

**STRATEGY (Strategi yang Disarankan):**
- **Awal kantong:** Gunakan **Kertas** jika Anda yakin menanggung risiko 16,7% bertemu Gunting (ingat: kalah memakai Kertas mengunci 1 jari acak 1 giliran), atau buka dengan **Batu** untuk mencoba menghabiskan/Seri aman tanpa risiko terkena larangan Batu.
- **Setelah Guntingnya keluar:** Tekan terus dengan **Kertas** untuk menang bersih atas tumpukan Batunya.
- **Kesalahan yang harus dihindari:** Memakai Gunting ketika stok Batu Si Pukul masih banyak—selain kalah HP, Anda langsung dilarang memakai Batu di giliran berikutnya.

**Tingkat Kesulitan:** **Mudah–Menengah.** Mudah diprediksi karena 2/3 kantongnya Batu, tetapi berisiko jika Anda ceroboh membuka Kertas berulang saat 1 Guntingnya belum keluar atau terkena *combo* penguncian Batu.

---

### B. Si Penjahit (`tailor`)
**Identitas Pertarungan:** Musuh tipe **Gunting** yang paling berbahaya bagi build cincin—sekali Anda kalah memakai Gunting atau Kertas, jari Anda dijahit terkunci permanen!

**Pola Serangan (`game_catalog.gd:193`, `combat_engine.gd:423-455`):**
- **GUARANTEED (Komposisi Kantong):** 6 slot penuh berisi **1 Batu, 4 Gunting, 1 Kertas**.
- **RANDOM:** Memilih slot tersisa secara acak seragam.
- **OBSERVED TENDENCY:** **66,7% (4/6)** stok awal adalah **Gunting**. Setelah 1 Batu dan 1 Kertasnya keluar, sisa kantongnya **100% Gunting**.

**Mekanik Khusus (`combat_engine.gd:371-375`):**
- **CONDITIONAL (Kunci Jari Permanen):** Setiap kali Anda **KALAH saat memilih Gunting atau Kertas**, Si Penjahit langsung **mengunci 1 jari acak yang masih terbuka hingga pertarungan berakhir** (`locked_duration = -1`).
- Jari yang terkunci permanen **tidak pernah memicu cincin** lagi di laga tersebut (sehingga kombinasi `Cincin Cermin` bisa ikut terputus jika jari perantaranya ikut mati!).
- **PENTING — CONDITIONAL (Pengecualian Batu):** Kalah saat Anda memakai **Batu** **TIDAK memicu jahitan permanen Si Penjahit**!

**Kelemahan:**
- **Batu** menang melawan 4/6 kantongnya (di aturan Normal) dan aman dari hukuman kunci permanen meskipun kebetulan bertemu 1 Kertasnya!
- Saat 1 Kertasnya sudah keluar dari kantong, **Batu** menjadi **100% tak terkalahkan** sepanjang sisa siklus kantong tersebut.

**STRATEGY (Strategi yang Disarankan):**
- **Batu adalah jawaban utama:** Baik di awal maupun akhir kantong, selalu prioritaskan **Batu** (di Segitiga Normal). Anda mendapat peluang menang 66,7%, dan bahkan saat 16,7% kalah melawan Kertas, **tidak ada jari Anda yang terkunci**.
- **Sinergi Sarung Tangan:** `Sarung Tinju` (Batu vs Batu Menang + Damage x2) dan `Sarung Besi` (Batu mengurangi damage kalah 50%) sangat menghancurkan Si Penjahit.
- **Kesalahan yang harus dihindari:** Memaksakan **Gunting** atau **Kertas** sebelum menguras stok Gunting/Batu lawan—satu kekalahan dengan Gunting/Kertas langsung merusak slot cincin Anda sampai akhir laga.

**Tingkat Kesulitan:** **Mudah jika pakai Batu, Berat bagi build bergantung Kertas/Gunting.** Jika seluruh strategi Anda bertumpu pada Gunting (`Telunjuk + Tengah`) dan Anda terkena Kutukan *Terbalik*, Si Penjahit bisa melumpuhkan jari Anda dengan cepat.

---

### C. Si Stempel (`stamper`)
**Identitas Pertarungan:** Tank birokrat berbasis **Kertas** yang memotong serangan kecil pemain menjadi setengahnya.

**Pola Serangan (`game_catalog.gd:201`, `combat_engine.gd:423-455`):**
- **GUARANTEED (Komposisi Kantong):** 6 slot penuh berisi **1 Batu, 1 Gunting, 4 Kertas**.
- **RANDOM:** Memilih slot tersisa secara acak seragam.
- **OBSERVED TENDENCY:** **66,7% (4/6)** stok awal adalah **Kertas**. Begitu 1 Batu dan 1 Gunting terpakai, seluruh sisa kantongnya adalah **Kertas**.

**Mekanik Khusus (`combat_engine.gd:305-306`):**
- **CONDITIONAL (Pemotong Damage Kecil):** Pada setiap kemenangan pemain, jika **total damage akhir** Anda **kurang dari 25% HP maksimum Si Stempel**, damage tersebut langsung **dipotong 50%** (`total *= 0.5`).
- Tidak ada efek tambahan saat Si Stempel menang atau seri (tetap ikuti aturan umum: kalau Anda kalah pakai Kertas, tetap kena kunci jari 1 giliran).

**Kelemahan:**
- Sangat lemah terhadap **Gunting** (menang melawan 4/6 kantongnya, hanya kalah dari 1 Batu).
- Karena **Gunting memicu seluruh cincin di `Telunjuk` dan `Tengah` sebanyak 2 kali (`finger_trigger_count == 2`)**, memasang cincin damage/mult terbaik di `Telunjuk` & `Tengah` memudahkan serangan Gunting menembus batas minimal `25% Max HP`.

**STRATEGY (Strategi yang Disarankan):**
- **Prioritaskan Gunting:** Setelah 1 Batu milik Si Stempel keluar, **Gunting tidak bisa kalah** selama sisa kantong.
- **Kejar ambang batas 25% HP:** Jangan mencicil pakai Batu/serangan kecil tanpa cincin di Lapisan tinggi (di mana 25% HP sangat besar); siapkan cincin flat/mult di **Telunjuk & Tengah**, atau gunakan simpanan **Seri (+1x multiplier per Seri)** / simpanan `Sarung Besi` (+20 Base ATK) agar sekali tembus langsung melewati 25% Max HP utuh.
- **Kesalahan yang harus dihindari:** Mengandalkan serangan kecil 15–30 damage saat HP Si Stempel sudah ratusan—serangan akan terus terpangkas setengah hingga kantongnya habis dan ia *Enrage* (+15 ATK).

**Tingkat Kesulitan:** **Menengah (bisa terasa sangat keras jika damage build rendah).** Jika gagal melewati ambang 25% Max HP atau terkena Kutukan *Lapis Baja* (-50% Base ATK), laga akan berjalan lambat dan memicu *Enrage* berkali-kali.

---

### D. Si Cermin (`mimic`)
**Identitas Pertarungan:** Peniru taktis dengan kantong seimbang yang **membaca langkah Anda sebelumnya**—sangat berbahaya bagi pemain yang asal klik, tetapi sepenuhnya bisa dikendalikan!

**Pola Serangan (`game_catalog.gd:210`, `combat_engine.gd:451-455`):**
- **GUARANTEED (Komposisi Kantong):** 6 slot seimbang penuh: **2 Batu, 2 Gunting, 2 Kertas**.
- **Giliran 1 — RANDOM:** Karena belum ada langkah sebelumnya (`player_last_gesture == -1`), pada giliran pertama Si Cermin memilih secara acak (peluang 33,3% masing-masing).
- **Giliran 2 dst. — CONDITIONAL / DETERMINISTIK:**
  - Selama **masih ada minimal 1 slot** di kantong saat ini yang cocok dengan **gestur terakhir Anda**, Si Cermin **PASTI (100%) memilih gestur terakhir Anda tersebut**!
  - Contoh (Segitiga Normal): Jika di Giliran 1 Anda bermain **Batu**, lalu stok Batu di kantong Si Cermin masih ada (`>= 1`), maka di **Giliran 2 Si Cermin PASTI mengeluarkan Batu**!
  - Begitu Anda menguras habis 2 stok suatu gestur (misalnya stok Batu jadi `0`) lalu Anda tetap bermain Batu, maka di giliran berikutnya tidak ada Batu yang bisa ditiru -> ia kembali memilih **RANDOM** dari gestur lain yang tersisa di kantong.

**Mekanik Khusus:**
- Tidak memiliki efek pasif pengunci jari, pemotong damage, atau larangan gestur. Satu-satunya kekuatannya adalah kemampuan meniru di `_choose_enemy_slot()`.
- **Interaksi Cincin Magnet (`combat_engine.gd:396`):** Cincin Magnet tidak pernah membuang slot yang sudah terpilih (`pending_enemy_slot`), sehingga tidak dapat membatalkan peniruan giliran aktif yang sudah diumumkan di `prepare_next_turn()`.

**Kelemahan (Sangat Dapat Dieksploitasi):**
- Anda dapat melakukan **rantai kontrol penuh (*Lock-in Chain*)** mulai giliran ke-2: setiap kali ia meniru gestur Anda dari giliran lalu, Anda **sudah tahu 100% apa yang akan keluar** dan tinggal memukulnya dengan counter!
- **Sinergi Sarung Tinju (`boxing`):** Karena `boxing` membuat **Batu vs Batu = MENANG**, memakai Batu di Giliran 1 memaksa Si Cermin mengeluarkan Batu di Giliran 2—lalu Anda tinggal menekan **Batu lagi** untuk menang gratis sambil memaksanya terus membuang stok Batunya!

**STRATEGY (Strategi yang Disarankan):**
- **Pola Tangga Counter (Segitiga Normal):**
  1. Giliran 1: Keluarkan gestur apa pun (mis. **Batu** — aman dari kunci Kertas).
  2. Giliran 2: Karena di Giliran 1 Anda pakai Batu, **Si Cermin PASTI pakai Batu** (kecuali kebetulan 1 Batunya habis di Giliran 1 dan 1 lagi terpakai... di kantong 2/2/2 paling tidak ada 1 Batu tersisa!). Balas dengan **Kertas** -> **Menang Pasti!**
  3. Giliran 3: Karena di Giliran 2 Anda pakai Kertas, kini **Si Cermin PASTI pakai Kertas**. Balas dengan **Gunting** -> **Menang Pasti (+ trigger 2x cincin)!**
  4. Giliran 4: Kini **Si Cermin PASTI pakai Gunting**. Balas dengan **Batu** -> **Menang Pasti!**
  - Terus putar langkah Anda **1 langkah di depan** langkah giliran lalu selama stok yang ditiru masih `>= 1`!
- **Kesalahan yang harus dihindari:** Mengulangi gestur yang sama dua kali berturut-turut tanpa `Sarung Tinju` (menyebabkan Seri tanpa guna atau kalah jika terkena *Terbalik*), atau lupa memeriksa apakah stok gestur terakhir Anda di kantong Si Cermin sudah mencapai `0`.

**Tingkat Kesulitan:** **Mudah begitu paham mekaniknya (Bisa berbalik jadi Sulit jika tidak memperhatikan riwayat gestur).** Pemain yang melacak 1 langkah terakhirnya bisa menang hampir tanpa menyentuh HP.

---

### E. Si Penjudi (`gambler`)
**Identitas Pertarungan:** Spesialis bluff berisiko tinggi yang menyembunyikan 2 dari 6 stoknya dan melipatgandakan taruhan tiap kali terjadi hasil Seri.

**Pola Serangan (`game_catalog.gd:218`, `combat_engine.gd:429-435`):**
- **GUARANTEED (Komposisi Kantong):** Total **6 slot**:
  - **4 slot terlihat:** terdiri dari minimal **1 Batu, 1 Gunting, 1 Kertas**, ditambah **1 slot terlihat tambahan acak** (jadi bisa 2 Batu + 1 Gunting + 1 Kertas, atau variasi lain).
  - **2 slot tertutup (`?`):** masing-masing diisi gestur acak independen saat kantong dibuat. Kedua `?` sudah ditentukan isinya oleh RNG saat itu juga (bisa sama atau berbeda).
- **RANDOM:** Pemilihan slot tiap giliran sepenuhnya acak dari 6 slot tersisa (peluang 1/6 tiap slot pada kantong penuh).

**Mekanik Khusus (`combat_engine.gd:324-326, 338, 347-350`):**
- **CONDITIONAL (Taruhan Seri Berlipat):**
  - Setiap hasil **SERI** melawan Si Penjudi mengalikan multiplier damage serangan pemain sebesar **x2** (`1x -> 2x -> 4x -> 8x`, berbeda dari musuh normal yang hanya `+1x`).
  - Pada saat yang sama, jika hasil **SERI** terjadi, **serangan Si Penjudi ke pemain mendapat pengali `x1.5`** (`gambler_damage_mult = 1.5`) hingga terjadi Menang atau Kalah.
  - **Penting dari kode:** `gambler_damage_mult = 1.5` **tidak** bertumpuk menjadi `2.25x` bila Seri terjadi berkali-kali—damage musuh tetap **1,5x**, sedangkan multiplier pemain terus berlipat `x2`, `x4`, `x8`! Keduanya kembali normal (`1x`) setelah ada pemenang.

**Kelemahan & Interaksi:**
- **Sarung Medis tetap menembus `?` (`combat_engine.gd:137-143`):** Kemampuan pasif `Sarung Medis` memeriksa gestur asli di balik slot terpilih *termasuk* jika slot tersebut berstatus `hidden` (`?`), lalu membocorkan 1 gestur yang **pasti tidak keluar** di giliran itu!
- Slot terlihat ke-4 memberi petunjuk probabilitas di awal kantong (misal: jika 4 slot terlihat menunjukkan `2 Gunting, 1 Batu, 1 Kertas, ? 2x`, maka Gunting minimal punya peluang `2/6` hingga `4/6`).

**STRATEGY (Strategi yang Disarankan):**
- Selalu baca angka stok terlihat terlebih dahulu sebelum menebak `?`.
- Jika baru saja terjadi **Seri** (tampak status taruhan `x1.5` di tooltip musuh), pilih gestur yang **risiko kekalahannya paling kecil** atau lindungi dengan **Batu + Sarung Besi** (-50% damage masuk), karena serangan x1,5 di Lapisan tinggi (mis. `30 x 1.5 = 45` atau `35 x 1.5 = 53`) bisa langsung menguras nyawa, namun kemenangan akan langsung menghasilkan damage besar `x2`!
- **Kesalahan yang harus dihindari:** Menganggap dua `?` pasti berisi gestur yang berbeda atau seimbang—keduanya diacak independen (`rng.randi_range(0, 2)`), jadi keduanya bisa saja sama-sama Gunting atau Batu.

**Tingkat Kesulitan:** **Menengah–Sulit.** Unsur acak dari 2 slot `?` dan hukuman kalah `1,5x` setelah Seri membuatnya lebih sulit ditebak dibanding musuh reguler lain.

---

### F. Hakim Dimensi (`judge`) — BOSS
**Identitas Pertarungan:** Boss tetap di akhir setiap Lapisan Normal maupun setiap 3 laga Endless Mode. Mengubah hukum permainan setiap 2 giliran dan memiliki kantong besar berisi 9 slot.

**Pola Serangan (`game_catalog.gd:226`, `combat_engine.gd:423-455`):**
- **GUARANTEED (Komposisi Kantong):** **9 slot penuh seimbang: 3 Batu, 3 Gunting, 3 Kertas** (`0` tertutup `?` secara bawaan).
- **RANDOM:** Memilih 1 dari 9 slot tersisa secara acak seragam setiap giliran.
- **OBSERVED TENDENCY:** Peluang awal rata 33,3% untuk tiap gestur. Karena totalnya 9 slot, Anda punya **9 giliran** sebelum Hakim Dimensi mengisi ulang kantong dan mendapat `+15 ATK` (*Enrage*), lebih panjang daripada 6 giliran musuh biasa.

**Mekanik Khusus (`combat_engine.gd:211-212, 403-415`):**
- **GUARANTEED (Jadwal Pemicuan):** Efek Boss **SELALU** aktif setiap akhir **giliran genap** (`turn_number % 2 == 0`, yaitu setelah adu giliran ke-2, ke-4, ke-6, dst., selama Hakim belum kalah).
- **RANDOM (Pemilihan Jenis Hukum — 50% / 50%):** Setiap kali aktif, Hakim memilih secara acak antara dua dekrit:
  1. **50% — Balik Segitiga (`"invert"`):** Memutar arah Segitiga Hukum (`Normal <-> Terbalik`) **DAN sekaligus menghapus/memulihkan jalur putus sebelumnya** (`broken_pair = []`).
  2. **50% — Patahkan Jalur (`"break_edge"`):** Memutus secara acak **1 dari 3 hubungan segitiga** (`Batu-Gunting`, `Gunting-Kertas`, atau `Kertas-Batu`). Adu antara kedua gestur yang jalurnya putus **dipaksa menjadi SERI**! Memutus jalur baru **menggantikan** jalur putus sebelumnya (hanya maksimal 1 jalur yang putus pada satu waktu) dan **tidak** membalik arah segitiga saat itu.

**Kelemahan & Eksploitasi:**
- **Giliran 1 & Giliran 2 stabil:** Efek pertama baru turun *sesudah* giliran ke-2 selesai! Manfaatkan 2 giliran awal ini untuk mendaratkan serangan besar sebelum aturan berubah.
- **Pengecekan LawDial sebelum tekan bel:** Setiap kali jalur putus muncul, `broken_edge` hanya mengubah **1 pasang** gestur menjadi Seri (bukan kekalahan). Perhatikan tanda ikon patah dan arah panah pada Roda Hukum (`LawDial`) di tengah layar sebelum menekan Bel!
- **Sinergi Item:**
  - `Sarung Pesulap` bisa membalik kembali Segitiga Hukum 1 kali saat Hakim Dimensi membaliknya pada momen krusial.
  - `Cincin Terbalik` (`x2 Mult` saat Segitiga Terbalik) dan `Cincin Pegas` (`x2.5 Mult` setelah Seri) sangat efektif memanfaatkan jalur putus dan kondisi Terbalik.

**STRATEGY (Strategi yang Disarankan):**
- **Selalu periksa `LawDial` setiap masuk giliran ganjil baru (3, 5, 7, ...):** Pastikan panah mengarah sesuai niat Anda dan tidak ada ikon jalur patah di antara pilihan Anda dan sisa stok terbanyak di kantong Hakim Dimensi.
- **Manfaatkan jalur putus sebagai alat penumpuk Seri:** Jika jalur yang putus mempertemukan pilihan Anda dengan stok terbanyak Hakim Dimensi, Anda bisa sengaja memancing **Seri** (`draw_multiplier +1`, mengaktifkan `Cincin Pegas` +2,5x, dan menyimpan `+20 Base ATK` jika memakai `Sarung Besi`) tanpa takut kalah di jalur itu!
- **Kesalahan yang harus dihindari:** Bermain cepat-cepat di giliran ke-3 atau ke-5 mengira arah panah masih sama seperti giliran sebelumnya—kekalahan akibat lupa cek Segitiga Terbalik adalah penyebab paling sering nyawa pecah di Boss.

**Tingkat Kesulitan:** **Sulit.** HP Boss jauh lebih tinggi (`x2,2` HP dasar), kantong seimbang (tidak punya gestur mayoritas untuk dieksploitasi di awal), dan perubahan aturan tiap 2 giliran memaksa adaptasi terus-menerus.

---

## 4. Pengaruh Kutukan (*Curses*) Terhadap Pola Musuh

Di Lapisan lebih tinggi dan Endless Mode, musuh dapat membawa 1–3 Kutukan (`scripts/ui/main_prototype.gd:537-556`, `game_catalog.gd:239-246`). Perhatikan efeknya terhadap pembacaan pola musuh:

- **Kabut (`fog`) — GUARANTEED:** Menyembunyikan separuh stok yang belum tertutup menjadi `?` (`floor(bag.size() * 0.5)`).
  - Pada musuh biasa (6 slot): **3 slot** menjadi `?`.
  - Pada Hakim Dimensi (9 slot): **4 slot** menjadi `?`.
  - **Interaksi Khusus Si Penjudi:** Karena 2 slot sudah `?` sejak awal, `fog` mengambil separuh dari *sisa kantong total* (`3` dari `4` slot terlihat) -> **5 dari 6 slot menjadi `?`**! Dalam kondisi ini hanya tersisa 1 petunjuk terlihat; `Sarung Medis` menjadi jauh lebih berharga.
- **Terbalik (`inverted`) — GUARANTEED:** Segitiga Hukum mulai dalam posisi Terbalik sepanjang laga (Hakim Dimensi tetap dapat membaliknya di giliran genap).
- **Berbisa (`venomous`) — CONDITIONAL:** Memberi **15 damage langsung** ke pemain setiap kali kantong musuh diisi ulang (*Enrage*). Musuh ber-kantong 6 slot (reguler) lebih cepat memicu racun ini dibanding Hakim Dimensi (9 slot).
- **Kaku (`stiff`) — GUARANTEED:** Mengunci 1 jari acak secara permanen sejak giliran 1 (waspada jika bertemu Si Penjahit yang bisa mengunci lebih banyak jari lagi).
- **Lapis Baja (`steel_plate`) — GUARANTEED:** Memotong `base_dmg` sebesar 50% (membuat `Si Stempel` jauh lebih keras ditembus tanpa cincin flat/multiplier kuat).
- **Purba (`ancient`) — GUARANTEED:** Mematikan seluruh efek Sarung Tangan (termasuk radar `Sarung Medis` dan tombol balik `Sarung Pesulap`).

---

## 5. Kesalahan Umum & Cara Menghindarinya

1. **Menebak buta tanpa melihat sisa stok kantong:** Selalu lirik daftar stok di kanan atas. Ketika satu jenis gestur tersisa `0`, musuh (kecuali tertutup `?`) **tidak mungkin** mengeluarkannya.
2. **Terlalu sering memakai Kertas saat masih ada risiko kalah:** Kalah memakai Kertas mengunci 1 jari acak selama 1 giliran (dan memecahkan `Cincin Kaca`). Jika peluang kalah masih ada, pertimbangkan `Batu` atau `Gunting` tergantung isi kantong.
3. **Membiarkan musuh mengisi ulang kantong berkali-kali:** Setiap pengisian ulang menaikkan ATK musuh **+15 permanen**. Gunakan `Gunting` (2x trigger cincin `Telunjuk` & `Tengah`) atau `Kertas` (5 jari aktif) saat peluang menang aman untuk menghemat jumlah giliran.
4. **Melawan Si Penjahit dengan Gunting/Kertas:** Setiap kalah pakai Gunting/Kertas mengunci 1 jari permanen hingga akhir laga—pakai **Batu** sebanyak mungkin.
5. **Melupakan jadwal giliran genap Hakim Dimensi:** Efek terjadi setelah giliran **2, 4, 6, 8...** selesai. Selalu cek arah panah `LawDial` sebelum membunyikan bel di giliran ganjil!

---

## 6. Cheat Sheet Cepat Saat Pertarungan

> **Checklist 3 Detik Sebelum Menekan Bel (`[SPASI]`):**
> 1. **Cek `LawDial`:** Normal atau Terbalik? Ada jalur yang putus (Seri paksa)? *(Khususnya tiap habis giliran genap vs Hakim Dimensi!)*
> 2. **Cek Stok Kanan Atas:** Gestur apa yang paling banyak? Adakah stok yang sudah `0`?
> 3. **Cek Identitas Lawan:**
>    - **Si Pukul** -> Utamakan **Kertas** begitu 1 Guntingnya keluar (hindari kalah Gunting -> dilarang Batu).
>    - **Si Penjahit** -> Spam **Batu**! Kalah dengan Batu aman dari kunci jari permanen.
>    - **Si Stempel** -> Spam **Gunting** dan pastikan damage tembus `>= 25% Max HP`.
>    - **Si Cermin** -> Ingat langkah giliran lalu Anda; ia **PASTI meniru** jika stoknya masih `>= 1` -> pasang counternya!
>    - **Si Penjudi** -> Baca 4 stok terlihat, waspadai kalah setelah Seri (**ATK x1,5**).
>    - **Hakim Dimensi** -> Ngebut di giliran 1–2; di giliran 3, 5, 7... cek arah Segitiga & jalur patah sebelum tekan bel.
> 4. **Cek Radar `Sarung Medis` (jika dipakai):** Satu gestur sudah dijamin *tidak* keluar—cukup kalahkan/seri terhadap 2 kemungkinan sisanya.

---

## 7. Hal yang Bersifat Acak / Tidak Bisa Dipastikan dari Kode

Untuk menjaga keakuratan informasi, poin berikut secara sadar **tidak diklaim sebagai pola pasti** karena memang bergantung pada RNG saat laga berjalan:
- Urutan pasti slot keluarnya gestur dari dalam kantong untuk Si Pukul, Si Penjahit, Si Stempel, Si Penjudi, dan Hakim Dimensi (dipilih acak dari sisa stok melalui `rng.randi_range`).
- Isi spesifik dari 2 slot `?` milik Si Penjudi maupun slot yang tertutup Kutukan Kabut (`fog`).
- Pilihan antara *Balik Segitiga* (`50%`) atau *Putus Jalur* (`50%`), serta sisi segitiga mana yang diputus oleh Hakim Dimensi di giliran genap.
- Jari mana yang terkunci secara acak oleh penalti kalah Kertas, kemampuan Si Penjahit, maupun Kutukan Kaku (`stiff`).
