# STORY OUTLINE - WARNET ANGKER 2009: SHIFT MALAM

Dokumen ini menurunkan ide dari `ide-game-story-plottwist.txt` (konsep #1) menjadi
struktur 5 bab yang dipakai di `data/NightData.gd`. Isinya: beat cerita, clue wajib,
fragmen memori opsional, red herring, dan aturan foreshadowing.

## Premis

Pemain adalah operator warnet shift malam di Jaya Net, 14 Oktober 2009. Warnet tampak
berhantu: PC 13 tersegel, pelanggan aneh, listrik padam, suara detak jantung. Semua
"gangguan" itu ternyata panggilan dari dunia nyata: keluarga dan saksi kecelakaan
Jl. Melati berusaha membangunkan pemain dari koma di Ruang ICU 304.

**Twist utama:** warnet adalah simulasi pemulihan memori di bawah sadar. PC 13 adalah
arsip rekaman dashcam kecelakaan, bukan meja berhantu.

**Tema:** rasa bersalah, memaafkan diri sendiri, dan memilih bangun menghadapi kenyataan.

## Struktur Bab

| Bab | Judul | Tujuan gameplay | Beat cerita | Clue wajib | Fragmen opsional | Red herring |
|---|---|---|---|---|---|---|
| 1 | Shift Pertama | Layani 2 pelanggan, cek history/mIRC | Hujan, kepala berdenyut, PC 13 tersegel | - | Struk billing 14/10/2009, 23:45, PC 13, Rp 0 | "PC 13 berhantu" |
| 2 | Sinyal Hilang | Restart router, layani Pak Hendra & Dito | Pak Hendra menyebut sakit kepala; chat "dokter jaga" | - | Foto Ruang ICU 304 | "Pelanggan bukan manusia" |
| 3 | Gamer yang Tak Pulang | Nyalakan MCB, layani Aldi & Ibu Wati | Aldi: "di luar sudah bukan 2009"; listrik padam | - | Kaset CCTV CAM 03 / 14-10-2009 / 23:45 | "Seseorang sengaja memadamkan listrik" |
| 4 | Struk Tanpa Tanggal | Semua pelanggan menuntun ke pembukaan PC 13 | Keluarga korban meminta pemain bangun | Struk ICU, surat maaf, foto dashcam | Gelang pasien Ruang 304 | "Rumah sakit / trauma palsu" |
| 5 | PC Nomor 13 | Putar REC_2009_MELATI.avi | Kebenaran terungkap, pilih bangun atau tinggal | Rekaman dashcam | - | "Bad ending: operator abadi" |

## Peta Clue per Bab

### Bab 1 - Shift Pertama
- History Rizky: `kaskus.us/thread/berita-tabrakan-jl-melati-malam-ini`
- mIRC anon: "Kamu ingat kenapa malam ini hujan?"
- Opsional: struk billing bertanggal 14/10/2009 dengan tinta basah.
- Fungsi: menanam kecurigaan sepele bahwa tanggal warnet tidak berjalan normal.

### Bab 2 - Sinyal Hilang
- History Pak Hendra: jadwal besuk ICU, berapa lama pasien koma bisa bertahan.
- mIRC `dokter_jaga`: "Pasien masih menolak membuka mata."
- Opsional: foto keluarga dengan wajah pasien disensor.
- Fungsi: memperkuat red herring "horror mistis" sambil menyelipkan kosakata medis.

### Bab 3 - Gamer yang Tak Pulang
- Aldi: "Di luar sudah bukan tahun 2009 lagi."
- Ibu Wati: "Apa pun yang terjadi malam itu, kamu tidak sendirian."
- mIRC SYSTEM: MCB terputus.
- Opsional: kaset CCTV dengan label tanggal kecelakaan.
- Fungsi: mematahkan logika "hantu warnet" tanpa menjelaskan apa pun.

### Bab 4 - Struk Tanpa Tanggal
- Struk ICU 304: sejak 14 Oktober 2009.
- Surat maaf keluarga korban.
- Foto dashcam: pengemudi membanting stir menghindari anak menyeberang.
- Opsional: gelang pasien dengan nama terhapus.
- Fungsi: pembalikan utama; pemain menyadari dirinya yang dirawat.

### Bab 5 - PC Nomor 13
- Rekaman dashcam REC_2009_MELATI.avi.
- Suara monitor ICU menggantikan suara warnet.
- Pilihan: cabut steker (True Ending) atau tetap di 2009 (Bad Ending).

## Tiga Lapis Foreshadowing

1. **Sepele (dilewati pemain):** tanggal di struk, nama file kecil, jam dinding 23:45.
2. **Sedang (dicurigai):** chat dokter, foto ICU, gelang pasien.
3. **Terang (dipakai di akhir):** surat keluarga, dashcam, PC 13.

Aturan: setiap bab minimal satu clue lapis 1 dan satu lapis 2. Clue lapis 3 hanya
boleh muncul mulai Bab 4 agar twist tidak mudah ditebak.

## Matriks Ending

| Pilihan | Ending | Konsekuensi |
|---|---|---|
| Cabut steker warnet | True Ending: Selamat Pagi | Bangun dari koma, bertemu Ibu di ruang perawatan |
| Matikan PC 13 | Bad Ending: Operator Abadi | Kembali ke 14 Oktober 2009, pelanggan baru datang |

## Catatan Implementasi

- Semua data di atas ada di `data/NightData.gd` dengan field:
  `chapter`, `case_theory`, `mirc_replies`, `memory_fragment`.
- Fragmen memori disimpan di `GameState.memory_fragments` dan tampil di
  tab **Bukti / Memori** serta **Papan Kasus** pada `ui/OperatorOS.gd`.
- Marker fragmen di dunia 3D dibuat oleh `_build_memory_fragments()` di
  `scripts/WarnetBuilder.gd`, satu per malam (kecuali Bab 5).
