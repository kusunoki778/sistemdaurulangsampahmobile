import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/theme.dart';

/// Layar chat Tanya Livora. Semua jawaban datang dari backend: obrolan
/// ringan dan FAQ dijawab langsung, sisanya diteruskan ke Nemotron.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _pesanCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<Map<String, dynamic>> _pesan = [];
  bool _mengirim = false;

  @override
  void initState() {
    super.initState();
    _tambahPesanSistem(
      'Halo! Saya asisten Livora. Tanyakan apa saja tentang '
      'sampah, koin, reward, atau layanan kami.',
    );
  }

  void _tambahPesanSistem(String teks) {
    setState(() {
      _pesan.add({'sender': 'sistem', 'text': teks, 'waktu': DateTime.now()});
    });
    _scrollKeBawah();
  }

  void _tambahPesanUser(String teks) {
    setState(() {
      _pesan.add({'sender': 'user', 'text': teks, 'waktu': DateTime.now()});
    });
    _scrollKeBawah();
  }

  Future<void> _kirim() async {
    final teks = _pesanCtrl.text.trim();
    if (teks.isEmpty) return;

    _tambahPesanUser(teks);
    _pesanCtrl.clear();

    setState(() => _mengirim = true);
    _scrollKeBawah();

    try {
      // Riwayat ringan: maksimal 6 giliran terakhir SEBELUM pesan ini,
      // tanpa sambutan sistem. Supaya pertanyaan lanjutan ("tadi maksudnya
      // apa?") punya konteks percakapan di Gemini.
      final sebelumBaru = _pesan.length > 1
          ? _pesan.sublist(0, _pesan.length - 1)
          : <Map<String, dynamic>>[];
      final sambutan = _pesan.isNotEmpty && _pesan.first['sender'] == 'sistem'
          ? _pesan.first
          : null;
      final giliran = sebelumBaru
          .where((p) => !identical(p, sambutan))
          .toList();
      final enamTerakhir = giliran.length > 6
          ? giliran.sublist(giliran.length - 6)
          : giliran;
      final riwayat = <Map<String, dynamic>>[
        for (final p in enamTerakhir)
          if (p['text'] != null && (p['text'] as String).isNotEmpty)
            {
              'peran': p['sender'] == 'user' ? 'user' : 'asisten',
              'teks': p['text'],
            },
      ];

      final respons = await ApiClient.post(
        '/chat',
        body: {'message': teks, 'riwayat': riwayat},
        // Chat dijawab cepat oleh backend; jangan biarkan pengguna menunggu
        // sampai timeout umum 90 detik kalau koneksi sedang bermasalah.
        timeout: const Duration(seconds: 25),
      );

      if (!mounted) return;

      final reply =
          respons['data']?['reply'] ?? 'Maaf, saya tidak bisa memahami.';
      _tambahPesanSistem(reply);
    } on ApiException catch (e) {
      if (mounted) {
        _tambahPesanSistem('Maaf, terjadi kesalahan: ${e.message}');
      }
    } finally {
      if (mounted) setState(() => _mengirim = false);
    }
  }

  void _scrollKeBawah() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat Livora'), centerTitle: true),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: _pesan.length + (_mengirim ? 1 : 0),
              itemBuilder: (_, i) {
                if (i >= _pesan.length) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: LivoraTheme.hijauTombol,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.smart_toy,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: LivoraTheme.hijauMuda,
                            borderRadius: BorderRadius.circular(
                              LivoraTheme.radiusKecil,
                            ),
                          ),
                          child: const _IndikatorMengetik(),
                        ),
                      ],
                    ),
                  );
                }

                final msg = _pesan[i];
                final isSistem = msg['sender'] == 'sistem';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: isSistem
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.end,
                    children: [
                      if (isSistem)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: LivoraTheme.hijauTombol,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.smart_toy,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isSistem
                                ? LivoraTheme.hijauMuda
                                : LivoraTheme.hijauTombol,
                            borderRadius: BorderRadius.circular(
                              LivoraTheme.radiusKecil,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg['text'],
                                style: TextStyle(
                                  color: isSistem
                                      ? LivoraTheme.hijauTua
                                      : Colors.white,
                                  fontSize: 13.5,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatWaktu(msg['waktu']),
                                style: TextStyle(
                                  fontSize: 10,
                                  color: isSistem
                                      ? LivoraTheme.teksSekunder
                                      : Colors.white70,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (!isSistem) const SizedBox(width: 8),
                    ],
                  ),
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Container(
              decoration: BoxDecoration(
                color: LivoraTheme.permukaan,
                border: Border(top: BorderSide(color: LivoraTheme.garis)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pesanCtrl,
                      decoration: InputDecoration(
                        hintText: 'Tanya tentang Livora...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            LivoraTheme.radiusKecil,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      maxLines: 1,
                      onSubmitted: _mengirim ? null : (_) => _kirim(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: LivoraTheme.hijauTombol,
                      borderRadius: BorderRadius.circular(
                        LivoraTheme.radiusKecil,
                      ),
                    ),
                    child: IconButton(
                      icon: const Icon(
                        Icons.send,
                        color: Colors.white,
                        size: 20,
                      ),
                      onPressed: _mengirim ? null : _kirim,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatWaktu(DateTime waktu) {
    final jam = waktu.hour.toString().padLeft(2, '0');
    final menit = waktu.minute.toString().padLeft(2, '0');
    return '$jam:$menit';
  }

  @override
  void dispose() {
    _pesanCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }
}

/// Tiga titik bergerak sebagai penanda Livora sedang menyusun jawaban.
class _IndikatorMengetik extends StatefulWidget {
  const _IndikatorMengetik();

  @override
  State<_IndikatorMengetik> createState() => _IndikatorMengetikState();
}

class _IndikatorMengetikState extends State<_IndikatorMengetik>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kurangiGerakan = MediaQuery.of(context).disableAnimations;

    return Semantics(
      label: 'Livora sedang mengetik',
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final fase = kurangiGerakan
                  ? 0.0
                  : (_controller.value + i * 0.18) % 1.0;
              final gelombang = fase < 0.5 ? fase * 2 : (1 - fase) * 2;

              return Padding(
                padding: EdgeInsets.only(right: i == 2 ? 0 : 4),
                child: Opacity(
                  opacity: 0.45 + gelombang * 0.55,
                  child: Transform.translate(
                    offset: Offset(0, -gelombang * 2),
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: LivoraTheme.hijauTua,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
