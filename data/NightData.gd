class_name NightData
extends RefCounted

# Story spine for Warnet Angker 2009.
# Each night carries: chapter tag, customers, mIRC messages/replies, CCTV note,
# one optional memory fragment (exploration clue) and the case-board theory.

static func get_night_config(night: int) -> Dictionary:
	match night:
		1:
			return {
				"chapter": "BAB 1 · SHIFT PERTAMA",
				"title": "MALAM 1: SHIFT PERTAMA",
				"subtitle": "Warnet Jaya Net - 14 Oktober 2009",
				"target_money": 15000,
				"customers": [
					{
						"id": "rizky",
						"name": "Rizky (Anak SMA)",
						"pc": 2,
						"fee": 6000,
						"needs_repair": false,
						"dialogue": [
							"Bang, paket malam 3 jam ya. PC 2 aja.",
							"Eh bang, tadi di Jl. Melati rame banget ada apaan ya? Katanya ada mobil ngebut..."
						],
						"history": [
							"friendster.com/rizky_anak_gaul",
							"pb.gemscool.com/download-patch",
							"kaskus.us/thread/berita-tabrakan-jl-melati-malam-ini"
						],
						"clue_id": ""
					},
					{
						"id": "sari",
						"name": "Mbak Sari (Mahasiswi)",
						"pc": 5,
						"fee": 9000,
						"needs_repair": true,
						"dialogue": [
							"Mas, PC 5 internetnya putus nyambung nih, saya lagi ngejar deadline skripsi.",
							"Tolong cek kabel atau benerin PC 5 dulu ya mas, nanti saya bayar lebih."
						],
						"history": [
							"google.co.id/search?q=contoh+bab+4+skripsi",
							"blogger.com/tips-begadang-sehat",
							"youtube.com/watch?v=kangen-band-2009"
						],
						"clue_id": ""
					}
				],
				"mirc_messages": [
					{"sender": "Boss_Jaya", "text": "Jangan lupa bersihin meja. Dan INGAT: PC 13 rusak, jangan pernah dinyalain."},
					{"sender": "anon_2009", "text": "Selamat datang kembali di 14 Oktober 2009. Kamu ingat kenapa malam ini hujan?"}
				],
				"mirc_replies": [
					{"label": "Siapa ini? Jangan bercanda.", "text": "Siapa ini? Jangan bercanda.", "response": "Aku juga pernah duduk di kursimu. Dulu, sebelum semuanya jadi hujan."},
					{"label": "Maksudnya apa soal tahun 2009?", "text": "Maksudnya apa soal tahun 2009?", "response": "Cek tanggal di struk meja kasir. Hitung sudah berapa lama hujan ini turun."}
				],
				"cctv_note": "CAM 03 (Pojok Belakang): PC 13 dalam keadaan mati dan tersegel lakban kuning.",
				"case_theory": "TEORI AKTIF: PC 13 berhantu. Ada penunggu yang tidak suka warnet ini ramai.",
				"memory_fragment": {
					"id": "struk",
					"title": "Struk Billing 14/10/2009",
					"text": "Struk thermal dari mesin kasir:\n'14/10/2009  23:45  PC 13  Rp 0'\n\nPC 13 tidak pernah dipakai. Tapi tintanya masih basah...",
					"prompt": "[E] Baca struk di meja operator",
					"pos": Vector3(1.55, 1.02, 4.02),
					"color": "#F5B547"
				},
				"event": "none"
			}
		2:
			return {
				"chapter": "BAB 2 · SINYAL HILANG",
				"title": "MALAM 2: SINYAL HILANG",
				"subtitle": "Warnet Jaya Net - 01:15 WIB",
				"target_money": 20000,
				"customers": [
					{
						"id": "hendra",
						"name": "Pak Hendra (Jas Hujan)",
						"pc": 4,
						"fee": 10000,
						"needs_repair": false,
						"dialogue": [
							"Saya cuma sebentar... cuma mau lihat apakah kamu masih di sini.",
							"Jangan terlalu keras memaksakan diri. Nanti kepalamu sakit lagi."
						],
						"history": [
							"rsharapanbangsa.co.id/jadwal-besuk-icu",
							"forumkesehatan.id/berapa-lama-pasien-koma-bisa-bertahan",
							"berita-hukum.id/kasus-tabrak-lari-2009"
						],
						"clue_id": ""
					},
					{
						"id": "dito",
						"name": "Dito (Bocil Warnet)",
						"pc": 1,
						"fee": 10000,
						"needs_repair": true,
						"dialogue": [
							"BANG! LAG PARAH BANG! PING MERAH TERUS!",
							"Router di pojok sana kayaknya kesenggol hantu deh bang, benerin dong!"
						],
						"history": [
							"y8.com/games/stickman",
							"cheat-ayodance-terbaru-2009.blogspot.com",
							"kaskus.us/supranatural/warnet-angker"
						],
						"clue_id": ""
					}
				],
				"mirc_messages": [
					{"sender": "dokter_jaga", "text": "Tekanan darah stabil. Tapi pasien masih menolak membuka mata."},
					{"sender": "Boss_Jaya", "text": "Abaikan chat aneh di mIRC, paling bocah iseng. Fokus kejar target billing!"}
				],
				"mirc_replies": [
					{"label": "Dokter jaga? Pasien siapa?", "text": "Dokter jaga? Pasien siapa?", "response": "Kamu tahu jawabannya. Kamu cuma belum mau mengingatnya."},
					{"label": "Ini warnet, bukan rumah sakit.", "text": "Ini warnet, bukan rumah sakit.", "response": "Kalau begitu kenapa ada suara detak jantung dari speaker PC 13?"}
				],
				"cctv_note": "CAM 03 (ANOMALI): Di kamera, layar PC 13 tampak menyala biru redup... padahal di ruangan mati total.",
				"case_theory": "TEORI AKTIF: Pelanggan malam ini bukan manusia biasa. Mereka mengincar PC 13.",
				"memory_fragment": {
					"id": "foto",
					"title": "Foto Ruang ICU",
					"text": "Foto keluarga di koridor rumah sakit. Wajah pasien di ranjang disensor tinta hitam.\n\nTulisan di belakang foto:\n'Ruang 304 - jangan menyerah, Nak.'",
					"prompt": "[E] Lihat foto di dinding depan",
					"pos": Vector3(1.6, 1.75, 6.95),
					"color": "#22D3EE"
				},
				"event": "router_down"
			}
		3:
			return {
				"chapter": "BAB 3 · GAMER YANG TAK PULANG",
				"title": "MALAM 3: GAMER YANG TAK PULANG",
				"subtitle": "Warnet Jaya Net - 02:40 WIB",
				"target_money": 25000,
				"customers": [
					{
						"id": "aldi",
						"name": "Aldi (Gamer Misterius)",
						"pc": 7,
						"fee": 15000,
						"needs_repair": false,
						"dialogue": [
							"Bro... lu sadar nggak sih udah berapa lama lu jaga warnet ini?",
							"Di luar udah bukan tahun 2009 lagi. Semua orang nungguin lu log out."
						],
						"history": [
							"detik.com/news/peringatan-10-tahun-tragedi-melati",
							"arsip-memori.local/kenapa-otak-menciptakan-ruang-aman",
							"steam-backup/note: BANGUN_SEKARANG"
						],
						"clue_id": ""
					},
					{
						"id": "wati",
						"name": "Ibu Wati",
						"pc": 3,
						"fee": 10000,
						"needs_repair": true,
						"dialogue": [
							"Nak... tolong cek PC 3, layarnya berkedip terus.",
							"Ibu cuma mau nitip pesan: apa pun yang terjadi malam itu, kamu tidak sendirian."
						],
						"history": [
							"polri.go.id/arsip/kecelakaan-jl-melati-14-oktober-2009",
							"psikologi.id/trauma-amnesia-pasca-kecelakaan"
						],
						"clue_id": ""
					}
				],
				"mirc_messages": [
					{"sender": "SYSTEM", "text": "[PERINGATAN] MCB Listrik utama terputus. Nyalakan kembali panel breaker di dinding belakang!"},
					{"sender": "anon_2009", "text": "Listrik di kepalamu mulai melemah. Segel PC 13 hampir terbuka."}
				],
				"mirc_replies": [
					{"label": "Kalian siapa sebenarnya?", "text": "Kalian siapa sebenarnya?", "response": "Orang-orang yang menunggumu di luar sana. Setiap malam, tanpa absen."},
					{"label": "Aku mau pulang.", "text": "Aku mau pulang.", "response": "Bagus. Itu kalimat pertama yang jujur darimu sejak 2009."}
				],
				"cctv_note": "CAM 01: Tampak bayangan berdiri di belakang kursi operator, lalu menghilang saat lampu berkedip.",
				"case_theory": "TEORI AKTIF: Ada yang sengaja memutus listrik agar PC 13 menyala sendiri.",
				"memory_fragment": {
					"id": "kaset",
					"title": "Kaset CCTV Bertanda",
					"text": "Kaset VHS berlabel:\n'CAM 03 / 14-10-2009 / 23:45'\n\nIni bukan inventaris warnet. Labelnya ditulis tangan, tintanya terlihat seperti darah kering.",
					"prompt": "[E] Periksa kaset di rak router",
					"pos": Vector3(-4.25, 1.3, -5.35),
					"color": "#A78BFA"
				},
				"event": "power_out"
			}
		4:
			return {
				"chapter": "BAB 4 · STRUK TANPA TANGGAL",
				"title": "MALAM 4: STRUK TANPA TANGGAL",
				"subtitle": "Warnet Jaya Net - ??:?? WIB",
				"target_money": 0,
				"customers": [
					{
						"id": "hendra_4",
						"name": "Pak Hendra",
						"pc": 4,
						"fee": 0,
						"needs_repair": false,
						"dialogue": [
							"Ini bukan uang billing. Ini bukti bahwa kami tidak pernah meninggalkanmu.",
							"Baca baik-baik sebelum segel PC 13 terbuka besok malam."
						],
						"history": [
							"ICU_RUANG_304 // STATUS: KOMA BERKEPANJANGAN",
							"PENGUNJUNG: KELUARGA & SAKSI LAKA JL. MELATI"
						],
						"clue_id": "STRUK RUANG ICU: Pasien dirawat sejak 14 Okt 2009 akibat benturan hebat di Jl. Melati."
					},
					{
						"id": "wati_4",
						"name": "Ibu Wati",
						"pc": 3,
						"fee": 0,
						"needs_repair": false,
						"dialogue": [
							"Ibu tahu kamu takut menghadapi dunia nyata setelah kejadian itu...",
							"Tapi kamu berhak bangun dan melanjutkan hidupmu, Nak."
						],
						"history": [
							"SURAT_UNTUK_OPERATOR.txt",
							"\"Kami sudah memaafkanmu. Berhentilah menghukum dirimu di tahun 2009.\""
						],
						"clue_id": "SURAT MAAF KELUARGA KORBAN: Keluarga korban kecelakaan Jl. Melati sudah memaafkanmu."
					},
					{
						"id": "rizky_4",
						"name": "Rizky",
						"pc": 2,
						"fee": 0,
						"needs_repair": false,
						"dialogue": [
							"Gue saksi di trotoar malam itu, bang. Lu banting stir buat ngehindarin anak kecil.",
							"Lu bukan penjahat. Nyalain PC 13 besok malam, lihat rekaman aslinya."
						],
						"history": [
							"DASHCAM_MELATI_2345.avi -> LOCKED ON PC 13",
							"SAKSI_MATA: PENGEMUDI SEDAN MENGHINDARI ANAK MENYEBERANG"
						],
						"clue_id": "FOTO DASHCAM RUSAK: Kamu membanting stir untuk menyelamatkan anak kecil di Jl. Melati."
					}
				],
				"mirc_messages": [
					{"sender": "Ibu", "text": "Nak... kalau kamu dengar suara monitor ini, tolong bangun ya. Kami semua di sini."},
					{"sender": "PC_13", "text": "Segel pelindung mulai terbuka. Satu malam lagi."}
				],
				"mirc_replies": [
					{"label": "Aku bukan korban... aku penyebabnya?", "text": "Aku bukan korban... aku penyebabnya?", "response": "Kamu mengerem. Kamu membanting stir. Kamu bukan penyebabnya, kamu korban yang menyelamatkan orang lain."},
					{"label": "Aku takut bangun.", "text": "Aku takut bangun.", "response": "Kami tetap di sini sampai kamu siap. Bangun pelan-pelan saja."}
				],
				"cctv_note": "SEMUA KAMERA: Suara mesin detak jantung terdengar samar dari speaker warnet.",
				"case_theory": "TEORI BARU: PC 13 bukan hantu. Ini arsip rekaman kecelakaan Jl. Melati, 14 Oktober 2009.",
				"memory_fragment": {
					"id": "gelang",
					"title": "Gelang Pasien",
					"text": "Gelang rumah sakit:\nNAMA [TERHAPUS]\nRUANG 304\nMASUK 14/10/2009\nGOLDAR B+\n\nUkurannya pas di pergelangan tanganmu.",
					"prompt": "[E] Ambil gelang di dekat panel MCB",
					"pos": Vector3(-1.0, 1.2, -6.85),
					"color": "#F45B69"
				},
				"event": "heartbeat"
			}
		5:
			return {
				"chapter": "BAB 5 · PC NOMOR 13",
				"title": "MALAM 5: PC NOMOR 13",
				"subtitle": "Ruang Memori Bawah Sadar - 23:45 WIB",
				"target_money": 0,
				"customers": [],
				"mirc_messages": [
					{"sender": "PC_13", "text": "Segel terbuka. Berjalanlah ke PC 13 di pojok belakang dan tekan [E] untuk menyalakannya."},
					{"sender": "SYSTEM", "text": "File ditemukan: REC_2009_MELATI.avi — Siap diputar."}
				],
				"mirc_replies": [],
				"cctv_note": "TIDAK ADA SINYAL. Hanya PC 13 yang menyala di sudut ruangan.",
				"case_theory": "KEBENARAN: Warnet ini ruang pemulihan memori. Keluarga korban menunggumu bangun.",
				"event": "pc13_unlock"
			}
		_:
			return {}
