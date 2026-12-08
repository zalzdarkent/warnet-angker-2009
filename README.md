# Warnet Angker 2009: Shift Malam

Game **Stylized 3D Horror POV** berbasis **Godot 4.7** dengan aset 3D parametrik dari **Sand3D** dan nuansa warnet Indonesia tahun 2009.

## Fitur Utama
- **5 Malam Misteri (`Malam 1` – `Malam 5`)** dengan alur cerita investigasi dan *plot twist* di PC Nomor 13.
- **First-Person POV Horror**: kontrol berjalan, putar kamera 360°, *head-bob*, senter (`[F]`), dan shader post-process bergaya retro PS1/CRT.
- **Terminal Operator 2009 (XP-Style OS)**: kelola billing pelanggan, cek *browser history*, balas chat **mIRC**, pantau **CCTV**, dan kumpulkan fragmen ingatan.
- **Mini-Game Perbaikan**: perbaiki PC pelanggan bermasalah, *restart* router server, dan nyalakan kembali panel MCB saat listrik padam.
- **2 Ending**: *True Ending* dan *Bad Ending*.

## Kontrol
- `[W][A][S][D]` : Berjalan
- `[Mouse]` / `[Tombol Panah]` : Lihat sekeliling (360°)
- `[F]` : Nyalakan / matikan senter
- `[E]` : Interaksi (pelanggan, PC Operator, Router, MCB, PC 13)
- `[ESC]` : Bebaskan / kunci kursor mouse

## Cara Menjalankan
Buka dengan **Godot 4.7+**:
```bash
godot --path .
```

### Regenerasi Aset 3D (Opsional)
Aset `.glb` di folder `models/` dibuat menggunakan Sand3D Python:
```bash
~/.local/share/sand3d/.venv/bin/python models_src/build_assets.py
```
