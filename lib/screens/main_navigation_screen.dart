import 'package:flutter/material.dart';

import '../services/db_helper.dart';
import '../services/supabase_service.dart';

import 'beranda_screen.dart';
import 'history_screen.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';
import 'wishlist_screen.dart';
import 'shake_ticket.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;

  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;
  late final ShakeTicketHandler _shake;

  @override
  void initState() {
    super.initState();

    // Sekarang terdapat 5 halaman: index 0 sampai 4.
    _currentIndex = widget.initialIndex.clamp(0, 4).toInt();

    _shake = ShakeTicketHandler(
      getContext: () => context,
      loadTiket: _loadTiket,
    );

    // Sensor shake hanya aktif ketika berada di Beranda.
    if (_currentIndex == 0) {
      _shake.start();
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  /// Mengambil tiket milik pengguna yang sedang login.
  Future<List<Map<String, dynamic>>> _loadTiket() async {
    final email = await DBHelper().getSesi();

    if (email == null || email.isEmpty) {
      return [];
    }

    return SupabaseService().getHistoryTiket(email);
  }

  // Daftar halaman utama aplikasi.
  // IndexedStack mempertahankan state setiap halaman.
  late final List<Widget> _pages = [
    const HomeScreen(),
    const HistoryScreen(),
    const ChatScreen(),
    const WishlistScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final isKeyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      backgroundColor: const Color(0xFFFDF8F0),
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            // Halaman utama.
            Padding(
              padding: EdgeInsets.only(
                bottom: (_currentIndex == 2 && !isKeyboardOpen) ? 90 : 0,
              ),
              child: IndexedStack(index: _currentIndex, children: _pages),
            ),

            // Navigasi bawah disembunyikan saat keyboard muncul.
            if (!isKeyboardOpen)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Container(
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(35),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0B3D2E)
                                .withValues(alpha: 0.15),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildNavItem(
                            index: 0,
                            icon: Icons.home_outlined,
                            activeIcon: Icons.home_rounded,
                            label: 'Beranda',
                          ),
                          _buildNavItem(
                            index: 1,
                            icon: Icons.confirmation_number_outlined,
                            activeIcon: Icons.confirmation_number_rounded,
                            label: 'Tiket',
                          ),
                          _buildNavItem(
                            index: 2,
                            icon: Icons.smart_toy_outlined,
                            activeIcon: Icons.smart_toy_rounded,
                            label: 'AI',
                          ),
                          _buildNavItem(
                            index: 3,
                            icon: Icons.favorite_border_rounded,
                            activeIcon: Icons.favorite_rounded,
                            label: 'Wishlist',
                          ),
                          _buildNavItem(
                            index: 4,
                            icon: Icons.person_outline_rounded,
                            activeIcon: Icons.person_rounded,
                            label: 'Profil',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final isActive = _currentIndex == index;

    return GestureDetector(
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();

        setState(() {
          _currentIndex = index;
        });

        // Sensor shake hanya aktif pada tab Beranda.
        if (index == 0) {
          _shake.start();
        } else {
          _shake.stop();
        }
      },
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(
          horizontal: isActive ? 10 : 8,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF0B3D2E) : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive ? activeIcon : icon,
              color: isActive ? Colors.white : const Color(0xFF9AA6A2),
              size: 22,
            ),
            if (isActive) ...[
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
