import 'package:flutter/material.dart';

/// Palet warna resmi automaBELL (sesuai tampilan website automabell.omahama.web.id).
///
/// Desain web klasik: header maroon dengan aksen emas (gold),
/// konten abu terang, tombol teal-hijau, promo kuning.
abstract final class Palette {
  /// Maroon utama (brand - header web `maroon` -> `#aa0000`)
  static const primary = Color(0xFF8E1616);

  /// Maroon gelap (kartu Next Event, hover)
  static const primaryDark = Color(0xFF6E0F0F);

  /// Maroon terang untuk gradient header (arah `#aa0000`)
  static const primaryBright = Color(0xFFAA0000);

  /// Emas (aksen "BELL" dan "bell" pada logo/tagline, seperti web)
  static const gold = Color(0xFFF7CB38);

  /// Latar sidebar (gradasi gelap seperti navigasi web `#000` -> `#333`)
  static const sidebar = Color(0xFF201212);
  static const sidebarLight = Color(0xFF2E1A1A);

  /// Tombol Ring Now (maroon menyala)
  static const ring = Color(0xFFB3261E);

  /// Latar belakang area konten (web `#f9f9f9`)
  static const background = Color(0xFFF4F1EC);

  /// Kotak abu "Bunyikan Manual" (web `#ddd`)
  static const manualBox = Color(0xFFDDDDDD);

  /// Promo kuning (web `#f7cb38`)
  static const promo = Color(0xFFF7CB38);

  /// Teal-hijau tombol (web `#008877`)
  static const teal = Color(0xFF008877);

  /// Teks gelap / navy
  static const textDark = Color(0xFF241717);

  /// Border lembut
  static const border = Color(0xFFE2D9D0);

  /// Hijau status sehat
  static const success = Color(0xFF2E7D32);

  /// Biru aksen (tombol Modify, badge COMPLETED)
  static const blue = Color(0xFF1976D2);
  static const blueSoft = Color(0xFFE3F2FD);

  /// Latar field pencarian
  static const searchField = Color(0xFFECEEF6);

  /// Highlight baris "up next" di tabel
  static const rowUpNext = Color(0xFFFFF1EC);

  /// Badge SCHEDULED
  static const badgeScheduledBg = Color(0xFFF1F3F7);
  static const badgeScheduledFg = Color(0xFF546E7A);

  /// Badge COMPLETED
  static const badgeDoneBg = Color(0xFFE3F2FD);
  static const badgeDoneFg = Color(0xFF1565C0);

  // ============================================================
  // WARNA HALAMAN PUBLIC (mengikuti mockup tampilan public)
  // ============================================================

  /// Merah tombol "Login Admin" / aksen utama halaman public
  static const publicRed = Color(0xFFC51E2B);

  /// Merah gelap (jam digital, teks aksen)
  static const publicDarkRed = Color(0xFFA51D24);

  /// Navy gelap (heading hero & kartu Integritas Sistem)
  static const publicNavy = Color(0xFF162232);

  /// Latar halaman public
  static const publicBg = Color(0xFFF8F9FA);

  /// Baris jadwal "Sedang Berlangsung"
  static const publicActiveBg = Color(0xFFFCE8E6);

  /// Badge biru lembut (Selesai / Mendatang)
  static const publicBlueSoft = Color(0xFFE8F1FB);
  static const publicBlueFg = Color(0xFF1E5A9E);

  /// Kartu "Pengumuman Darurat"
  static const publicCardBlue = Color(0xFFE0EDFE);
}
