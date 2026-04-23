import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';

void main() {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  runApp(const BatikNusantaraApp());
}

class BatikNusantaraApp extends StatelessWidget {
  const BatikNusantaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Batik Nusantara',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B4513),
          primary: const Color(0xFF8B4513),
          secondary: const Color(0xFFFFD700),
        ),
        textTheme: GoogleFonts.outfitTextTheme(),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _curtainAnimation;
  late Animation<double> _logoFadeIn;
  late Animation<Offset> _logoFlyUp;
  late Animation<double> _whiteOverlayFadeOut;

  @override
  void initState() {
    super.initState();
    // Total durasi: 1.2s (gorden) + 1.5s (logo stay) = 2.7s
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2700),
    );

    // Animasi Overlay Putih (Fade Out) - Mengungkap Gorden
    // Durasi: 0.0 - 0.3 (810ms) dari total 2.7s
    _whiteOverlayFadeOut = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
    );

    // Tirai terbuka setelah Overlay hilang (0.3 to 0.74) -> 1.2s durasi efektif
    _curtainAnimation = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 0.74, curve: Curves.easeOutQuart),
    );

    // Logo mulai fade-in saat gorden mencapai ~70% pembukaan
    // Interval mengikuti timeline baru (sekitar 0.60 - 0.75)
    _logoFadeIn = CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.60, 0.75, curve: Curves.easeIn),
    );

    // Animasi Logo Terbang ke Atas (Setelah gorden terbuka penuh)
    _logoFlyUp = Tween<Offset>(begin: Offset.zero, end: const Offset(0.0, -2.5))
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.85, 1.0, curve: Curves.easeOutQuart),
          ),
        );

    // Hapus native splash setelah Splash Screen kustom kita benar-benar siap tayang
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FlutterNativeSplash.remove();
    });

    // Tunggu sebentar (500ms) untuk memastikan rendering stabil, baru mulai animasi
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        _controller.forward();
      }
    });

    // Navigasi setelah animasi selesai (0.5s delay + 2.7s animasi)
    Future.delayed(const Duration(milliseconds: 3300), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                const MainScreen(),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 600),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF7F2),
      body: Stack(
        children: [
          // 1. Background Content (Hiasan yang akan terlihat di celah gorden)
          BasePageLayout(
            isDark: false,
            backgroundChildren: [
              Positioned(
                bottom: -60,
                left: -100,
                child: Opacity(
                  opacity: 0.6,
                  child: Image.asset(
                    'assets/images/hiasan.png',
                    height: 380,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ],
            child: Center(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return SlideTransition(
                    position: _logoFlyUp,
                    child: FadeTransition(
                      opacity: _logoFadeIn,
                      child: Image.asset('assets/images/logo.png', width: 250),
                    ),
                  );
                },
              ),
            ),
          ),

          // 2. Tirai Custom Draw
          AnimatedBuilder(
            animation: _curtainAnimation,
            builder: (context, child) {
              return CustomPaint(
                painter: CurtainPainter(progress: _curtainAnimation.value),
                size: Size.infinite,
              );
            },
          ),

          // 3. Clean White Overlay (Penutup Awal)
          // Ini yang bikin transisi dari Native Splash (Putih) ke Flutter (Putih) jadi seamless.
          // Perlahan menghilang (Fade Out) untuk mengungkap Gorden.
          FadeTransition(
            opacity: ReverseAnimation(_whiteOverlayFadeOut),
            child: Container(color: const Color(0xFFFAF7F2)),
          ),
        ],
      ),
    );
  }
}

// Painter Kustom untuk menggambar tirai putih melengkung dengan list kuning
class CurtainPainter extends CustomPainter {
  final double progress;

  CurtainPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final halfWidth = width / 2;

    final Paint curtainPaint = Paint()
      ..color = const Color(0xFFFAF7F2)
      ..style = PaintingStyle.fill;

