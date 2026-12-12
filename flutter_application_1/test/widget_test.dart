import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_application_1/main.dart';

Future<void> _openStorefront(WidgetTester tester) async {
  await tester.pumpWidget(const DimsumDelightApp());
}

void main() {
  testWidgets('shows the Dimsum Delight storefront', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openStorefront(tester);

    expect(
      find.text('Nikmati Kelezatan Dimsum di Setiap Gigitan!'),
      findsOneWidget,
    );
    expect(find.text('Dimsum Mentai'), findsOneWidget);
    expect(find.text('Dimsum Original'), findsOneWidget);
  });

  testWidgets('adds a product and shows its cart subtotal', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openStorefront(tester);
    await tester.ensureVisible(
      find.byTooltip('Tambah Dimsum Mentai ke keranjang'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah Dimsum Mentai ke keranjang'));
    await tester.pump();

    expect(
      find.text('Dimsum Mentai berhasil ditambahkan ke keranjang.'),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byTooltip('Keranjang belanja'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keranjang belanja'));
    await tester.pumpAndSettle();

    expect(find.text('Keranjang Belanja'), findsOneWidget);
    expect(find.text('Rp30.000'), findsWidgets);
    expect(find.text('Checkout'), findsOneWidget);

    await tester.tap(find.byTooltip('Tambah jumlah'));
    await tester.pump();
    expect(find.text('Rp60.000'), findsWidgets);

    await tester.tap(find.byTooltip('Kurangi jumlah'));
    await tester.pump();
    expect(find.text('Rp30.000'), findsWidgets);
  });

  testWidgets('tapping a product image shows its description', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openStorefront(tester);
    final productImage = find.byKey(const ValueKey('product-image-mentai'));
    await tester.ensureVisible(productImage);
    await tester.pumpAndSettle();
    await tester.tap(productImage);
    await tester.pumpAndSettle();

    expect(find.text('Deskripsi makanan'), findsOneWidget);
    expect(
      find.text(
        'Dimsum lembut dengan saus mentai yang gurih dan creamy, dipanggang '
        'hingga bagian atasnya hangat dan sedikit kecokelatan. Disajikan '
        'dengan taburan nori untuk menambah aroma gurih di setiap gigitan.',
      ),
      findsNWidgets(2),
    );
    expect(find.text('Tambah ke keranjang'), findsOneWidget);
  });

  testWidgets('admin can confirm an incoming order', (tester) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openStorefront(tester);
    await tester.ensureVisible(
      find.byTooltip('Tambah Dimsum Mentai ke keranjang'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah Dimsum Mentai ke keranjang'));
    await tester.pump();

    await tester.ensureVisible(find.byTooltip('Keranjang belanja'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keranjang belanja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('buyer-name')), 'Ayu');
    await tester.enterText(
      find.byKey(const ValueKey('buyer-phone')),
      '081234567890',
    );
    await tester.ensureVisible(find.byKey(const ValueKey('buyer-address')));
    await tester.enterText(
      find.byKey(const ValueKey('buyer-address')),
      'Jl. Melati No. 10',
    );
    await tester.tap(find.text('Selesaikan pesanan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pesanan masuk (admin)'));
    await tester.pumpAndSettle();

    expect(find.text('Pesanan Masuk'), findsOneWidget);
    expect(find.text('ORD-0001'), findsOneWidget);
    expect(find.text('Dimsum Mentai x1'), findsOneWidget);
    expect(find.text('Ayu'), findsOneWidget);
    expect(find.text('081234567890'), findsOneWidget);
    expect(find.text('Jl. Melati No. 10'), findsOneWidget);
    expect(find.text('Transfer bank'), findsOneWidget);
    expect(find.text('Diantar'), findsOneWidget);
    expect(find.text('Baru'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();

    expect(find.text('Terkonfirmasi'), findsOneWidget);
    expect(find.text('Konfirmasi'), findsNothing);
  });

  testWidgets('customer can choose pickup without entering an address', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(430, 932);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openStorefront(tester);
    await tester.ensureVisible(
      find.byTooltip('Tambah Dimsum Mentai ke keranjang'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tambah Dimsum Mentai ke keranjang'));
    await tester.pump();

    await tester.ensureVisible(find.byTooltip('Keranjang belanja'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Keranjang belanja'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('buyer-name')), 'Budi');
    await tester.enterText(
      find.byKey(const ValueKey('buyer-phone')),
      '081234567890',
    );
    await tester.tap(find.text('Ambil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Selesaikan pesanan'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pesanan masuk (admin)'));
    await tester.pumpAndSettle();

    expect(find.text('Budi'), findsOneWidget);
    expect(find.text('Ambil di tempat'), findsOneWidget);
    expect(find.text('Diambil di tempat'), findsOneWidget);
  });

  testWidgets('fits the storefront on tablet and desktop widths', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _openStorefront(tester);
    await tester.pump();

    expect(find.text('Dimsum Delight'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
