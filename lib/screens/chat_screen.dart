import 'package:flutter/material.dart';

import '../core/api_client.dart';
import '../core/theme.dart';
import '../widgets/ui.dart';

/// Layar chat dengan Gemini (fallback FAQ).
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
    _tambahPesanSistem('Halo! Saya asisten Livora. Tanyakan apa saja tentang '
        'sampah, koin, reward, atau layanan kami. 😊');
  }

  void _tambahPesanSistem(String teks) {
    setState(() {
      _pesan.add({
        'sender': 'sistem',
        'text': teks,
        'waktu': DateTime.now(),
      });
    });
    _scrollKeBawah();
  }

  void _tambahPesanUser(String teks) {
    setState(() {
      _pesan.add({
        'sender': 'user',
        'text': teks,
        'waktu': DateTime.now(),
      });
    });
    _scrollKeBawah();
  }

  Future<void> _kirim() async {
    final teks = _pesanCtrl.text.trim();
    if (teks.isEmpty) return;

    _tambahPesanUser(teks);
    _pesanCtrl.clear();

    setState(() => _mengirim = true);

    try {
      final respons = await ApiClient.post(
        '/chat',
        body: {'message': teks},
      );

      if (!mounted) return;

      final reply = respons['data']?['reply'] ?? 'Maaf, saya tidak bisa memahami.';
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
      appBar: AppBar(
        title: const Text('Chat Livora'),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollCtrl,
              padding: const EdgeInsets.all(12),
              itemCount: _pesan.length,
              itemBuilder: (_, i) {
                final msg = _pesan[i];
                final isSistem = msg['sender'] == 'sistem';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: isSistem ? MainAxisAlignment.start : MainAxisAlignment.end,
                    children: [
                      if (isSistem)
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: LivoraTheme.hijau,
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
                            color: isSistem ? LivoraTheme.hijauMuda : LivoraTheme.hijau,
                            borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                msg['text'],
                                style: TextStyle(
                                  color: isSistem ? LivoraTheme.hijauTua : Colors.white,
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.shade200),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pesanCtrl,
                    decoration: InputDecoration(
                      hintText: 'Tanya tentang Livora...',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      suffixIcon: _mengirim
                          ? const Padding(
                              padding: EdgeInsets.all(8),
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            )
                          : null,
                    ),
                    maxLines: 1,
                    onSubmitted: _mengirim ? null : (_) => _kirim(),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: LivoraTheme.hijau,
                    borderRadius: BorderRadius.circular(LivoraTheme.radiusKecil),
                  ),
                  child: IconButton(
                    icon: const Icon(Icons.send, color: Colors.white, size: 20),
                    onPressed: _mengirim ? null : _kirim,
                  ),
                ),
              ],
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