    final Paint borderPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFD700), Color(0xFFFFE14D), Color(0xFFFFD700)],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, width, height))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;

    // Parameter V-Shape Awal (Saat progress 0.0)
    // Bagian bawah menganga lebar, bagian atas hampir bertemu sesuai referensi gambar
    double initialBottomOffset = halfWidth * 0.45;
    double initialTopOffset = 4.0;
    double initialControlOffset = 10.0;

    // --- Tirai Kiri ---
    Path leftPath = Path();
    leftPath.moveTo(0, 0);

    // X Atas: Bergeser jauh ke luar layar (Pojok atas sering tersisa, jadi multiplier ditingkatkan)
    double topMeetingX =
        (halfWidth - initialTopOffset) - (width * progress * 1.0);
    // X Bawah: Bergeser sangat cepat ke luar layar
    double bottomOpeningX =
        (halfWidth - initialBottomOffset) - (width * progress * 1.5);
    // Control Point: Mengikuti pergerakan agar kurva tetap mulus
    double controlX =
        (halfWidth - initialControlOffset) - (width * progress * 1.0);

    leftPath.lineTo(topMeetingX, 0);
    leftPath.quadraticBezierTo(
      controlX,
      height / 2.5, // Tekukan curve lebih ke atas agar bawah menganga lebar
      bottomOpeningX,
      height,
    );
    leftPath.lineTo(0, height);
    leftPath.close();
    canvas.drawPath(leftPath, curtainPaint);

    // List Kuning Kiri
    Path leftBorderPath = Path();
    leftBorderPath.moveTo(topMeetingX, 0);
    leftBorderPath.quadraticBezierTo(
      controlX,
      height / 2.5,
      bottomOpeningX,
      height,
    );
    canvas.drawPath(leftBorderPath, borderPaint);

    // --- Tirai Kanan ---
    Path rightPath = Path();
    rightPath.moveTo(width, 0);

    double topMeetingXRight =
        (halfWidth + initialTopOffset) + (width * progress * 1.0);
    double bottomOpeningXRight =
        (halfWidth + initialBottomOffset) + (width * progress * 1.5);
    double controlXRight =
        (halfWidth + initialControlOffset) + (width * progress * 1.0);

    rightPath.lineTo(topMeetingXRight, 0);
    rightPath.quadraticBezierTo(
      controlXRight,
      height / 2.5,
      bottomOpeningXRight,
      height,
    );
    rightPath.lineTo(width, height);
    rightPath.close();
    canvas.drawPath(rightPath, curtainPaint);

    // List Kuning Kanan
    Path rightBorderPath = Path();
    rightBorderPath.moveTo(topMeetingXRight, 0);
    rightBorderPath.quadraticBezierTo(
      controlXRight,
      height / 2.5,
      bottomOpeningXRight,
      height,
    );
    canvas.drawPath(rightBorderPath, borderPaint);
  }

  @override
  bool shouldRepaint(CurtainPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

// Clipper kustom untuk efek Melengkung (Curved) sesuai referensi gorden

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _isIndonesia = true;
  bool _isDarkMode = false;

  // Localization Map
  String t(String id, String en) => _isIndonesia ? id : en;

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      HomePage(
        isIndo: _isIndonesia,
        translate: t,
        isDark: _isDarkMode,
        onFAQ: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) => FAQPage(
                isIndo: _isIndonesia,
                translate: t,
                isDark: _isDarkMode,
              ),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    return FadeTransition(opacity: animation, child: child);
                  },
              transitionDuration: const Duration(milliseconds: 400),
            ),
          );
        },
        onNavigate: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
      BelajarBatikPage(
        isIndo: _isIndonesia,
        translate: t,
        isDark: _isDarkMode,
        onBack: () => setState(() => _currentIndex = 0),
      ),
      Center(child: Text(t('Games', 'Games'))),
      PengaturanPage(
        isIndo: _isIndonesia,
        translate: t,
        isDark: _isDarkMode,
        onBack: () => setState(() => _currentIndex = 0),
        onLanguageToggle: () {
          setState(() {
            _isIndonesia = !_isIndonesia;
          });
        },
        onThemeToggle: () {
          setState(() {
            _isDarkMode = !_isDarkMode;
          });
        },
      ),
      TentangKamiPage(
        isIndo: _isIndonesia,
        translate: t,
        isDark: _isDarkMode,
        onBack: () => setState(() => _currentIndex = 0),
      ),
    ];

    return Scaffold(
      backgroundColor: _isDarkMode
          ? const Color(0xFF121212)
          : const Color(0xFFFAF7F2),
      extendBody: true,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        transitionBuilder: (Widget child, Animation<double> animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: Container(
          key: ValueKey<int>(_currentIndex),
          child: pages[_currentIndex],
        ),
      ),
      bottomNavigationBar: CustomBottomNavBar(
        currentIndex: _currentIndex,
        isIndo: _isIndonesia,
        translate: t,
        isDark: _isDarkMode,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
      ),
    );
  }
}

class BasePageLayout extends StatelessWidget {
  final Widget child;
  final List<Widget>? backgroundChildren;
  final bool isDark;

