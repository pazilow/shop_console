String money(double value) => '${value.toStringAsFixed(2)} сом';

class Product {
  final int id;
  final String name;
  final double price;
  int quantity;
  final String category;
  final int? discountPercent;

  Product(
      {required this.id,
      required this.name,
      required this.price,
      required this.quantity,
      required this.category,
      this.discountPercent});

  double finalPrice() => price * (100 - (discountPercent ?? 0)) / 100;

  bool isAvailable(int count) => count > 0 && count <= quantity;

  void reduceStock(int count) {
    if (isAvailable(count)) quantity -= count;
  }

  void printInfo() {
    final discount =
        discountPercent == null ? '' : ' (скидка $discountPercent%)';
    print(
        '[$id] $name — ${money(finalPrice())}$discount, осталось: $quantity шт.');
  }
}

class FoodProduct extends Product {
  final int daysToExpire;
  FoodProduct(
      {required super.id,
      required super.name,
      required super.price,
      required super.quantity,
      super.discountPercent,
      required this.daysToExpire})
      : super(category: 'Продукты');

  @override
  double finalPrice() {
    final discounted = super.finalPrice();
    return daysToExpire <= 2 ? discounted / 2 : discounted;
  }

  @override
  void printInfo() {
    super.printInfo();
    final note = daysToExpire <= 2 ? ' — уценка 50%' : '';
    print('  годен ещё $daysToExpire дн.$note');
  }
}

class DigitalProduct extends Product {
  final double sizeMb;
  DigitalProduct(
      {required super.id,
      required super.name,
      required super.price,
      super.discountPercent,
      required this.sizeMb})
      : super(quantity: 0, category: 'Цифровые');

  @override
  bool isAvailable(int count) => true;

  @override
  void reduceStock(int count) {}

  @override
  void printInfo() {
    print(
        '[$id] $name — ${money(finalPrice())}, файл $sizeMb МБ, без ограничений');
  }
}

class User {
  final String name;
  double balance;
  final Map<int, int> cart = {};
  final List<String> history = [];
  final List<String> usedPromos = [];

  User(this.name, this.balance);

  double personalDiscount() => 0;

  void printInfo() {
    print('$name: баланс ${money(balance)}, заказов: ${history.length}');
  }
}

class VipUser extends User {
  VipUser(super.name, super.balance);

  @override
  double personalDiscount() => 10;

  @override
  void printInfo() {
    super.printInfo();
    print('  VIP: скидка 10% на всё.');
  }
}

class Shop {
  final List<Product> products;
  final Map<String, int> promoCodes = {'SALE10': 10, 'WELCOME': 15};
  Shop(this.products);

