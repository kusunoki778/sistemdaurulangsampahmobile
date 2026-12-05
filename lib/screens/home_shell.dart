import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/notifikasi.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';
import 'beranda_screen.dart';
import 'chat_screen.dart';
import 'pengaturan_screen.dart';
import 'reward_screen.dart';
import 'setor_screen.dart';

/// Kerangka utama dengan bottom nav: Beranda | Setor | Reward | Pengaturan.
///
/// Perpindahan tab diberi animasi halus (fade + naik tipis) dan nav bawah
/// memakai pil bergerak, supaya tidak terasa kaku. State tiap tab tetap
/// terjaga karena isi memakai IndexedStack.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _tab = [
    (label: 'Beranda', ikon: Icons.home_outlined, ikonAktif: Icons.home_rounded),
    (
      label: 'Setor',
      ikon: Icons.qr_code_scanner_outlined,
      ikonAktif: Icons.qr_code_scanner,
    ),
    (
      label: 'Reward',
      ikon: Icons.card_giftcard_outlined,
      ikonAktif: Icons.card_giftcard_rounded,
    ),
    (
      label: 'Pengaturan',
      ikon: Icons.settings_outlined,
      ikonAktif: Icons.settings,
    ),
  ];

  int _indeks = 0;

  late final AnimationController _transisi = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1,
  );

  late final Animation<double> _kurva = CurvedAnimation(
    parent: _transisi,
    curve: Curves.easeOutCubic,
  );

  void _pindahTab(int indeks) {
    if (indeks == _indeks) return;

    HapticFeedback.selectionClick();
    setState(() => _indeks = indeks);
    _transisi.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Daftarkan token notifikasi perangkat untuk user yang sedang login.
    daftarNotifikasi();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Daftar ulang saat app kembali ke depan: token bisa saja gagal
    // terkirim sebelumnya karena offline atau server sedang cold start.
    if (state == AppLifecycleState.resumed) {
      daftarNotifikasi();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _transisi.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kurangiGerakan = MediaQuery.of(context).disableAnimations;

    return Scaffold(
      body: FadeTransition(
        opacity: kurangiGerakan
            ? const AlwaysStoppedAnimation<double>(1)
            : Tween<double>(begin: 0.4, end: 1).animate(_kurva),
        child: SlideTransition(
          position: kurangiGerakan
              ? const AlwaysStoppedAnimation<Offset>(Offset.zero)
              : Tween<Offset>(
                  begin: const Offset(0, 0.015),
                  end: Offset.zero,
                ).animate(_kurva),
          child: IndexedStack(
            index: _indeks,
            children: [
              BerandaScreen(pindahTab: _pindahTab),
              const SetorScreen(),
              const RewardScreen(),
              const PengaturanScreen(),
            ],
          ),
        ),
      ),
      // Asisten "Tanya Livora": selalu berada 1 tapan dari mana saja.
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            halamanFade(const ChatScreen()),
          );
        },
        backgroundColor: LivoraTheme.hijauTombol,
        foregroundColor: Colors.white,
        elevation: 3,
        heroTag: 'fab-tanya-livora',
        icon: const Icon(Icons.chat_outlined, size: 20),
        label: const Text(
          'Tanya Livora',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      bottomNavigationBar: _navBawah(kurangiGerakan),
    );
  }

  Widget _navBawah(bool kurangiGerakan) {
    return Container(
      decoration: BoxDecoration(
        color: LivoraTheme.permukaan,
        border: Border(top: BorderSide(color: LivoraTheme.garis, width: 0.8)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
          child: Row(
            children: [
              for (var i = 0; i < _tab.length; i++)
                Expanded(
                  child: _itemNav(
                    indeks: i,
                    label: _tab[i].label,
                    ikon: _tab[i].ikon,
                    ikonAktif: _tab[i].ikonAktif,
                    kurangiGerakan: kurangiGerakan,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _itemNav({
    required int indeks,
    required String label,
    required IconData ikon,
    required IconData ikonAktif,
    required bool kurangiGerakan,
  }) {
    final aktif = _indeks == indeks;
    final warna = aktif ? LivoraTheme.hijauTua : LivoraTheme.teksPucat;
    final durasi = kurangiGerakan
        ? Duration.zero
        : const Duration(milliseconds: 220);

    return Semantics(
      selected: aktif,
      button: true,
      label: label,
      child: InkWell(
        onTap: () => _pindahTab(indeks),
        borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
        child: AnimatedContainer(
          duration: durasi,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: aktif ? LivoraTheme.hijauMuda : Colors.transparent,
            borderRadius: BorderRadius.circular(LivoraTheme.radiusSedang),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedScale(
                scale: aktif ? 1.08 : 1,
                duration: kurangiGerakan
                    ? Duration.zero
                    : const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                child: Icon(aktif ? ikonAktif : ikon, size: 22, color: warna),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: durasi,
                curve: Curves.easeOutCubic,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.2,
                  fontWeight: aktif ? FontWeight.w800 : FontWeight.w600,
                  color: warna,
                ),
                child: Text(label, maxLines: 1, overflow: TextOverflow.clip),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