  const BasePageLayout({
    super.key,
    required this.child,
    this.backgroundChildren,
    this.isDark = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: isDark ? const Color(0xFF121212) : const Color(0xFFFAF7F2),
      child: Stack(
        children: [
          IgnorePointer(
            child: Stack(
              children: [
                Positioned(
                  top: 100,
                  left: -80,
                  child: _buildPinggiran(isLeft: true),
                ),
                Positioned(
                  top: 0,
                  right: -80,
                  child: _buildPinggiran(isLeft: false),
                ),
                ...?backgroundChildren,
              ],
            ),
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildPinggiran({required bool isLeft}) {
    return Transform.scale(
      scale: 1.0,
      child: Transform.flip(
        flipX: isLeft,
        child: Image.asset(
          'assets/images/pinggiran.png',
          height: 220,
          fit: BoxFit.contain,
          opacity: isDark ? const AlwaysStoppedAnimation(0.4) : null,
          errorBuilder: (context, error, stackTrace) =>
              const SizedBox(width: 100, height: 100),
        ),
      ),
    );
  }
}

class HomePage extends StatelessWidget {
  final bool isIndo;
  final String Function(String, String) translate;
  final bool isDark;
  final VoidCallback onFAQ;
  final Function(int) onNavigate;

  const HomePage({
    super.key,
    required this.isIndo,
    required this.translate,
    required this.isDark,
    required this.onFAQ,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    return BasePageLayout(
      isDark: isDark,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          child: Column(
            children: [
              const SizedBox(height: 20),
              Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    height: 200,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.ac_unit, size: 100),
                  ),
                  Positioned(
                    right: 5,
                    top: 85, // Sejajar di samping logo
                    child: GestureDetector(
                      onTap: onFAQ,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD2896F),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          'FAQ',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Stack(
                  children: [
                    // The Unified Menu Image
                    Image.asset(
                      isIndo
                          ? 'assets/images/menu_utama.png'
                          : 'assets/images/menu_utama_ingg.png',
                      width: double.infinity,
                      fit: BoxFit.contain,
                    ),
                    // Invisible Touch Areas (Hit-test)
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          double w = constraints.maxWidth;
                          double h = constraints.maxHeight;
                          return Stack(
                            children: [
                              // Mulai Game (Top Left)
                              Positioned(
                                left: 0,
                                top: 0,
                                width: w * 0.48,
                                height: h * 0.6,
                                child: GestureDetector(
                                  onTap: () => onNavigate(2),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(color: Colors.transparent),
                                ),
                              ),
                              // Belajar Batik (Top Right)
                              Positioned(
                                right: 0,
                                top: 0,
                                width: w * 0.48,
                                height: h * 0.38,
                                child: GestureDetector(
                                  onTap: () => onNavigate(1),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(color: Colors.transparent),
                                ),
                              ),
                              // Pengaturan (Bottom Left)
                              Positioned(
                                left: 0,
                                bottom: 0,
                                width: w * 0.48,
                                height: h * 0.38,
                                child: GestureDetector(
                                  onTap: () => onNavigate(3),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(color: Colors.transparent),
                                ),
                              ),
                              // Tentang Aplikasi (Bottom Right)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                width: w * 0.48,
                                height: h * 0.6,
                                child: GestureDetector(
                                  onTap: () => onNavigate(4),
                                  behavior: HitTestBehavior.opaque,
                                  child: Container(color: Colors.transparent),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 150),
            ],
          ),
        ),
      ),
    );
  }
}

class BelajarBatikPage extends StatelessWidget {
  final bool isIndo;
  final String Function(String, String) translate;
  final bool isDark;
  final VoidCallback? onBack;

  const BelajarBatikPage({
    super.key,
    required this.isIndo,
    required this.translate,
    required this.isDark,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return BasePageLayout(
      isDark: isDark,
      backgroundChildren: [
        Positioned(
          bottom: -60,
          left: -100,
          child: IgnorePointer(
            child: Image.asset(
              'assets/images/hiasan.png',
              height: 380,
              fit: BoxFit.contain,
              opacity: isDark ? const AlwaysStoppedAnimation(0.4) : null,
              errorBuilder: (context, error, stackTrace) =>
                  const SizedBox.shrink(),
            ),
          ),
        ),
      ],
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Row(
                children: [
                  GestureDetector(
                    onTap: () => onBack?.call(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD2896F),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                translate('Belajar Batik Nusantara', 'Learn Nusantara Batik'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: isDark
                      ? const Color(0xFFE0B09A)
                      : const Color(0xFFB07A65),
                ),
              ),
              const SizedBox(height: 20),
              GridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.82,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildBatikCard(
                    context,
                    name: 'Batik Lasem',
                    origin: 'Rembang',
                    imageUrl: 'assets/images/batiklasem.jpg',
                    philosophy:
                        'Motif Lasem dikenal dengan warna merah menyala, simbol keberanian dan semangat hidup. Ada pengaruh budaya Tionghoa di dalamnya.',
                    philosophyEn:
                        'The Lasem motif is known for its bright red color, a symbol of courage and zest for life. There is a Chinese cultural influence in it.',
                    meaning:
                        'Harapan agar pemakainya memiliki jiwa berani, penuh semangat, dan menjunjung tinggi keberagaman.',
                    meaningEn:
                        'The hope that the wearer has a brave soul, full of enthusiasm, and upholds diversity.',
                  ),
                  _buildBatikCard(
                    context,
                    name: 'Batik Gentongan',
                    origin: 'Madura',
                    imageUrl: 'assets/images/batikmadura.jpg',
                    philosophy:
                        'Proses pembuatannya sangat lama karena menggunakan pewarna alami dari gentong tanah liat. Filosofinya adalah kesabaran, ketekunan, dan ketelatenan',
                    philosophyEn:
                        'The manufacturing process takes a long time because it uses natural dyes from clay jars. Its philosophy is patience, persistence, and meticulousness',
                    meaning:
                        'Melambangkan karakter yang sabar, teliti, dan menghargai proses dalam mencapai tujuan.',
                    meaningEn:
                        'Symbolizes a character that is patient, thorough, and appreciates the process in achieving goals.',
                  ),
                  _buildBatikCard(
                    context,
                    name: 'Batik Truntum',
                    origin: 'Surakarta',
                    imageUrl: 'assets/images/batiktruntum.jpg',
                    philosophy:
                        'Diciptakan oleh Permaisuri Sunan Pakubuwana III sebagai simbol cinta yang tumbuh kembali (truntum = menuntun).',
                    philosophyEn:
                        'Created by the Empress of Sunan Pakubuwana III as a symbol of regrowing love (truntum = to lead/guide).',
                    meaning:
                        'Harapan agar cinta kasih terus bertumbuh, menuntun dalam hubungan rumah tangga dan kehidupan sosial.',
                    meaningEn:
                        'The hope that love and affection continue to grow, guiding in domestic relationships and social life.',
                  ),
                  _buildBatikCard(
                    context,
                    name: 'Batik Mega',
                    origin: 'Cirebon',
                    imageUrl: 'assets/images/batikmega.png',
                    philosophy:
                        'Motif awan yang menggambarkan keteduhan dan kesabaran.',
                    philosophyEn: 'A cloud motif depicting shade and patience.',
                    meaning:
                        'Pemakainya diharapkan mampu menghadapi hidup dengan tenang, sabar, dan tidak mudah terpancing emosi.',
                    meaningEn:
                        'The wearer is expected to be able to face life calmly, patiently, and not be easily provoked by emotions.',
                  ),
                  _buildBatikCard(
                    context,
                    name: 'Batik Ceplok',
                    origin: 'Yogyakarta',
                    imageUrl: 'assets/images/batikceplok.jpg',
                    philosophy:
                        'Motif geometris yang berulang-ulang, melambangkan keteraturan dan keseimbangan.',
                    philosophyEn:
                        'Repeating geometric motifs, symbolizing order and balance.',
                    meaning:
                        'Mengajarkan pentingnya keseimbangan hidup, konsistensi, dan keselarasan dengan lingkungan.',
                    meaningEn:
                        'Teaches the importance of life balance, consistency, and harmony with the environment.',
                  ),
                  _buildBatikCard(
                    context,
                    name: 'Batik Semen',
                    origin: 'Yogyakarta',
                    imageUrl: 'assets/images/batiksemen.jpg',
                    philosophy:
                        'Motif semen banyak berisi bentuk tumbuhan, hewan, dan gunung, melambangkan kesuburan serta kehidupan.',
                    philosophyEn:
                        'Semen motifs contain many forms of plants, animals, and mountains, symbolizing fertility and life.',
                    meaning:
                        'Harapan agar manusia selalu hidup harmonis dengan alam, membawa kesuburan, kemakmuran, dan keberlanjutan.',
                    meaningEn:
                        'The hope that humans always live in harmony with nature, bringing fertility, prosperity, and sustainability.',
                  ),
                ],
              ),
              const SizedBox(height: 150),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBatikCard(
    BuildContext context, {
    required String name,
    required String origin,
    required String imageUrl,
    required String philosophy,
    required String philosophyEn,
    required String meaning,
    required String meaningEn,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) =>
                BatikDetailPage(
                  name: name,
                  origin: origin,
                  imageUrl: imageUrl,
                  philosophy: translate(philosophy, philosophyEn),
                  meaning: translate(meaning, meaningEn),
                  isDark: isDark,
                  translate: translate,
                ),
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 400),
          ),
        );
      },
      child: BatikCard(
        name: name,
        origin: origin,
        imageUrl: imageUrl,
        translate: translate,
        isDark: isDark,
      ),
    );
  }
}

class BatikCard extends StatelessWidget {
  final String name;
  final String origin;
  final String imageUrl;
  final String Function(String, String) translate;
  final bool isDark;

  const BatikCard({
    super.key,
    required this.name,
    required this.origin,
    required this.imageUrl,
    required this.translate,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2D2D2D) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 80 : 20),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFFFD700), width: 2),
              image: DecorationImage(
                image: AssetImage(imageUrl),
                fit: BoxFit.cover,
                onError: (exception, stackTrace) =>
                    const AssetImage('assets/images/logo.png'),
              ),
            ),
          ),
          const SizedBox(height: 18),
          _buildRow(translate('Nama :', 'Name :'), name, true),
          const SizedBox(height: 8),
          _buildRow(translate('Dari :', 'From :'), origin, false),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, bool isBold) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? const Color(0xFFE0B09A) : const Color(0xFFB07A65),
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isDark ? const Color(0xFFE0B09A) : const Color(0xFFB07A65),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class BatikDetailPage extends StatefulWidget {
  final String name;
  final String origin;
  final String imageUrl;
  final String philosophy;
  final String meaning;
  final bool isDark;
  final String Function(String, String) translate;

  const BatikDetailPage({
    super.key,
    required this.name,
    required this.origin,
    required this.imageUrl,
    required this.philosophy,
    required this.meaning,
    required this.isDark,
    required this.translate,
  });

  @override
  State<BatikDetailPage> createState() => _BatikDetailPageState();
}

class _BatikDetailPageState extends State<BatikDetailPage> {
  bool _showSuccess = false;

