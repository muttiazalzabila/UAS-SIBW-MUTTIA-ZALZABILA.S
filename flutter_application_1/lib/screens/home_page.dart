import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/products.dart';
import '../models/product.dart';
import '../widgets/product_card.dart';

const _red = Color(0xFFB8332A);
const _ink = Color(0xFF302B27);
const _muted = Color(0xFF81776E);
const _cream = Color(0xFFFFF5E9);

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _homeKey = GlobalKey();
  final _productsKey = GlobalKey();
  final _aboutKey = GlobalKey();
  final _contactKey = GlobalKey();
  final _pageController = PageController();
  final Map<String, int> _cart = {};
  final List<_IncomingOrder> _orders = [];
  int _activePromo = 0;
  Timer? _promoTimer;

  static const _promos = [
    _Promo(
      eyebrow: 'KHUSUS HARI INI',
      title: 'Diskon 20%',
      description: 'Bikin waktu ngemilmu makin spesial.',
      code: 'PAKAI KODE: DELIGHT20',
      icon: Icons.percent_rounded,
      color: Color(0xFF9D3027),
    ),
    _Promo(
      eyebrow: 'LEBIH BANYAK, LEBIH HAPPY',
      title: 'Beli 2 Gratis 1',
      description: 'Ajak teman menikmati dimsum favorit.',
      code: 'UNTUK SEMUA VARIAN',
      icon: Icons.redeem_rounded,
      color: Color(0xFFC65336),
    ),
    _Promo(
      eyebrow: 'PESAN TANPA KHAWATIR',
      title: 'Gratis Ongkir',
      description: 'Untuk pesanan minimal Rp75.000.',
      code: 'AREA KOTA TERPILIH',
      icon: Icons.delivery_dining_rounded,
      color: Color(0xFFB47A3D),
    ),
    _Promo(
      eyebrow: 'PAKET PALING HEMAT',
      title: 'Paket Dimsum',
      description: 'Empat rasa favorit dalam satu box.',
      code: 'MULAI DARI Rp55.000',
      icon: Icons.lunch_dining_rounded,
      color: Color(0xFF7C5746),
    ),
  ];

  int get _cartCount => _cart.values.fold(0, (total, count) => total + count);

  int get _cartTotal => _cart.entries.fold(0, (total, entry) {
    final product = products.firstWhere((item) => item.id == entry.key);
    return total + product.price * entry.value;
  });

  int get _pendingOrderCount =>
      _orders.where((order) => !order.isConfirmed).length;

  @override
  void initState() {
    super.initState();
    _promoTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      final nextPage = (_activePromo + 1) % _promos.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _promoTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _scrollTo(GlobalKey key) {
    final target = key.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
      alignment: 0.03,
    );
  }

  void _addToCart(Product product) {
    setState(() {
      _cart.update(product.id, (count) => count + 1, ifAbsent: () => 1);
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _ink,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Text('${product.name} berhasil ditambahkan ke keranjang.'),
          action: SnackBarAction(
            label: 'LIHAT',
            textColor: const Color(0xFFFFD28A),
            onPressed: _showCart,
          ),
        ),
      );
  }

  void _changeQuantity(Product product, int delta, StateSetter refreshSheet) {
    setState(() {
      final next = (_cart[product.id] ?? 0) + delta;
      if (next <= 0) {
        _cart.remove(product.id);
      } else {
        _cart[product.id] = next;
      }
    });
    refreshSheet(() {});
  }

  void _showCart() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refreshSheet) => _CartSheet(
          cart: Map<String, int>.of(_cart),
          total: _cartTotal,
          onQuantityChanged: (product, delta) =>
              _changeQuantity(product, delta, refreshSheet),
          onContinueShopping: () => Navigator.pop(sheetContext),
          onCheckout: () => _checkout(sheetContext),
        ),
      ),
    );
  }

  void _showProductDetails(Product product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ProductDetailsSheet(
        product: product,
        onAdd: () {
          Navigator.pop(sheetContext);
          _addToCart(product);
        },
      ),
    );
  }

  Future<void> _checkout(BuildContext sheetContext) async {
    Navigator.pop(sheetContext);
    final orderItems = Map<String, int>.of(_cart);
    final orderTotal = _cartTotal;
    final details = await showDialog<_CheckoutDetails>(
      context: context,
      builder: (dialogContext) => _CheckoutDialog(total: orderTotal),
    );
    if (details != null && mounted) {
      setState(() {
        _orders.insert(
          0,
          _IncomingOrder(
            id: 'ORD-${(_orders.length + 1).toString().padLeft(4, '0')}',
            items: orderItems,
            total: orderTotal,
            buyerName: details.buyerName,
            buyerPhone: details.buyerPhone,
            address: details.address,
            paymentMethod: details.paymentMethod,
            fulfillmentMethod: details.fulfillmentMethod,
          ),
        );
        _cart.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pesanan diterima, menunggu konfirmasi admin.'),
        ),
      );
    }
  }

  void _showAdminOrders() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, refreshSheet) => _AdminOrdersSheet(
          orders: List<_IncomingOrder>.of(_orders),
          onConfirm: (order) {
            setState(() => order.isConfirmed = true);
            refreshSheet(() {});
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            children: [
              _PageSection(
                child: _Header(
                  cartCount: _cartCount,
                  onCartTap: _showCart,
                  pendingOrderCount: _pendingOrderCount,
                  onAdminTap: _showAdminOrders,
                  onHomeTap: () => _scrollTo(_homeKey),
                  onProductsTap: () => _scrollTo(_productsKey),
                  onAboutTap: () => _scrollTo(_aboutKey),
                  onContactTap: () => _scrollTo(_contactKey),
                ),
              ),
              _PageSection(
                key: _homeKey,
                child: _HeroSection(onOrderTap: () => _scrollTo(_productsKey)),
              ),
              const _TrustStrip(),
              _PageSection(
                padding: const EdgeInsets.only(top: 82, bottom: 32),
                child: _PromoSection(
                  pageController: _pageController,
                  activePage: _activePromo,
                  promos: _promos,
                  onPageChanged: (page) => setState(() => _activePromo = page),
                ),
              ),
              _PageSection(
                key: _productsKey,
                padding: const EdgeInsets.fromLTRB(16, 70, 16, 90),
                child: _ProductsSection(
                  onAdd: _addToCart,
                  onImageTap: _showProductDetails,
                ),
              ),
              _PageSection(
                key: _aboutKey,
                padding: const EdgeInsets.only(bottom: 88),
                child: const _AboutSection(),
              ),
              _PageSection(
                key: _contactKey,
                padding: const EdgeInsets.only(bottom: 84),
                child: const _ContactSection(),
              ),
              _Footer(
                onHomeTap: () => _scrollTo(_homeKey),
                onProductsTap: () => _scrollTo(_productsKey),
                onAboutTap: () => _scrollTo(_aboutKey),
                onContactTap: () => _scrollTo(_contactKey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PageSection extends StatelessWidget {
  const _PageSection({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 28),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: child,
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.cartCount,
    required this.onCartTap,
    required this.pendingOrderCount,
    required this.onAdminTap,
    required this.onHomeTap,
    required this.onProductsTap,
    required this.onAboutTap,
    required this.onContactTap,
  });

  final int cartCount;
  final VoidCallback onCartTap;
  final int pendingOrderCount;
  final VoidCallback onAdminTap;
  final VoidCallback onHomeTap;
  final VoidCallback onProductsTap;
  final VoidCallback onAboutTap;
  final VoidCallback onContactTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 700;
        final brand = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 43,
              height: 43,
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const Icon(
                Icons.rice_bowl_rounded,
                color: Colors.white,
                size: 25,
              ),
            ),
            const SizedBox(width: 11),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'dimsum',
                  style: TextStyle(
                    color: _ink,
                    height: 1.05,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                  ),
                ),
                Text(
                  'DELIGHT',
                  style: TextStyle(
                    color: _red,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                  ),
                ),
              ],
            ),
          ],
        );
        final actions = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _AdminButton(count: pendingOrderCount, onTap: onAdminTap),
            const SizedBox(width: 8),
            _CartButton(count: cartCount, onTap: onCartTap),
          ],
        );
        final nav = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _NavButton(label: 'Beranda', onTap: onHomeTap, selected: true),
            _NavButton(label: 'Menu', onTap: onProductsTap),
            _NavButton(label: 'About', onTap: onAboutTap),
            _NavButton(label: 'Contact', onTap: onContactTap),
          ],
        );

        return Padding(
          padding: EdgeInsets.only(top: compact ? 17 : 24, bottom: 18),
          child: Column(
            children: [
              Row(
                children: [
                  brand,
                  const Spacer(),
                  if (!compact) nav,
                  if (!compact) const SizedBox(width: 16),
                  actions,
                ],
              ),
              if (compact)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SizedBox(
                    width: double.infinity,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: nav,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: selected ? _red : _muted,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        textStyle: TextStyle(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      child: Text(label),
    );
  }
}

class _CartButton extends StatelessWidget {
  const _CartButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Tooltip(
          message: 'Keranjang belanja',
          child: Material(
            color: const Color(0xFFF8EFE4),
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(15),
              child: const SizedBox(
                width: 46,
                height: 46,
                child: Icon(Icons.shopping_bag_outlined, color: _ink, size: 21),
              ),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFFCF7), width: 2),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({required this.onOrderTap});

  final VoidCallback onOrderTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final copy = Column(
          crossAxisAlignment: compact
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDE1),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: _red,
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'HANGAT, LEZAT, PENUH CINTA',
                    style: TextStyle(
                      color: _red,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Nikmati Kelezatan Dimsum di Setiap Gigitan!',
              textAlign: compact ? TextAlign.center : TextAlign.left,
              style: Theme.of(context).textTheme.headlineLarge
                  ?.copyWith(fontSize: compact ? 38 : 52, color: _ink),
            ),
            const SizedBox(height: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 450),
              child: Text(
                'Dibuat fresh setiap hari dari bahan pilihan. Temukan '
                'rasa favoritmu dan bawa pulang kebahagiaan hari ini.',
                textAlign: compact ? TextAlign.center : TextAlign.left,
                style: const TextStyle(
                  fontSize: 15,
                  color: _muted,
                  height: 1.7,
                ),
              ),
            ),
            const SizedBox(height: 26),
            Wrap(
              alignment: compact ? WrapAlignment.center : WrapAlignment.start,
              spacing: 13,
              runSpacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: onOrderTap,
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('Pesan Sekarang'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 21,
                      vertical: 17,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: onOrderTap,
                  icon: const Icon(Icons.play_circle_outline_rounded, size: 19),
                  label: const Text('Lihat Menu'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _ink,
                    side: const BorderSide(color: Color(0xFFE9DED1)),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 17,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _MiniRating(),
                SizedBox(width: 10),
                Flexible(
                  child: Text(
                    '4.9/5 dari pelanggan bahagia',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

        final image = SizedBox(
          height: compact ? 290 : 445,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: compact ? 270 : 390,
                height: compact ? 270 : 390,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFE8D0),
                  shape: BoxShape.circle,
                ),
              ),
              Positioned(
                top: compact ? 8 : 13,
                child: Container(
                  width: compact ? 255 : 365,
                  height: compact ? 255 : 365,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFFFFFCF7),
                      width: 10,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Image.asset(
                    products.first.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFF1D1AC),
                      alignment: Alignment.center,
                      child: Text(
                        '🥟',
                        style: TextStyle(fontSize: compact ? 110 : 160),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: compact ? 2 : 18,
                left: compact ? 0 : 4,
                child: _FloatingNote(
                  icon: Icons.favorite_rounded,
                  title: 'Fresh setiap hari',
                  subtitle: 'Dibuat dengan cinta',
                ),
              ),
              Positioned(
                top: compact ? 16 : 43,
                right: compact ? 1 : 0,
                child: Transform.rotate(
                  angle: 0.08,
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: const BoxDecoration(
                      color: _red,
                      shape: BoxShape.circle,
                    ),
                    child: const Column(
                      children: [
                        Text(
                          '100%',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          'ENAK!',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 9,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );

        return Padding(
          padding: EdgeInsets.only(top: compact ? 14 : 32, bottom: 24),
          child: compact
              ? Column(children: [copy, const SizedBox(height: 22), image])
              : Row(
                  children: [
                    Expanded(flex: 11, child: copy),
                    Expanded(flex: 10, child: image),
                  ],
                ),
        );
      },
    );
  }
}

class _MiniRating extends StatelessWidget {
  const _MiniRating();

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.star_rounded, color: Color(0xFFF3A62B), size: 17),
        Icon(Icons.star_rounded, color: Color(0xFFF3A62B), size: 17),
        Icon(Icons.star_rounded, color: Color(0xFFF3A62B), size: 17),
        Icon(Icons.star_rounded, color: Color(0xFFF3A62B), size: 17),
        Icon(Icons.star_rounded, color: Color(0xFFF3A62B), size: 17),
      ],
    );
  }
}

class _FloatingNote extends StatelessWidget {
  const _FloatingNote({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C4E3522),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(icon, color: _red, size: 20),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(color: _muted, fontSize: 9),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.verified_rounded, 'Bahan berkualitas'),
      (Icons.restaurant_rounded, 'Dibuat fresh'),
      (Icons.favorite_border_rounded, 'Rasa istimewa'),
      (Icons.local_shipping_outlined, 'Pesan mudah'),
    ];
    return Container(
      width: double.infinity,
      color: const Color(0xFFFBF4EA),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 19),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 38,
        runSpacing: 15,
        children: items
            .map(
              (item) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.$1, size: 18, color: _red),
                  const SizedBox(width: 8),
                  Text(
                    item.$2,
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
            .toList(),
      ),
    );
  }
}

