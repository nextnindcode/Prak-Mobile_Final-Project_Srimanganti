import 'dart:math';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ETicketScreen extends StatefulWidget {
  final String title;
  final String date;
  final String time;
  final String kodeBooking;
  final int ticketCount;
  final String imageAsset;

  const ETicketScreen({
    super.key,
    required this.title,
    required this.date,
    required this.time,
    required this.kodeBooking,
    required this.ticketCount,
    required this.imageAsset,
  });

  @override
  State<ETicketScreen> createState() => _ETicketScreenState();
}

class _ETicketScreenState extends State<ETicketScreen>
    with SingleTickerProviderStateMixin {
  late final PageController _pageController;
  late final AnimationController _flipController;

  int _currentPage = 0;

  static const Color _green = Color(0xFF153D1F);
  static const Color _cream = Color(0xFFFDF8F0);
  static const Color _gold = Color(0xFFD4B57E);
  static const Color _lightGreen = Color(0xFFE8EFEC);

  int get _totalTiket => max(1, widget.ticketCount);

  @override
  void initState() {
    super.initState();

    _pageController = PageController();

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
      value: 0,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _flipController.dispose();
    super.dispose();
  }

  String _getKodeTiket(int index) {
    String kodePendek = widget.kodeBooking.trim();

    if (kodePendek.isEmpty) {
      kodePendek = 'SRIMANGANTI';
    }

    if (kodePendek.length > 6) {
      kodePendek = kodePendek.substring(kodePendek.length - 6);
    }

    final pad = _totalTiket.toString().length;

    return 'TIKET-$kodePendek-${(index + 1).toString().padLeft(pad, '0')}';
  }

  String _getQrData(String ticketNumber) {
    return 'SRIMANGANTI|$ticketNumber|${widget.kodeBooking}';
  }

  void _flipCard() {
    if (_flipController.isAnimating) return;

    if (_flipController.value == 0) {
      _flipController.forward();
    } else {
      _flipController.reverse();
    }
  }

  void _resetFlip() {
    _flipController.stop();
    _flipController.value = 0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _cream,
      appBar: AppBar(
        backgroundColor: _cream,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _green),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'E-Ticket',
          style: TextStyle(
            color: _green,
            fontWeight: FontWeight.bold,
            fontFamily: 'serif',
            fontSize: 20,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_totalTiket > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 4),
                child: Text(
                  'Tiket ${_currentPage + 1} dari $_totalTiket',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _green,
                  ),
                ),
              ),

            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _totalTiket,
                onPageChanged: (index) {
                  _resetFlip();

                  setState(() {
                    _currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final ticketNumber = _getKodeTiket(index);

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 430),
                            child: GestureDetector(
                              onTap: _flipCard,
                              child: _buildFlipCard(ticketNumber),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.only(top: 8, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.touch_app, size: 17, color: _gold),
                  SizedBox(width: 6),
                  Text(
                    'Ketuk kartu untuk membalik tiket',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),

            if (_totalTiket > 1) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_totalTiket, (index) {
                  final isActive = index == _currentPage;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: isActive ? 22 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: isActive ? _green : const Color(0xFFE6D5B8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.swipe, size: 16, color: Colors.grey),
                  SizedBox(width: 6),
                  Text(
                    'Geser untuk melihat tiket lainnya',
                    style: TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ],

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // FLIP CARD
  // ============================================================

  Widget _buildFlipCard(String ticketNumber) {
    return AnimatedBuilder(
      animation: _flipController,
      builder: (context, child) {
        final angle = _flipController.value * pi;
        final isBack = _flipController.value >= 0.5;

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.001)
            ..rotateY(angle),
          child: isBack
              ? Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.rotationY(pi),
                  child: _buildBack(ticketNumber),
                )
              : _buildFront(ticketNumber),
        );
      },
    );
  }

  // ============================================================
  // FRONT CARD
  // ============================================================

  Widget _buildFront(String ticketNumber) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: Image.asset(
              widget.imageAsset,
              height: 230,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 230,
                  width: double.infinity,
                  color: _lightGreen,
                  child: const Center(
                    child: Icon(Icons.theater_comedy, size: 70, color: _green),
                  ),
                );
              },
            ),
          ),

          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 24),
                decoration: const BoxDecoration(
                  color: _green,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 18),

                    Row(
                      children: [
                        Expanded(child: _buildInfo('Tanggal', widget.date)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildInfo('Waktu', widget.time)),
                      ],
                    ),

                    const SizedBox(height: 20),

                    const Text(
                      'NOMOR TIKET',
                      style: TextStyle(
                        color: _gold,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.5,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      ticketNumber,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),

                    const SizedBox(height: 16),

                    // QR CODE
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: QrImageView(
                        data: _getQrData(ticketNumber),
                        version: QrVersions.auto,
                        size: 150,
                        backgroundColor: Colors.white,
                        errorCorrectionLevel: QrErrorCorrectLevel.M,
                        gapless: true,
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Tunjukkan QR Code ini kepada petugas',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ),

              Positioned(top: -15, left: -15, child: _buildTicketHole()),
              Positioned(top: -15, right: -15, child: _buildTicketHole()),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BACK CARD
  // ============================================================

  Widget _buildBack(String ticketNumber) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _green,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(25),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Center(
            child: Icon(
              Icons.confirmation_number_rounded,
              size: 48,
              color: _gold,
            ),
          ),

          const SizedBox(height: 12),

          const Center(
            child: Text(
              'INFORMASI TIKET',
              style: TextStyle(
                color: _gold,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
          ),

          const SizedBox(height: 24),

          _buildBackInfo('Nama Pagelaran', widget.title),
          _buildBackInfo('Lokasi', 'Bangsal Srimanganti'),
          _buildBackInfo('Tanggal', widget.date),
          _buildBackInfo('Waktu', widget.time),
          _buildBackInfo('Kode Booking', widget.kodeBooking),
          _buildBackInfo('Nomor Tiket', ticketNumber),

          const SizedBox(height: 18),

          const Divider(color: Colors.white24),

          const SizedBox(height: 12),

          const Text(
            'PETUNJUK PENGGUNAAN',
            style: TextStyle(
              color: _gold,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 12),

          _buildInstruction(
            Icons.qr_code,
            'Tunjukkan QR Code tiket kepada petugas.',
          ),
          _buildInstruction(
            Icons.event_available,
            'Datang sesuai tanggal dan waktu kunjungan.',
          ),
          _buildInstruction(
            Icons.confirmation_number,
            'Satu tiket berlaku untuk satu pengunjung.',
          ),

          const SizedBox(height: 20),

          const Center(
            child: Text(
              'Terima kasih telah melestarikan budaya Yogyakarta.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
          ),

          const SizedBox(height: 14),

          const Center(
            child: Text(
              'KETUK UNTUK KEMBALI',
              style: TextStyle(
                color: _gold,
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // REUSABLE WIDGETS
  // ============================================================

  Widget _buildInfo(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: _gold,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value.isEmpty ? '-' : value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildBackInfo(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ),
          const Text(': ', style: TextStyle(color: Colors.white60)),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstruction(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: _gold),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketHole() {
    return Container(
      width: 30,
      height: 30,
      decoration: const BoxDecoration(color: _cream, shape: BoxShape.circle),
    );
  }
}
