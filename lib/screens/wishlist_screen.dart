import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/wishlist_controller.dart';
import 'detail_tiket.dart';

const Color _kGreen = Color(0xFF1A3C34);
const Color _kGold = Color(0xFFB8862B);
const Color _kBackground = Color(0xFFFDF8F0);
const Color _kBorder = Color(0xFFEADFCB);
const Color _kMuted = Color(0xFF6B7A75);

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late final WishlistController _controller;

  @override
  void initState() {
    super.initState();

    if (Get.isRegistered<WishlistController>()) {
      _controller = Get.find<WishlistController>();
    } else {
      _controller = Get.put(WishlistController());
    }
  }

  // ============================================================
  // MEMBUKA DETAIL PAGELARAN
  // ============================================================

  void _bukaDetail(Map<String, dynamic> item) {
    final judul = item['judul_pagelaran']?.toString() ?? 'Tanpa Judul';
    final hari = item['hari_pagelaran']?.toString() ?? '-';
    final imageAsset = item['image_asset']?.toString() ?? '';
    final deskripsi = item['deskripsi']?.toString() ?? '';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ShowDetailScreen(
          title: judul,
          day: hari,
          image: imageAsset,
          description: deskripsi,
        ),
      ),
    );
  }

  // ============================================================
  // MENGHAPUS WISHLIST
  // ============================================================

  Future<void> _konfirmasiHapus(Map<String, dynamic> item) async {
    final id = int.tryParse(item['id']?.toString() ?? '');
    final judul = item['judul_pagelaran']?.toString() ?? 'Pagelaran ini';

    if (id == null) {
      Get.snackbar(
        'Gagal',
        'ID wishlist tidak valid.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Hapus dari Wishlist?',
            style: TextStyle(color: _kGreen, fontWeight: FontWeight.bold),
          ),
          content: Text(
            'Apakah kamu yakin ingin menghapus "$judul" dari wishlist?',
            style: const TextStyle(color: _kMuted, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal', style: TextStyle(color: _kMuted)),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade700,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi != true || !mounted) return;

    try {
      await _controller.removeWishlist(id);

      if (!mounted) return;

      Get.snackbar(
        'Berhasil',
        '$judul berhasil dihapus dari wishlist.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: _kGreen,
        colorText: Colors.white,
        margin: const EdgeInsets.all(12),
      );
    } catch (e) {
      if (!mounted) return;

      Get.snackbar(
        'Gagal menghapus',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade700,
        colorText: Colors.white,
        margin: const EdgeInsets.all(12),
      );
    }
  }

  Future<void> _refreshWishlist() async {
    await _controller.refreshWishlist();
  }

  // ============================================================
  // BUILD UTAMA
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBackground,
      appBar: AppBar(
        backgroundColor: _kBackground,
        elevation: 0,
        centerTitle: false,
        title: const Text(
          'Wishlist Saya',
          style: TextStyle(
            color: _kGreen,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Obx(() {
              final daftarWishlist = _controller.wishlist;
              final sedangMemuat = _controller.isLoading.value;
              final pesanError = _controller.errorMessage.value;

              if (sedangMemuat && daftarWishlist.isEmpty) {
                return const Center(
                  child: CircularProgressIndicator(color: _kGreen),
                );
              }

              if (daftarWishlist.isEmpty) {
                return _buildEmptyOrError(pesanError);
              }

              return RefreshIndicator(
                onRefresh: _refreshWishlist,
                color: _kGreen,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                  children: [
                    _buildHeader(daftarWishlist.length),
                    const SizedBox(height: 16),
                    if (pesanError != null && pesanError.isNotEmpty)
                      _buildErrorBanner(pesanError),
                    ...daftarWishlist.map((item) => _buildWishlistCard(item)),
                  ],
                ),
              );
            }),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER WISHLIST
  // ============================================================

  Widget _buildHeader(int jumlah) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _kGreen,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.favorite,
              color: Color(0xFFF6D58E),
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Pagelaran Favoritmu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$jumlah pagelaran tersimpan',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.bookmark_added_outlined,
            color: Color(0xFFF6D58E),
            size: 28,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KARTU WISHLIST
  // ============================================================

  Widget _buildWishlistCard(Map<String, dynamic> item) {
    final judul = item['judul_pagelaran']?.toString() ?? 'Tanpa Judul';
    final hari = item['hari_pagelaran']?.toString() ?? '-';
    final imageAsset = item['image_asset']?.toString() ?? '';
    final deskripsi = item['deskripsi']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _kBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _bukaDetail(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 165,
                    width: double.infinity,
                    child: imageAsset.isNotEmpty
                        ? Image.asset(
                            imageAsset,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _buildImagePlaceholder(),
                          )
                        : _buildImagePlaceholder(),
                  ),
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Material(
                      color: Colors.white,
                      shape: const CircleBorder(),
                      child: IconButton(
                        tooltip: 'Hapus dari wishlist',
                        onPressed: () => _konfirmasiHapus(item),
                        icon: const Icon(
                          Icons.favorite,
                          color: Colors.redAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _kGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_month_outlined,
                          color: _kGold,
                          size: 17,
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'Setiap $hari',
                          style: const TextStyle(
                            color: _kMuted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    if (deskripsi.trim().isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        deskripsi,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _kMuted,
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Lihat Detail',
                          style: TextStyle(
                            color: _kGreen,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(
                          Icons.arrow_forward_rounded,
                          color: _kGreen,
                          size: 16,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // PLACEHOLDER GAMBAR
  // ============================================================

  Widget _buildImagePlaceholder() {
    return Container(
      color: const Color(0xFFE8EFEC),
      alignment: Alignment.center,
      child: const Icon(
        Icons.theater_comedy_outlined,
        color: _kGreen,
        size: 48,
      ),
    );
  }

  // ============================================================
  // WISHLIST KOSONG / ERROR
  // ============================================================

  Widget _buildEmptyOrError(String? pesanError) {
    final adaError = pesanError != null && pesanError.isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              adaError
                  ? Icons.error_outline_rounded
                  : Icons.favorite_border_rounded,
              color: _kGold,
              size: 76,
            ),
            const SizedBox(height: 18),
            Text(
              adaError ? 'Wishlist Gagal Dimuat' : 'Wishlist Masih Kosong',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _kGreen,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              adaError ? pesanError : 'Simpan pagelaran yang ingin kamu tonton dengan menekan ikon hati pada halaman detail pagelaran.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _kMuted, fontSize: 13, height: 1.6),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _controller.refreshWishlist,
              icon: const Icon(Icons.refresh),
              label: const Text('Muat Ulang'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kGreen,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // ERROR BANNER
  // ============================================================

  Widget _buildErrorBanner(String pesanError) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF2C6BD)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.redAccent,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              pesanError,
              style: const TextStyle(
                color: Color(0xFF9B3327),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Coba lagi',
            visualDensity: VisualDensity.compact,
            onPressed: _controller.refreshWishlist,
            icon: const Icon(Icons.refresh, color: Color(0xFF9B3327)),
          ),
        ],
      ),
    );
  }
}