class _Promo {
  const _Promo({
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.code,
    required this.icon,
    required this.color,
  });

  final String eyebrow;
  final String title;
  final String description;
  final String code;
  final IconData icon;
  final Color color;
}

class _PromoSection extends StatelessWidget {
  const _PromoSection({
    required this.pageController,
    required this.activePage,
    required this.promos,
    required this.onPageChanged,
  });

  final PageController pageController;
  final int activePage;
  final List<_Promo> promos;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _SectionHeading(
          eyebrow: 'PENAWARAN SPESIAL',
          title: 'Ada yang lebih nikmat?',
          subtitle: 'Promo hangat yang sayang untuk dilewatkan.',
        ),
        const SizedBox(height: 26),
        SizedBox(
          height: 215,
          child: PageView.builder(
            controller: pageController,
            itemCount: promos.length,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              final promo = promos[index];
              return AnimatedPadding(
                duration: const Duration(milliseconds: 250),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 30,
                    vertical: 24,
                  ),
                  decoration: BoxDecoration(
                    color: promo.color,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: promo.color.withValues(alpha: 0.22),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final compact = constraints.maxWidth < 530;
                      final text = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            promo.eyebrow,
                            style: const TextStyle(
                              color: Color(0xFFFFD7AE),
                              fontSize: 9,
                              letterSpacing: 1.6,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            promo.title,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: compact ? 30 : 39,
                              letterSpacing: -0.8,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            promo.description,
                            style: const TextStyle(
                              color: Color(0xFFFFF1E5),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 15),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              promo.code,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      );
                      final illustration = Icon(
                        promo.icon,
                        size: compact ? 58 : 104,
                        color: Colors.white.withValues(alpha: 0.88),
                      );
                      if (compact) {
                        return Row(
                          children: [
                            Expanded(child: text),
                            const SizedBox(width: 8),
                            illustration,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: text),
                          const SizedBox(width: 36),
                          Container(
                            width: 145,
                            height: 145,
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: illustration,
                          ),
                          const SizedBox(width: 24),
                        ],
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 15),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            promos.length,
            (index) => AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: activePage == index ? 23 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: activePage == index ? _red : const Color(0xFFE3D8CC),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProductsSection extends StatelessWidget {
  const _ProductsSection({required this.onAdd, required this.onImageTap});

  final ValueChanged<Product> onAdd;
  final ValueChanged<Product> onImageTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _SectionHeading(
          eyebrow: 'DARI DAPUR KAMI',
          title: 'Menu favoritmu',
          subtitle: 'Dibuat fresh, disajikan hangat, dan selalu bikin rindu.',
        ),
        const SizedBox(height: 30),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 560
                ? 2
                : 2;
            final ratio = constraints.maxWidth < 400
                ? 0.61
                : constraints.maxWidth < 560
                ? 0.68
                : 0.91;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: products.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 17,
                mainAxisSpacing: 17,
                childAspectRatio: ratio,
              ),
              itemBuilder: (context, index) => ProductCard(
                product: products[index],
                onAdd: () => onAdd(products[index]),
                onImageTap: () => onImageTap(products[index]),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ProductDetailsSheet extends StatelessWidget {
  const _ProductDetailsSheet({required this.product, required this.onAdd});

  final Product product;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE5DED6),
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: SizedBox(
                  width: double.infinity,
                  height: 210,
                  child: Image.asset(
                    product.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Container(
                      color: const Color(0xFFF4E7D5),
                      alignment: Alignment.center,
                      child: const Text('🥟', style: TextStyle(fontSize: 64)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      product.name,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: _ink, fontSize: 22),
                    ),
                  ),
                  const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFF3A62B),
                    size: 19,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    product.rating.toString(),
                    style: const TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                formatRupiah(product.price),
                style: const TextStyle(
                  color: _red,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Deskripsi makanan',
                style: TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                product.description,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 14,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_shopping_cart_rounded),
                  label: const Text('Tambah ke keranjang'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: _red,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.7,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(color: _ink, fontSize: 34),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: _muted, fontSize: 13, height: 1.5),
        ),
      ],
    );
  }
}

