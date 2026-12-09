# Warnet Angker 2009: Shift Malam

Game **Stylized 3D Horror POV** berbasis **Godot 4.7** dengan aset 3D parametrik dari
**Sand3D** dan nuansa warnet Indonesia tahun 2009.

## Fitur Utama
- **5 Malam Misteri (`Malam 1` – `Malam 5`)** dengan alur investigasi dan *plot twist* di PC Nomor 13.
- **First-Person POV Horror**: jalan, putar kamera 360°, *head-bob*, senter (`[F]`), shader retro PS1/CRT.
- **Terminal Operator 2009 (desain modern-retro)**: billing pelanggan, browser history, chat **mIRC**,
  **CCTV**, tab **Bukti / Memori**, dan **Papan Kasus** untuk menyusun teori.
- **Fragmen Memori opsional**: benda tersembunyi di tiap malam yang membuka potongan cerita.
- **Mini-Game Perbaikan**: PC pelanggan, restart router, dan panel MCB saat listrik padam.
- **2 Ending**: *True Ending* dan *Bad Ending*.
- **Auto-save** per malam, menu jeda, pengaturan audio/kontrol/grafis.

## Kontrol
- `[W][A][S][D]` : Berjalan
- `[Mouse]` / `[Tombol Panah]` : Lihat sekeliling (360°)
- `[F]` : Senter
- `[E]` : Interaksi
- `[ESC]` : Jeda / lepas kunci mouse

## Cara Menjalankan
```bash
godot --path .
```

## Struktur Proyek
```
scenes/     scene Godot (menu, prolog, gameplay)
scripts/    game state, player, builder warnet, manajer audio/setting
ui/         design system + semua layar UI
data/       data cerita per malam
models/     aset .glb hasil build
models_src/ sumber Sand3D + pipeline build & cleanup
docs/       outline cerita dan catatan desain
shaders/    shader post-process horror/CRT
audio/      ambience dan SFX
```

## Regenerasi Aset 3D
Aset dibuat dengan Sand3D (sudut dibulatkan), lalu dibersihkan + diberi UV di Blender:
```bash
./models_src/build_all.sh
```
Pipeline: `models_src/build_assets.py` (Sand3D) → `models_src/clean_glb.py`
(merge duplikat, hapus degenerate, recalc normal, Smart UV) → Godot import.

Tekstur PBR (lantai, dinding, plafon, kayu, logam) dibuat prosedural saat runtime di
`scripts/WarnetBuilder.gd`, termasuk normal map, dan di-cache selama sesi.

## Dokumen Cerita
- `docs/STORY_OUTLINE.md`: struktur 5 bab, clue per bab, red herring, matriks ending.
- `ide-game-story-plottwist.txt`: ide awal (3 konsep game).