  Product? findById(int id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  List<Product> search(String text) {
    final result = <Product>[];
    for (final product in products) {
      if (product.name.toLowerCase().contains(text.toLowerCase()))
        result.add(product);
    }
    return result;
  }

  bool addToCart(User user, int productId, int count) {
    final product = findById(productId);
    if (product == null) {
      print('Ошибка: товара с id $productId нет');
      return false;
    }
    if (count <= 0) {
      print('Ошибка: количество должно быть больше 0');
      return false;
    }
    final total = (user.cart[productId] ?? 0) + count;
    if (!product.isAvailable(total)) {
      print(
          'Ошибка: «${product.name}» осталось только ${product.quantity} шт.');
      return false;
    }
    user.cart[productId] = total;
    print('${user.name}: «${product.name}» × $total в корзине');
    return true;
  }

  void removeFromCart(User user, int productId) {
    user.cart.remove(productId);
  }

  double cartTotal(User user, {String? promo}) {
    double sum = 0;
    for (final item in user.cart.entries) {
      final product = findById(item.key);
      if (product != null) sum += product.finalPrice() * item.value;
    }
    sum -= sum * user.personalDiscount() / 100;
    if (promo != null && !user.usedPromos.contains(promo)) {
      sum -= sum * (promoCodes[promo] ?? 0) / 100;
    }
    return (sum * 100).round() / 100;
  }

  bool checkout(User user, {String? promo}) {
    if (user.cart.isEmpty) {
      print('${user.name}: корзина пуста');
      return false;
    }
    if (promo != null && !promoCodes.containsKey(promo)) {
      print('Промокод $promo не найден, считаем без него');
      promo = null;
    } else if (promo != null && user.usedPromos.contains(promo)) {
      print('Промокод $promo уже использован, считаем без него');
      promo = null;
    }

    // За время выбора товара другой покупатель мог забрать остаток.
    for (final item in user.cart.entries) {
      final product = findById(item.key);
      if (product == null ||
          item.value <= 0 ||
          !product.isAvailable(item.value)) {
        print('Недоступно нужное количество товара с id ${item.key}');
        return false;
      }
    }
    final total = cartTotal(user, promo: promo);
    if (user.balance < total) {
      print('${user.name}: не хватает ${money(total - user.balance)}');
      return false;
    }
    for (final item in user.cart.entries) {
      findById(item.key)?.reduceStock(item.value);
    }
    user.balance = ((user.balance - total) * 100).round() / 100;
    if (promo != null) user.usedPromos.add(promo);
    user.history.add(
        'Заказ №${user.history.length + 1}: ${user.cart.length} поз. на ${money(total)}');
    user.cart.clear();
    print(
        '${user.name}: заказ оплачен — ${money(total)}, осталось ${money(user.balance)}');
    return true;
  }

  void report() {
    double value = 0;
    Product? highest;
    final categories = <String, int>{};
    for (final product in products) {
      value += product.finalPrice() * product.quantity;
      if (highest == null || product.finalPrice() > highest.finalPrice())
        highest = product;
      final category = product.category;
      categories[category] = (categories[category] ?? 0) + 1;
    }
    print('Стоимость склада: ${money(value)}');
    if (highest != null) print('Самый дорогой: ${highest.name}');
    for (final item in categories.entries) {
      print('${item.key}: ${item.value} шт.');
    }
  }
}

class Admin extends User {
  Admin(super.name, super.balance);
  void restock(Shop shop, int productId, int count) {
    final product = shop.findById(productId);
    if (product == null) {
      print('Ошибка: товара с id $productId нет');
    } else if (product is DigitalProduct) {
      print('Цифровой товар пополнять не нужно');
    } else if (count <= 0) {
      print('Ошибка: количество должно быть больше 0');
    } else {
      product.quantity += count;
    }
  }
}

List<Product> sortByPrice(List<Product> list) {
  final result = List<Product>.of(list);
  for (int end = result.length - 1; end > 0; end--) {
    for (int i = 0; i < end; i++) {
      if (result[i].finalPrice() > result[i + 1].finalPrice()) {
        final temp = result[i];
        result[i] = result[i + 1];
        result[i + 1] = temp;
      }
    }
  }
  return result;
}

void main() {
  final shop = Shop([
    Product(
        id: 1,
        name: 'Наушники',
        price: 2500,
        quantity: 5,
        category: 'Электроника',
        discountPercent: 20),
    Product(
        id: 2,
        name: 'Чехол для телефона',
        price: 600,
        quantity: 10,
        category: 'Электроника'),
    FoodProduct(
        id: 3, name: 'Молоко', price: 85, quantity: 20, daysToExpire: 1),
    FoodProduct(
        id: 4,
        name: 'Сыр',
        price: 900,
        quantity: 3,
        daysToExpire: 10,
        discountPercent: 10),
    DigitalProduct(id: 5, name: 'Курс по Dart', price: 3000, sizeMb: 850),
  ]);
  print('Каталог');
  for (final product in shop.products) {
    product.printInfo();
  }

  final aibek = User('Айбек', 5000);
  final aigerim = VipUser('Айгерим', 10000);
  print('Корзины');
  shop.addToCart(aibek, 1, 1);
  shop.addToCart(aibek, 3, 4);
  shop.addToCart(aibek, 4, 5);
  shop.addToCart(aibek, 99, 1);
  shop.addToCart(aigerim, 5, 1);
  shop.addToCart(aigerim, 4, 2);

  final total = shop.cartTotal(aibek, promo: 'SALE10');
  print('Айбек к оплате: ${money(total)}');
  shop.checkout(aibek, promo: 'SALE10');
  shop.checkout(aigerim, promo: 'BADCODE');
  shop.checkout(aibek);

  print('Поиск по букве «ч»');
  for (final product in shop.search('ч')) {
    product.printInfo();
  }
  print('По возрастанию цены');
  for (final product in sortByPrice(shop.products)) {
    product.printInfo();
  }
  print('Покупатели и заказы');
  for (final user in [aibek, aigerim]) {
    user.printInfo();
    for (final order in user.history) {
      print(order);
    }
  }
  print('Отчёт');
  shop.report();
}