class _AboutSection extends StatelessWidget {
  const _AboutSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(28),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 700;
          final story = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CERITA DIMSUm DELIGHT',
                style: TextStyle(
                  color: _red,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Dibuat sepenuh hati,\\ndinikmati bersama.',
                style: Theme.of(context).textTheme.headlineMedium
                    ?.copyWith(color: _ink, fontSize: compact ? 30 : 37),
              ),
              const SizedBox(height: 14),
              const Text(
                'Berawal dari dapur kecil dan kecintaan pada hidangan '
                'rumahan, Dimsum Delight hadir untuk berbagi dimsum yang '
                'hangat, lezat, dan dibuat dengan bahan berkualitas. Setiap '
                'resep kami racik agar momen sederhana terasa lebih istimewa.',
                style: TextStyle(color: _muted, fontSize: 13, height: 1.75),
              ),
              const SizedBox(height: 22),
              const Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _BenefitChip(
                    icon: Icons.eco_outlined,
                    label: 'Bahan pilihan',
                  ),
                  _BenefitChip(
                    icon: Icons.sanitizer_outlined,
                    label: 'Higienis',
                  ),
                  _BenefitChip(
                    icon: Icons.restaurant_menu_rounded,
                    label: 'Racikan spesial',
                  ),
                ],
              ),
            ],
          );
          final mission = Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(21),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0C49351F),
                  blurRadius: 16,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Visi & Misi',
                  style: TextStyle(
                    color: _ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 13),
                _MissionLine(
                  number: '01',
                  title: 'Rasa yang selalu diingat',
                  description: 'Menghadirkan dimsum berkualitas dengan rasa yang konsisten.',
                ),
                SizedBox(height: 14),
                _MissionLine(
                  number: '02',
                  title: 'Hangat untuk semua',
                  description: 'Membagikan kebahagiaan lewat hidangan yang dibuat sepenuh hati.',
                ),
                SizedBox(height: 14),
                _MissionLine(
                  number: '03',
                  title: 'Pilihan yang terpercaya',
                  description: 'Menjaga kualitas bahan, kebersihan, dan layanan terbaik.',
                ),
              ],
            ),
          );
          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [story, const SizedBox(height: 24), mission],
            );
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(flex: 6, child: story),
              const SizedBox(width: 34),
              Expanded(flex: 5, child: mission),
            ],
          );
        },
      ),
    );
  }
}

