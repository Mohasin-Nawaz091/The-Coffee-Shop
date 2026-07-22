class CoffeeItem {
  final String id;
  final String name;
  final String subtitle;
  final String category;
  final double price;
  final double rating;
  final int reviewCount;
  final String imagePath;
  final String description;

  const CoffeeItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.category,
    required this.price,
    required this.rating,
    required this.reviewCount,
    required this.imagePath,
    required this.description,
  });

  static const List<CoffeeItem> sampleItems = [
    CoffeeItem(
      id: '1',
      name: 'Caffe Mocha',
      subtitle: 'Deep Foam',
      category: 'Machiato',
      price: 4.53,
      rating: 4.8,
      reviewCount: 230,
      imagePath: 'assets/images/coffee1.png',
      description:
          'A cappuccino is an approximately 150 ml (5 oz) beverage, with 25 ml of espresso coffee and 85ml of fresh milk. The milk is frothed to create a rich, velvety texture topped with creamy microfoam.',
    ),
    CoffeeItem(
      id: '2',
      name: 'Flat White',
      subtitle: 'Espresso',
      category: 'Latte',
      price: 3.53,
      rating: 4.9,
      reviewCount: 184,
      imagePath: 'assets/images/coffee2.png',
      description:
          'A flat white is a coffee drink consisting of espresso with microfoam (steamed milk with small, fine bubbles and a glossy or velvety consistency). It is comparable to a latte, but smaller in volume.',
    ),
    CoffeeItem(
      id: '3',
      name: 'Mocha Frap',
      subtitle: 'Ice Coffee',
      category: 'Machiato',
      price: 7.50,
      rating: 4.8,
      reviewCount: 310,
      imagePath: 'assets/images/coffee3.png',
      description:
          'Rich, chocolatey mocha syrup combined with milk, espresso and crushed ice, topped with whipped cream and cocoa drizzle for an indulgent treat.',
    ),
    CoffeeItem(
      id: '4',
      name: 'Cappuccino',
      subtitle: 'with Chocolate',
      category: 'Latte',
      price: 4.53,
      rating: 4.6,
      reviewCount: 152,
      imagePath: 'assets/images/coffee4.png',
      description:
          'Classic espresso infused with dark cocoa powder, layered with steamed milk and finished with a fluffy top layer of sweet whipped cocoa froth.',
    ),
    CoffeeItem(
      id: '5',
      name: 'Iced Caramel Latte',
      subtitle: 'Rich Caramel',
      category: 'Latte',
      price: 5.20,
      rating: 4.9,
      reviewCount: 245,
      imagePath: 'assets/images/Iced_caramel_latte.jpg',
      description:
          'Freshly pulled double espresso combined with chilled milk and golden caramel drizzle over crystal ice cubes for a sweet, refreshing coffee hit.',
    ),
    CoffeeItem(
      id: '6',
      name: 'Classic Espresso',
      subtitle: 'Strong Roast',
      category: 'Americano',
      price: 2.99,
      rating: 4.7,
      reviewCount: 198,
      imagePath: 'assets/images/espresso.png',
      description:
          'Pure concentrated dark roast coffee extracted under high pressure, delivering intense bold flavor and a signature hazelnut-hued crema layer.',
    ),
    CoffeeItem(
      id: '7',
      name: 'Velvet Latte',
      subtitle: 'Steamed Milk',
      category: 'Latte',
      price: 4.80,
      rating: 4.8,
      reviewCount: 215,
      imagePath: 'assets/images/valvet.jpg',
      description:
          'Smooth espresso harmoniously blended with silky micro-steamed milk and subtle vanilla undertones, crafted for pure comfort.',
    ),
    CoffeeItem(
      id: '8',
      name: 'Caramel Macchiato',
      subtitle: 'Vanilla & Caramel',
      category: 'Machiato',
      price: 5.50,
      rating: 4.9,
      reviewCount: 280,
      imagePath: 'assets/images/caramel_mat.jpg',
      description:
          'Layered espresso and velvety steamed milk sweetened with vanilla syrup and crowned with a rich crosshatch drizzle of buttery caramel.',
    ),
    CoffeeItem(
      id: '9',
      name: 'Butter Croissant',
      subtitle: 'Fresh Bakery',
      category: 'Snacks & Bakery',
      price: 3.20,
      rating: 4.9,
      reviewCount: 178,
      imagePath: 'assets/images/plain_crousants.jpg',
      description:
          'Flaky, golden-brown puff pastry baked fresh daily using pure French butter. Crisp on the outside and airy on the inside.',
    ),
    CoffeeItem(
      id: '10',
      name: 'Kunafa Rolls',
      subtitle: 'Pistachio Crunch',
      category: 'Snacks & Bakery',
      price: 6.50,
      rating: 4.9,
      reviewCount: 320,
      imagePath: 'assets/images/kunafa_rolls.jpg',
      description:
          'Crispy golden shredded phyllo pastry rolls stuffed with sweet gooey cream cheese and drizzled with fragrant rose blossom syrup.',
    ),
    CoffeeItem(
      id: '11',
      name: 'Quinoa Oatmeal',
      subtitle: 'Healthy Bowl',
      category: 'Snacks & Bakery',
      price: 5.80,
      rating: 4.7,
      reviewCount: 142,
      imagePath: 'assets/images/california_quinoa_oatmeal.jpg',
      description:
          'Warm organic quinoa and oat porridge topped with fresh berries, toasted almonds, chia seeds, and a drizzle of natural wildflower honey.',
    ),
    CoffeeItem(
      id: '12',
      name: 'Pastry Delight',
      subtitle: 'Sweet Treat',
      category: 'Snacks & Bakery',
      price: 4.10,
      rating: 4.8,
      reviewCount: 164,
      imagePath: 'assets/images/pastry.jpg',
      description:
          'Delicious artisanal pastry filled with rich vanilla bean custard and topped with lightly dusted powdered sugar.',
    ),
  ];
}