  void _onAdd() {
    if (_showSuccess) return;
    setState(() {
      _showSuccess = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showSuccess = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.isDark ? const Color(0xFF121212) : Colors.white,
      body: BasePageLayout(
        isDark: widget.isDark,
        backgroundChildren: [
          Positioned(
            bottom: -60,
            left: -100,
            child: IgnorePointer(
              child: Image.asset(
                'assets/images/hiasan.png',
                height: 380,
                fit: BoxFit.contain,
                opacity: widget.isDark
                    ? const AlwaysStoppedAnimation(0.4)
                    : null,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
          ),
        ],
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD2896F),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  widget.translate(
                    'Belajar Batik Nusantara',
                    'Learn Nusantara Batik',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: widget.isDark
                        ? const Color(0xFFE0B09A)
                        : const Color(0xFFB07A65),
                  ),
                ),
                const SizedBox(height: 25),
                // Large Image Card
                Container(
                  width: double.infinity,
                  height: 230,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(40),
                        blurRadius: 15,
                        offset: const Offset(0, 8),
                      ),
                    ],
                    image: DecorationImage(
                      image: AssetImage(widget.imageUrl),
                      fit: BoxFit.cover,
                      onError: (e, s) =>
                          const AssetImage('assets/images/logo.png'),
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                // Content Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: widget.isDark
                        ? const Color(0xFF2D2D2D)
                        : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: (widget.isDark ? 60 : 15) / 255.0,
                        ),
                        blurRadius: 15,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.translate('Asal dari', 'Origin from')} ${widget.origin}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFB07A65),
                        ),
                      ),
                      const SizedBox(height: 20),
                      RichText(
                        textAlign: TextAlign.justify,
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.6,
                            color: widget.isDark
                                ? const Color(0xFFE0B09A)
                                : const Color(0xFFB07A65),
                            fontFamily: GoogleFonts.outfit().fontFamily,
                          ),
                          children: [
                            TextSpan(
                              text:
                                  '${widget.translate('Filosofi', 'Philosophy')}: ',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(text: widget.philosophy),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      RichText(
                        textAlign: TextAlign.justify,
                        text: TextSpan(
                          style: TextStyle(
                            fontSize: 16,
                            height: 1.6,
                            color: widget.isDark
                                ? const Color(0xFFE0B09A)
                                : const Color(0xFFB07A65),
                            fontFamily: GoogleFonts.outfit().fontFamily,
                          ),
                          children: [
                            TextSpan(
                              text: '${widget.translate('Makna', 'Meaning')}: ',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            TextSpan(text: widget.meaning),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                      // Notification & Button Area
                      Stack(
                        alignment: Alignment.center,
                        clipBehavior: Clip.none,
                        children: [
                          // Main Button (Full Width)
                          GestureDetector(
                            onTap: _onAdd,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEB3B),
                                borderRadius: BorderRadius.circular(30),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                      alpha: 30 / 255.0,
                                    ),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    widget.translate(
                                      'Tambah Pengetahuan',
                                      'Gain Knowledge',
                                    ),
                                    style: const TextStyle(
                                      color: Color(0xFF8D6252),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(
                                    Icons.add_circle,
                                    color: Color(0xFF2ECC71),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          // Success Notification Overlay (Animated Pop-up)
                          AnimatedPositioned(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutBack,
                            top: _showSuccess ? -10 : 0,
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              opacity: _showSuccess ? 1 : 0,
                              child: IgnorePointer(
                                child: Container(
                                  width: 200,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF2ECC71),
                                    borderRadius: BorderRadius.circular(30),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 50 / 255.0,
                                        ),
                                        blurRadius: 12,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        widget.translate(
                                          'Berhasil Ditambahkan',
                                          'Successfully Added',
                                        ),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.all(2),
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.priority_high,
                                          color: Color(0xFF2ECC71),
                                          size: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 120),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CustomBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final bool isIndo;
  final String Function(String, String) translate;
  final Function(int) onTap;
  final bool isDark;

  const CustomBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.isIndo,
    required this.translate,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 16, bottom: 24),
      child: SizedBox(
        height: 90,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            Container(
              height: 64,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF1E1E1E).withValues(alpha: 0.95)
                    : Colors.white.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: (isDark ? 100 : 20) / 255.0,
                    ),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildNavItem(
                    0,
                    Icons.home_outlined,
                    translate('Beranda', 'Home'),
                  ),
                  _buildNavItem(
                    1,
                    Icons.turned_in_not,
                    translate('Belajar Batik', 'Learn Batik'),
                  ),
                  const SizedBox(width: 60),
                  _buildNavItem(
                    3,
                    Icons.settings_outlined,
                    translate('Pengaturan', 'Settings'),
                  ),
                  _buildNavItem(
                    4,
                    Icons.info_outline,
                    translate('Tentang Kami', 'About Us'),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              child: GestureDetector(
                onTap: () => onTap(2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFFD2896F)
                            : const Color(0xFF8B4513),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.videogame_asset_outlined,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      translate('Games', 'Games'),
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark
                            ? const Color(0xFFE0B09A)
                            : const Color(0xFF8B4513),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isActive = currentIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => onTap(index),
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isActive
                  ? (isDark ? const Color(0xFFE0B09A) : const Color(0xFF8B4513))
                  : (isDark ? Colors.grey[600] : Colors.grey),
              size: 24,
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: isActive
                    ? (isDark
                          ? const Color(0xFFE0B09A)
                          : const Color(0xFF8B4513))
                    : (isDark ? Colors.grey[600] : Colors.grey),
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TentangKamiPage extends StatelessWidget {
  final bool isIndo;
  final String Function(String, String) translate;
  final bool isDark;
  final VoidCallback? onBack;

  const TentangKamiPage({
    super.key,
    required this.isIndo,
    required this.translate,
    required this.isDark,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return BasePageLayout(
      isDark: isDark,
      child: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 10),
              // Back Button Row
              Row(
                children: [
                  GestureDetector(
                    onTap: () => onBack?.call(),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD2896F),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.arrow_back,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // Titles
              Center(
                child: Column(
                  children: [
                    Text(
                      translate('Tentang Kami', 'About Us'),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? const Color(0xFFE0B09A)
                            : const Color(0xFFB07A65),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      translate(
                        'Tebak Gambar Batik Nusantara',
                        'Guess the Nusantara Batik',
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? const Color(0xFFE0B09A).withAlpha(180)
                            : const Color(0xFFB07A65).withAlpha(180),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Main Content Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2D2D2D) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFE0B09A).withAlpha(60)
                        : const Color(0xFFB07A65).withAlpha(100),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(isDark ? 50 : 15),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Text(
                  translate(
                    'Aplikasi ini dibuat dengan tujuan untuk memperkenalkan, melestarikan, dan menumbuhkan rasa cinta terhadap warisan budaya Indonesia, khususnya batik yang telah diakui dunia sebagai warisan budaya tak benda oleh UNESCO.\n\n'
                        'Melalui permainan interaktif, pengguna tidak hanya diajak untuk menebak gambar motif batik, tetapi juga dapat mempelajari asal-usul, filosofi, serta makna mendalam yang terkandung dalam setiap motif batik Nusantara. Dengan begitu, aplikasi ini tidak sekadar menjadi hiburan, tetapi juga menjadi sarana edukasi yang menyenangkan dan mudah diakses oleh semua kalangan.\n\n'
                        'Dengan katalog batik yang lengkap, penjelasan detail setiap motif, hingga fitur pencapaian skor dan lencana, aplikasi ini diharapkan mampu memberikan pengalaman belajar budaya yang lebih seru, mendalam, dan bermakna.',
                    'This application was created with the aim of introducing, preserving, and fostering a sense of love for Indonesian cultural heritage, especially batik which has been recognized by the world as an intangible cultural heritage by UNESCO.\n\n'
                        'Through interactive games, users are not only invited to guess batik motif images, but can also learn about the origin, philosophy, and deep meaning contained in each Nusantara batik motif. That way, this application is not just entertainment, but also a fun and easily accessible educational tool for everyone.\n\n'
                        'With a complete batik catalog, detailed explanations of each motif, to score and badge achievement features, this application is expected to be able to provide a more exciting, deep, and meaningful cultural learning experience.',
                  ),
                  textAlign: TextAlign.justify,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.6,
                    color: isDark
                        ? const Color(0xFFE0B09A)
                        : const Color(0xFFB07A65),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Mission Points Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2D2D2D) : Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFFE0B09A).withAlpha(60)
                        : const Color(0xFFB07A65).withAlpha(100),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withAlpha(isDark ? 50 : 15),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    _buildMissionPoint(
                      translate(
                        'Edukasi tentang ragam motif batik Nusantara dari berbagai daerah di Indonesia.',
                        'Education on various Nusantara batik motifs from various regions in Indonesia.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMissionPoint(
                      translate(
                        'Menumbuhkan rasa bangga dan cinta terhadap budaya Indonesia.',
                        'Fostering a sense of pride and love for Indonesian culture.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMissionPoint(
                      translate(
                        'Menghadirkan pengalaman belajar interaktif yang mudah diakses kapan saja dan di mana saja.',
                        'Delivering an interactive learning experience that is easily accessible anytime and anywhere.',
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildMissionPoint(
                      translate(
                        'Mendorong generasi muda untuk lebih mengenal, menghargai, dan melestarikan batik sebagai identitas bangsa.',
                        'Encouraging the younger generation to get to know, appreciate, and preserve batik as a national identity.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 150),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMissionPoint(String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFFE0B09A) : const Color(0xFFB07A65),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontSize: 15,
              height: 1.4,
              color: isDark ? const Color(0xFFE0B09A) : const Color(0xFFB07A65),
            ),
          ),
        ),
      ],
    );
  }
}

class FAQPage extends StatelessWidget {
  final bool isIndo;
  final String Function(String, String) translate;
  final bool isDark;

  const FAQPage({
    super.key,
    required this.isIndo,
    required this.translate,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.white,
      body: BasePageLayout(
        isDark: isDark,
        backgroundChildren: [
          Positioned(
            bottom: -60,
            left: -100,
            child: IgnorePointer(
              child: Opacity(
                opacity: isDark ? 0.3 : 0.6,
                child: Image.asset(
                  'assets/images/hiasan.png',
                  height: 380,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        ],
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const SizedBox(height: 10),
                // Back Button Row
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.maybePop(context),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD2896F),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Main Title
                Text(
                  translate('Bantuan', 'Help Center'),
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? const Color(0xFFE0B09A)
                        : const Color(0xFFB07A65),
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 20),
                // FAQ Header
                Row(
                  children: [
                    Text(
                      'FAQ',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: isDark
                            ? const Color(0xFFE0B09A)
                            : const Color(0xFFB07A65),
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      translate('Sering ditanyakan', 'Frequently asked'),
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark
                            ? const Color(0xFFE0B09A)
                            : const Color(0xFFB07A65),
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                // Question Items (Dropdown)
                FAQItem(
                  question: translate(
                    'Apa itu Batik Nusantara?',
                    'What is Batik Nusantara?',
                  ),
                  answer: translate(
                    'Batik Nusantara adalah warisan budaya Indonesia yang dibuat dengan teknik khusus menggunakan malam (lilin) dan pewarna alami. Setiap motif memiliki makna dan filosofi yang berbeda sesuai daerah asalnya.',
                    'Batik Nusantara is an Indonesian cultural heritage made with special techniques using wax (malam) and natural dyes. Each motif has its own meaning and philosophy according to its region of origin.',
                  ),
                  isDark: isDark,
                ),
                FAQItem(
                  question: translate(
                    'Bagaimana cara memainkan game ini?',
                    'How to play this game?',
                  ),
                  answer: translate(
                    'Pilih level kesulitan → lihat gambar batik → pilih jawaban yang menurutmu benar → dapatkan skor sesuai jawaban.',
                    'Choose difficulty level → see batik image → choose the answer you think is correct → get score according to the answer.',
                  ),
                  isDark: isDark,
                ),
                FAQItem(
                  question: translate(
                    'Apakah aplikasi ini gratis?',
                    'Is this app free?',
                  ),
                  answer: translate(
                    'Ya, aplikasi ini dapat digunakan secara gratis. Semua konten belajar batik dan permainan tersedia tanpa biaya.',
                    'Yes, this application can be used for free. All batik learning content and games are available at no cost.',
                  ),
                  isDark: isDark,
                ),
                FAQItem(
                  question: translate(
                    'Apakah aplikasi ini bisa digunakan offline?',
                    'Can this app be used offline?',
                  ),
                  answer: translate(
                    'Sebagian fitur seperti belajar batik bisa diakses offline. Namun, beberapa pembaruan konten membutuhkan koneksi internet.',
                    'Some features like learning batik can be accessed offline. However, some content updates require an internet connection.',
                  ),
                  isDark: isDark,
                ),
                FAQItem(
                  question: translate(
                    'Apakah data skor saya tersimpan?',
                    'Is my score data saved?',
                  ),
                  answer: translate(
                    'Ya, skor dan pencapaianmu akan tersimpan di akun aplikasi, sehingga bisa dilihat kembali di menu Skor & Pencapaian.',
                    'Yes, your score and achievements will be saved in the application account, so they can be viewed again in the Score & Achievements menu.',
                  ),
                  isDark: isDark,
                ),
                const SizedBox(height: 20),
                // Contact Developer Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF2D2D2D) : Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(isDark ? 80 : 15),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(
                                  0xFFE0B09A,
                                ).withValues(alpha: 30 / 255.0)
                              : const Color(0xFFB07A65).withAlpha(20),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          Icons.chat_bubble_outline,
                          color: isDark
                              ? const Color(0xFFE0B09A)
                              : const Color(0xFFB07A65),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            translate('Kontak Pengembang', 'Contact Developer'),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: isDark
                                  ? const Color(0xFFE0B09A)
                                  : const Color(0xFFB07A65),
                              decoration: TextDecoration.none,
                            ),
                          ),
                          Text(
                            'admin@gmail.com',
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? const Color(0xFFE0B09A).withAlpha(150)
                                  : const Color(0xFFB07A65).withAlpha(150),
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 150),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class FAQItem extends StatefulWidget {
  final String question;
  final String answer;
  final bool isDark;

  const FAQItem({
    super.key,
    required this.question,
    required this.answer,
    required this.isDark,
  });

  @override
  State<FAQItem> createState() => _FAQItemState();
}

class _FAQItemState extends State<FAQItem> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.only(bottom: 12),
      width: double.infinity,
      decoration: BoxDecoration(
        color: widget.isDark
            ? const Color(0xFF8D6252)
            : const Color(0xFFB07A65),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(widget.isDark ? 50 : 20),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            setState(() {
              _isExpanded = !_isExpanded;
            });
          },
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.question,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Icon(
                      _isExpanded
                          ? Icons.keyboard_arrow_down
                          : Icons.chevron_right,
                      color: Colors.white,
                      size: 24,
                    ),
                  ],
                ),
                AnimatedCrossFade(
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      widget.answer,
                      textAlign: TextAlign.justify,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withAlpha(230),
                        decoration: TextDecoration.none,
                        height: 1.5,
                      ),
                    ),
                  ),
                  crossFadeState: _isExpanded
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  duration: const Duration(milliseconds: 300),
                  sizeCurve: Curves.fastOutSlowIn,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PengaturanPage extends StatefulWidget {
  final bool isIndo;
  final String Function(String, String) translate;
  final bool isDark;
  final VoidCallback onLanguageToggle;
  final VoidCallback onThemeToggle;
  final VoidCallback? onBack;

  const PengaturanPage({
    super.key,
    required this.isIndo,
    required this.translate,
    required this.isDark,
    required this.onLanguageToggle,
    required this.onThemeToggle,
    this.onBack,
  });

  @override
  State<PengaturanPage> createState() => _PengaturanPageState();
}

class _PengaturanPageState extends State<PengaturanPage> {
  bool _isNotificationOn = true;
  bool _showResetSuccess = false;

  void _onReset() {
    if (_showResetSuccess) return;
    setState(() {
      _showResetSuccess = true;
    });
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        setState(() {
          _showResetSuccess = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        BasePageLayout(
          isDark: widget.isDark,
          child: SafeArea(
            bottom: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => widget.onBack?.call(),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFD2896F),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.translate('Pengaturan Aplikasi', 'App Settings'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: widget.isDark
                          ? const Color(0xFFE0B09A)
                          : const Color(0xFFB07A65),
                    ),
                  ),
                  const SizedBox(height: 30),
                  _buildSettingItem(
                    icon: Icons.language,
                    title: widget.translate('Bahasa', 'Language'),
                    trailing: _buildSettingSwitch(
                      isActive: widget.isIndo,
                      hasFlag: true,
                      inactiveColor: Colors.yellow,
                      onToggle: widget.onLanguageToggle,
                    ),
                  ),
                  _buildSettingItem(
                    icon: Icons.refresh,
                    title: widget.translate(
                      'Reset Skor & Progres',
                      'Reset Score & Progress',
                    ),
                    trailing: GestureDetector(
                      onTap: _onReset,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.yellow,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.translate('Reset', 'Reset'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB07A65),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _buildSettingItem(
                    icon: Icons.notifications_none,
                    title: widget.translate('Notifikasi', 'Notifications'),
                    trailing: _buildSettingSwitch(
                      isActive: _isNotificationOn,
                      onToggle: () => setState(
                        () => _isNotificationOn = !_isNotificationOn,
                      ),
                    ),
                  ),
                  _buildSettingItem(
                    icon: Icons.brightness_6,
                    title: widget.translate('Tema', 'Theme'),
                    trailing: _buildSettingSwitch(
                      label: widget.isDark
                          ? widget.translate('Gelap', 'Dark')
                          : widget.translate('Terang', 'Light'),
                      isActive: widget.isDark,
                      inactiveColor: Colors.yellow,
                      onToggle: widget.onThemeToggle,
                    ),
                  ),
                  const SizedBox(height: 150),
                ],
              ),
            ),
          ),
        ),
        // Reset Success Notification Pop-up
        Positioned(
          bottom: 150, // Dinaikkan agar tidak menempel navigasi
          left: 0,
          right: 0,
          child: Center(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: _showResetSuccess ? 1 : 0,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutBack,
                offset: _showResetSuccess ? Offset.zero : const Offset(0, 0.5),
                child: Container(
                  width: 280,
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2ECC71),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 50 / 255.0),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          widget.translate(
                            'Scor & Progres Berhasil Di Reset',
                            'Score & Progress Successfully Reset',
                          ),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.priority_high,
                          color: Color(0xFF2ECC71),
                          size: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingItem({
    required IconData icon,
    required String title,
    required Widget trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: widget.isDark ? const Color(0xFF2D2D2D) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: widget.isDark
              ? const Color(0xFFE0B09A).withValues(alpha: 30 / 255.0)
              : const Color(0xFFB07A65).withValues(alpha: 50 / 255.0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: (widget.isDark ? 50 : 15) / 255.0,
            ),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            icon,
            color: widget.isDark
                ? const Color(0xFFE0B09A)
                : const Color(0xFFB07A65),
            size: 28,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: widget.isDark
                    ? const Color(0xFFE0B09A)
                    : const Color(0xFFB07A65),
              ),
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _buildSettingSwitch({
    bool isActive = false,
    bool hasFlag = false,
    String? label,
    Color? inactiveColor,
    required VoidCallback onToggle,
  }) {
    final double thumbWidth = label != null ? 44 : 28;
    return GestureDetector(
      onTap: onToggle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 70,
        height: 32,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isActive
              ? Colors.yellow
              : (inactiveColor ?? const Color(0xFFB07A65)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          children: [
            AnimatedAlign(
              duration: const Duration(milliseconds: 200),
              alignment: isActive
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                width: thumbWidth,
                height: 28,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: hasFlag
                    ? _buildFlag(isActive)
                    : label != null
                    ? Center(
                        child: Text(
                          label,
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB07A65),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlag(bool isIndonesia) {
    if (isIndonesia) {
      return ClipOval(
        child: Column(
          children: [
            Container(height: 14, color: Colors.red),
            Container(height: 14, color: Colors.white),
          ],
        ),
      );
    } else {
      return ClipOval(
        child: Stack(
          children: [
            Column(
              children: List.generate(
                7,
                (i) => Expanded(
                  child: Container(
                    color: i % 2 == 0 ? Colors.red : Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              child: Container(
                width: 14,
                height: 14,
                color: const Color(0xFF002395),
                child: const Center(
                  child: Icon(Icons.star, color: Colors.white, size: 8),
                ),
              ),
            ),
          ],
        ),
      );
    }
  }
}