class _BenefitChip extends StatelessWidget {
  const _BenefitChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: _red, size: 15),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: _ink,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MissionLine extends StatelessWidget {
  const _MissionLine({
    required this.number,
    required this.title,
    required this.description,
  });

  final String number;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          number,
          style: const TextStyle(
            color: _red,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: _ink,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                description,
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ContactSection extends StatelessWidget {
  const _ContactSection();

  @override
  Widget build(BuildContext context) {
    final contacts = [
      (
        Icons.location_on_outlined,
        'Kunjungi kami',
        'Jl. Kenangan No. 12, Jakarta',
      ),
      (Icons.chat_bubble_outline_rounded, 'WhatsApp', '+62 812-3456-7890'),
      (Icons.mail_outline_rounded, 'Email', 'halo@dimsumdelight.id'),
      (Icons.camera_alt_outlined, 'Instagram', '@dimsumdelight.id'),
    ];
    return Column(
      children: [
        const _SectionHeading(
          eyebrow: 'KAMI SIAP MENYAPA',
          title: 'Yuk, ngobrol dengan kami',
          subtitle: 'Ada pertanyaan atau ingin pesan? Kami siap membantu.',
        ),
        const SizedBox(height: 27),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth < 600 ? 1 : 2;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: contacts.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                mainAxisExtent: 82,
              ),
              itemBuilder: (context, index) {
                final item = contacts[index];
                return Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    border: Border.all(color: const Color(0xFFF0EAE2)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 43,
                        height: 43,
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1E6),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(item.$1, color: _red, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.$2,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.$3,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Hubungi kami di WhatsApp +62 812-3456-7890'),
              ),
            );
          },
          icon: const Icon(Icons.chat_rounded, size: 18),
          label: const Text('Hubungi Kami'),
          style: FilledButton.styleFrom(
            backgroundColor: _red,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 23, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
          ),
        ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({
    required this.onHomeTap,
    required this.onProductsTap,
    required this.onAboutTap,
    required this.onContactTap,
  });

  final VoidCallback onHomeTap;
  final VoidCallback onProductsTap;
  final VoidCallback onAboutTap;
  final VoidCallback onContactTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: const Color(0xFF302B27),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1160),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 650;
              final brand = Column(
                crossAxisAlignment: compact
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 37,
                        height: 37,
                        decoration: BoxDecoration(
                          color: _red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.rice_bowl_rounded,
                          color: Colors.white,
                          size: 21,
                        ),
                      ),
                      const SizedBox(width: 9),
                      const Text(
                        'Dimsum Delight',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const SizedBox(
                    width: 290,
                    child: Text(
                      'Kelezatan dimsum hangat yang dibuat sepenuh hati, '
                      'untuk menemani setiap momen istimewa.',
                      textAlign: TextAlign.left,
                      style: TextStyle(
                        color: Color(0xFFCDC4BB),
                        fontSize: 11,
                        height: 1.6,
                      ),
                    ),
                  ),
                ],
              );
              final links = Wrap(
                alignment: compact ? WrapAlignment.center : WrapAlignment.start,
                spacing: 4,
                children: [
                  _FooterLink(label: 'Beranda', onTap: onHomeTap),
                  _FooterLink(label: 'Menu', onTap: onProductsTap),
                  _FooterLink(label: 'About', onTap: onAboutTap),
                  _FooterLink(label: 'Contact', onTap: onContactTap),
                ],
              );
              if (compact) {
                return Column(
                  children: [
                    brand,
                    const SizedBox(height: 20),
                    links,
                    const Divider(color: Color(0xFF514A44), height: 26),
                    const Text(
                      '© 2026 Dimsum Delight. Dibuat dengan sepenuh hati.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFFB9AFA6), fontSize: 10),
                    ),
                  ],
                );
              }
              return Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [brand, links],
                  ),
                  const Divider(color: Color(0xFF514A44), height: 35),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '© 2026 Dimsum Delight. Dibuat dengan sepenuh hati.',
                      style: TextStyle(color: Color(0xFFB9AFA6), fontSize: 10),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(foregroundColor: const Color(0xFFDED5CC)),
      child: Text(label, style: const TextStyle(fontSize: 11)),
    );
  }
}

