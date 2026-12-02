import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'main_navigation_screen.dart';

class PaymentScreen extends StatefulWidget {
  final int totalAmount;
  final Future<void> Function() onPaymentConfirmed;

  const PaymentScreen({
    super.key,
    required this.totalAmount,
    required this.onPaymentConfirmed,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  Timer? _timer;

  int _secondsRemaining = 15 * 60;
  bool _isLoading = false;

  static const Color _green = Color(0xFF1A3C34);
  static const Color _gold = Color(0xFFB8862B);
  static const Color _background = Color(0xFFFDF8F0);
  static const Color _muted = Color(0xFF78827D);

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedTime {
    final minutes = _secondsRemaining ~/ 60;
    final seconds = _secondsRemaining % 60;

    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }

  String _formatRupiah(int amount) {
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(amount);
  }

  Future<void> _konfirmasiPembayaran() async {
    if (_isLoading || _secondsRemaining <= 0) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Simulasi pemeriksaan pembayaran.
      await Future.delayed(const Duration(seconds: 1));

      // Menyimpan tiket melalui callback CheckoutScreen.
      await widget.onPaymentConfirmed();

      if (!mounted) return;

      _timer?.cancel();

      setState(() {
        _isLoading = false;
      });

      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Pembayaran Berhasil'),
            content: const Text(
              'Tiket kamu sudah aktif dan tersimpan '
              'di menu "Tiket Saya".',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);

                  Navigator.pushAndRemoveUntil(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          const MainNavigationScreen(initialIndex: 1),
                    ),
                    (route) => false,
                  );
                },
                child: const Text(
                  'Lihat Tiket',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan tiket: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildInstruction(int number, String instruction) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 19,
            height: 19,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFE8EFEC),
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: _green,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              instruction,
              style: const TextStyle(fontSize: 10, color: _muted, height: 1.35),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentButton() {
    final isExpired = _secondsRemaining <= 0;

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: _isLoading || isExpired ? null : _konfirmasiPembayaran,
        style: ElevatedButton.styleFrom(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.grey.shade400,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                isExpired ? 'Waktu Pembayaran Habis' : 'Cek Status Pembayaran',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _green),
          onPressed: _isLoading ? null : () => Navigator.pop(context),
        ),
        title: const Text(
          'Pembayaran',
          style: TextStyle(
            color: _green,
            fontWeight: FontWeight.bold,
            fontFamily: 'serif',
            fontSize: 19,
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 600;
            final horizontalPadding = compact ? 18.0 : 24.0;

            final qrSize = math
                .min(
                  190.0,
                  math.min(
                    constraints.maxWidth - (horizontalPadding * 2) - 48,
                    constraints.maxHeight * (compact ? 0.30 : 0.34),
                  ),
                )
                .clamp(110.0, 190.0);

            final verticalGap = compact ? 7.0 : 12.0;

            return Padding(
              padding: EdgeInsets.symmetric(
                horizontal: horizontalPadding,
                vertical: compact ? 4 : 10,
              ),
              child: Column(
                children: [
                  // Ringkasan pembayaran
                  const Text(
                    'Total pembayaran',
                    style: TextStyle(fontSize: 11, color: _muted),
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _formatRupiah(widget.totalAmount),
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.bold,
                        color: _green,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),

                  // Timer pembayaran
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6E8C7),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.timer_outlined,
                          size: 15,
                          color: _gold,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _secondsRemaining > 0
                              ? 'Selesaikan dalam $_formattedTime'
                              : 'Waktu pembayaran telah habis',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _gold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: verticalGap),

                  // Kartu QR
                  Flexible(
                    child: Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(compact ? 10 : 15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFEADFCB)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'SCAN QR CODE',
                            style: TextStyle(
                              color: _green,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: qrSize,
                            height: qrSize,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white,
                                border: Border.all(
                                  color: const Color(0xFFEADFCB),
                                ),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.qr_code_2,
                                size: qrSize * 0.88,
                                color: _green,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Kode QR simulasi Srimanganti',
                            style: TextStyle(color: _muted, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SizedBox(height: verticalGap),

                  // Instruksi pembayaran
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Cara membayar',
                      style: TextStyle(
                        color: _green,
                        fontWeight: FontWeight.bold,
                        fontSize: compact ? 12 : 14,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  _buildInstruction(
                    1,
                    'Buka aplikasi bank atau e-wallet yang mendukung QRIS.',
                  ),
                  _buildInstruction(
                    2,
                    'Pindai kode dan periksa nominal pembayaran.',
                  ),
                  _buildInstruction(
                    3,
                    'Tekan tombol di bawah untuk menyelesaikan simulasi pembayaran.',
                  ),

                  SizedBox(height: compact ? 7 : 12),

                  // Tombol konfirmasi
                  _buildPaymentButton(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
