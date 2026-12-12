import '../models/product.dart';

const products = <Product>[
  Product(
    id: 'mentai',
    name: 'Dimsum Mentai',
    description: 'Dimsum lembut dengan saus mentai yang gurih dan creamy, dipanggang hingga bagian atasnya hangat dan sedikit kecokelatan. Disajikan dengan taburan nori untuk menambah aroma gurih di setiap gigitan.',
    price: 30000,
    rating: 4.9,
    imageAsset: 'assets/images/dimsum_mentai.png',
    label: 'BEST SELLER',
  ),
  Product(
    id: 'mentai-mix',
    name: 'Dimsum Mentai Mix',
    description: 'Satu paket berisi perpaduan dimsum dengan saus mentai yang gurih-creamy dan saus keju yang lembut. Pilihan pas untuk menikmati dua cita rasa berbeda dalam satu sajian, cocok disantap sendiri maupun berbagi.',
    price: 38000,
    rating: 4.8,
    imageAsset: 'assets/images/dimsum_mix.png',
    label: 'FAVORIT',
  ),
  Product(
    id: 'goreng-mentai',
    name: 'Dimsum Goreng Mentai',
    description: 'Dimsum yang digoreng hingga bagian luarnya renyah, lalu dibalut saus mentai dengan rasa gurih dan creamy. Perpaduan tekstur renyah di luar dan dimsum yang lembut di dalam membuatnya nikmat sebagai camilan hangat.',
    price: 22000,
    rating: 4.8,
    imageAsset: 'assets/images/dimsum_goreng_mentai.png',
    label: 'CRISPY',
  ),
  Product(
    id: 'mozarella',
    name: 'Mentai Keju Mozarella',
    description: 'Dimsum dengan topping keju mozzarella yang meleleh saat disajikan hangat, dilengkapi taburan herbs yang harum. Rasa gurih kejunya berpadu dengan dimsum lembut, pas untuk pencinta menu keju.',
    price: 20000,
    rating: 4.9,
    imageAsset: 'assets/images/dimsum_mentai_mozzarella.png',
    label: 'CHEESY',
  ),
  Product(
    id: 'mix',
    name: 'Dimsum Mix',
    description: 'Paket berisi tiga pilihan rasa dimsum dalam satu box, jadi kamu bisa menikmati variasi rasa dalam satu sajian. Cocok untuk camilan bersama atau untuk berbagi agar semua bisa memilih favoritnya.',
    price: 32000,
    rating: 4.7,
    imageAsset: 'assets/images/dimsum_mentai_mix.png',
    label: 'MIX BOX',
  ),
  Product(
    id: 'original',
    name: 'Dimsum Original',
    description: 'Dimsum ayam yang dikukus hingga lembut dan juicy, dengan taburan wortel sebagai pelengkap. Disajikan bersama saus untuk menambah rasa gurih dan sedikit sentuhan segar di setiap suapan.',
    price: 17000,
    rating: 4.8,
    imageAsset: 'assets/images/dimsum_original.png',
    label: 'CLASSIC',
  ),
];

String formatRupiah(int amount) {
  final digits = amount.toString();
  final formatted = StringBuffer();
  for (var index = 0; index < digits.length; index++) {
    if (index > 0 && (digits.length - index) % 3 == 0) {
      formatted.write('.');
    }
    formatted.write(digits[index]);
  }
  return 'Rp${formatted.toString()}';
}