class _AdminButton extends StatelessWidget {
  const _AdminButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Tooltip(
          message: 'Pesanan masuk (admin)',
          child: Material(
            color: const Color(0xFFF8EFE4),
            borderRadius: BorderRadius.circular(15),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(15),
              child: const SizedBox(
                width: 46,
                height: 46,
                child: Icon(Icons.fact_check_outlined, color: _ink, size: 21),
              ),
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            top: -5,
            right: -5,
            child: Container(
              constraints: const BoxConstraints(minWidth: 19, minHeight: 19),
              padding: const EdgeInsets.symmetric(horizontal: 5),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFFFFCF7), width: 2),
              ),
              child: Text(
                count > 99 ? '99+' : '$count',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _CartSheet extends StatelessWidget {
  const _CartSheet({
    required this.cart,
    required this.total,
    required this.onQuantityChanged,
    required this.onContinueShopping,
    required this.onCheckout,
  });

  final Map<String, int> cart;
  final int total;
  final void Function(Product product, int delta) onQuantityChanged;
  final VoidCallback onContinueShopping;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final cartProducts = products
        .where((product) => (cart[product.id] ?? 0) > 0)
        .toList();
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.82,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 11),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5DED6),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 20, 13),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Keranjang Belanja',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: _ink, fontSize: 20),
                    ),
                  ),
                  Text(
                    '${cart.values.fold(0, (sum, count) => sum + count)} item',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (cartProducts.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Column(
                  children: [
                    const Icon(
                      Icons.shopping_bag_outlined,
                      color: Color(0xFFD8C9B9),
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Keranjangmu masih kosong',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Yuk, pilih dimsum favoritmu.',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton(
                      onPressed: onContinueShopping,
                      child: const Text('Lihat menu'),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  itemCount: cartProducts.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 22),
                  itemBuilder: (context, index) {
                    final product = cartProducts[index];
                    final quantity = cart[product.id]!;
                    return Row(
                      children: [
                        Container(
                          width: 53,
                          height: 53,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5E5D2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.asset(
                              product.imageAsset,
                              width: 53,
                              height: 53,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  const Center(
                                    child: Text(
                                      '🥟',
                                      style: TextStyle(fontSize: 27),
                                    ),
                                  ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                formatRupiah(product.price * quantity),
                                style: const TextStyle(
                                  color: _red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _QuantityControl(
                          quantity: quantity,
                          onMinus: () => onQuantityChanged(product, -1),
                          onPlus: () => onQuantityChanged(product, 1),
                        ),
                      ],
                    );
                  },
                ),
              ),
            if (cartProducts.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 19),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Total pembayaran',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          formatRupiah(total),
                          style: const TextStyle(
                            color: _ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onCheckout,
                        style: FilledButton.styleFrom(
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Checkout'),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _IncomingOrder {
  _IncomingOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.buyerName,
    required this.buyerPhone,
    required this.address,
    required this.paymentMethod,
    required this.fulfillmentMethod,
  });

  final String id;
  final Map<String, int> items;
  final int total;
  final String buyerName;
  final String buyerPhone;
  final String address;
  final String paymentMethod;
  final String fulfillmentMethod;
  bool isConfirmed = false;
}

class _CheckoutDetails {
  const _CheckoutDetails({
    required this.buyerName,
    required this.buyerPhone,
    required this.address,
    required this.paymentMethod,
    required this.fulfillmentMethod,
  });

  final String buyerName;
  final String buyerPhone;
  final String address;
  final String paymentMethod;
  final String fulfillmentMethod;
}

class _CheckoutDialog extends StatefulWidget {
  const _CheckoutDialog({required this.total});

  final int total;

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  final _formKey = GlobalKey<FormState>();
  final _buyerNameController = TextEditingController();
  final _buyerPhoneController = TextEditingController();
  final _addressController = TextEditingController();
  String _paymentMethod = 'Transfer bank';
  String _fulfillmentMethod = 'Diantar';

  @override
  void dispose() {
    _buyerNameController.dispose();
    _buyerPhoneController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _CheckoutDetails(
        buyerName: _buyerNameController.text.trim(),
        buyerPhone: _buyerPhoneController.text.trim(),
        address: _addressController.text.trim(),
        paymentMethod: _paymentMethod,
        fulfillmentMethod: _fulfillmentMethod,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: const Text('Data pemesanan'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total belanja ${formatRupiah(widget.total)}',
                  style: const TextStyle(
                    color: _red,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  key: const ValueKey('buyer-name'),
                  controller: _buyerNameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama pembeli',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama pembeli wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('buyer-phone'),
                  controller: _buyerPhoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nomor HP wajib diisi.'
                      : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const ValueKey('payment-method'),
                  initialValue: _paymentMethod,
                  decoration: const InputDecoration(
                    labelText: 'Metode pembayaran',
                    border: OutlineInputBorder(),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'Transfer bank',
                      child: Text('Transfer bank'),
                    ),
                    DropdownMenuItem(
                      value: 'E-wallet',
                      child: Text('E-wallet'),
                    ),
                    DropdownMenuItem(
                      value: 'Bayar di tempat',
                      child: Text('Bayar di tempat'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _paymentMethod = value);
                    }
                  },
                ),
                const SizedBox(height: 18),
                const Text(
                  'Pesanan ingin',
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(
                      value: 'Diantar',
                      label: Text('Diantar'),
                      icon: Icon(Icons.delivery_dining_rounded),
                    ),
                    ButtonSegment(
                      value: 'Ambil di tempat',
                      label: Text('Ambil'),
                      icon: Icon(Icons.storefront_outlined),
                    ),
                  ],
                  selected: {_fulfillmentMethod},
                  onSelectionChanged: (selection) =>
                      setState(() => _fulfillmentMethod = selection.first),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const ValueKey('buyer-address'),
                  controller: _addressController,
                  textCapitalization: TextCapitalization.sentences,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Alamat',
                    hintText: _fulfillmentMethod == 'Diantar'
                        ? 'Masukkan alamat pengantaran'
                        : 'Opsional untuk pesanan ambil di tempat',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    if (_fulfillmentMethod == 'Diantar' &&
                        (value == null || value.trim().isEmpty)) {
                      return 'Alamat pengantaran wajib diisi.';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submit,
          style: FilledButton.styleFrom(
            backgroundColor: _red,
            foregroundColor: Colors.white,
          ),
          child: const Text('Selesaikan pesanan'),
        ),
      ],
    );
  }
}

class _AdminOrdersSheet extends StatelessWidget {
  const _AdminOrdersSheet({required this.orders, required this.onConfirm});

  final List<_IncomingOrder> orders;
  final ValueChanged<_IncomingOrder> onConfirm;

  @override
  Widget build(BuildContext context) {
    final pendingCount = orders.where((order) => !order.isConfirmed).length;
    return Container(
      height: MediaQuery.sizeOf(context).height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 11),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFE5DED6),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 20, 13),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pesanan Masuk',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '$pendingCount menunggu',
                    style: const TextStyle(color: _muted, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            if (orders.isEmpty)
              const Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          color: Color(0xFFD8C9B9),
                          size: 48,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada pesanan masuk',
                          style: TextStyle(
                            color: _ink,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else
              Expanded(
                child: ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: orders.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    final orderProducts = products
                        .where((product) => order.items.containsKey(product.id))
                        .toList();
                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFCF7),
                        border: Border.all(color: const Color(0xFFF0EAE2)),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  order.id,
                                  style: const TextStyle(
                                    color: _ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Text(
                                order.isConfirmed ? 'Terkonfirmasi' : 'Baru',
                                style: TextStyle(
                                  color: order.isConfirmed
                                      ? const Color(0xFF378255)
                                      : _red,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          for (final product in orderProducts)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Text(
                                '${product.name} x${order.items[product.id]}',
                                style: const TextStyle(
                                  color: _muted,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          const SizedBox(height: 8),
                          _OrderDetailRow(
                            label: 'Pembeli',
                            value: order.buyerName,
                          ),
                          _OrderDetailRow(
                            label: 'No. HP',
                            value: order.buyerPhone,
                          ),
                          _OrderDetailRow(
                            label: 'Pesanan',
                            value: order.fulfillmentMethod,
                          ),
                          _OrderDetailRow(
                            label: 'Pembayaran',
                            value: order.paymentMethod,
                          ),
                          _OrderDetailRow(
                            label: 'Alamat',
                            value: order.address.isEmpty
                                ? 'Diambil di tempat'
                                : order.address,
                          ),
                          const Divider(height: 20),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  formatRupiah(order.total),
                                  style: const TextStyle(
                                    color: _ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (!order.isConfirmed)
                                FilledButton(
                                  onPressed: () => onConfirm(order),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _red,
                                    foregroundColor: Colors.white,
                                  ),
                                  child: const Text('Konfirmasi'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OrderDetailRow extends StatelessWidget {
  const _OrderDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 88,
            child: Text(
              label,
              style: const TextStyle(color: _muted, fontSize: 12),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                color: _ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityControl extends StatelessWidget {
  const _QuantityControl({
    required this.quantity,
    required this.onMinus,
    required this.onPlus,
  });

  final int quantity;
  final VoidCallback onMinus;
  final VoidCallback onPlus;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFF5E9),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            onPressed: onMinus,
            tooltip: 'Kurangi jumlah',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.remove_rounded, size: 16, color: _red),
          ),
          Text(
            '$quantity',
            style: const TextStyle(
              color: _ink,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          IconButton(
            onPressed: onPlus,
            tooltip: 'Tambah jumlah',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            icon: const Icon(Icons.add_rounded, size: 16, color: _red),
          ),
        ],
      ),
    );
  }
}
