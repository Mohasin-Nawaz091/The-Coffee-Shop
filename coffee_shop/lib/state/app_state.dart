import 'package:flutter/material.dart';
import '../models/coffee_item.dart';

class CartItem {
  final CoffeeItem coffee;
  final String size;
  int quantity;

  CartItem({
    required this.coffee,
    required this.size,
    this.quantity = 1,
  });

  double get totalPrice => coffee.price * quantity;
}

enum NotificationType { order, promo, system }

class AppNotification {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  bool isRead;
  final NotificationType type;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.type = NotificationType.system,
  });
}

class OrderItem {
  final String id;
  final List<CartItem> items;
  final double totalAmount;
  final DateTime timestamp;
  String status; // 'Preparing', 'Out for Delivery', 'Delivered'
  final bool isDelivery;
  final String deliveryAddress;

  OrderItem({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.timestamp,
    this.status = 'Preparing',
    required this.isDelivery,
    required this.deliveryAddress,
  });
}

class AppState extends ChangeNotifier {
  // Favorites
  final Set<String> _favoriteIds = {'1'};

  Set<String> get favoriteIds => _favoriteIds;

  bool isFavorite(String coffeeId) => _favoriteIds.contains(coffeeId);

  List<CoffeeItem> get favoriteItems {
    return CoffeeItem.sampleItems
        .where((item) => _favoriteIds.contains(item.id))
        .toList();
  }

  void toggleFavorite(String coffeeId) {
    if (_favoriteIds.contains(coffeeId)) {
      _favoriteIds.remove(coffeeId);
    } else {
      _favoriteIds.add(coffeeId);
    }
    notifyListeners();
  }

  // Cart
  final List<CartItem> _cartItems = [
    CartItem(
      coffee: CoffeeItem.sampleItems[0], // Caffe Mocha
      size: 'M',
      quantity: 1,
    ),
  ];

  List<CartItem> get cartItems => List.unmodifiable(_cartItems);

  int get cartCount => _cartItems.fold(0, (sum, item) => sum + item.quantity);

  double get cartSubtotal =>
      _cartItems.fold(0.0, (sum, item) => sum + item.totalPrice);

  void addToCart(CoffeeItem coffee, String size, {int quantity = 1}) {
    final existingIndex = _cartItems.indexWhere(
      (item) => item.coffee.id == coffee.id && item.size == size,
    );

    if (existingIndex >= 0) {
      _cartItems[existingIndex].quantity += quantity;
    } else {
      _cartItems.add(
        CartItem(coffee: coffee, size: size, quantity: quantity),
      );
    }
    notifyListeners();
  }

  void removeFromCart(CartItem item) {
    _cartItems.remove(item);
    notifyListeners();
  }

  void updateCartQuantity(CartItem item, int delta) {
    item.quantity += delta;
    if (item.quantity <= 0) {
      _cartItems.remove(item);
    }
    notifyListeners();
  }

  void clearCart() {
    _cartItems.clear();
    notifyListeners();
  }

  // Orders
  final List<OrderItem> _orders = [
    OrderItem(
      id: '#CF-8921',
      items: [
        CartItem(
          coffee: CoffeeItem.sampleItems[1], // Flat White
          size: 'M',
          quantity: 2,
        ),
      ],
      totalAmount: 8.06,
      timestamp: DateTime.now().subtract(const Duration(minutes: 15)),
      status: 'Out for Delivery',
      isDelivery: true,
      deliveryAddress: 'Jl. KGG Sutoyo No. 12',
    ),
  ];

  List<OrderItem> get orders => List.unmodifiable(_orders);

  int get activeOrdersCount =>
      _orders.where((o) => o.status != 'Delivered').length;

  OrderItem placeOrder({
    required List<CartItem> items,
    required bool isDelivery,
    required String address,
    required double totalAmount,
  }) {
    final newOrder = OrderItem(
      id: '#CF-${(1000 + _orders.length + 1)}',
      items: List.from(items),
      totalAmount: totalAmount,
      timestamp: DateTime.now(),
      status: 'Preparing',
      isDelivery: isDelivery,
      deliveryAddress: address,
    );

    _orders.insert(0, newOrder);

    // Add Order Notification
    addNotification(
      title: 'Order Placed ${newOrder.id}',
      message:
          'Your order of ${items.first.coffee.name} is being prepared with fresh beans.',
      type: NotificationType.order,
    );

    // Clear cart if placed from cart
    _cartItems.clear();

    notifyListeners();
    return newOrder;
  }

  // Notifications
  final List<AppNotification> _notifications = [
    AppNotification(
      id: 'n1',
      title: 'Welcome to Coffee Shop! ☕',
      message: 'Get 50% discount on your first order using code COFFEE50.',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      isRead: false,
      type: NotificationType.promo,
    ),
    AppNotification(
      id: 'n2',
      title: 'Order Out For Delivery 🛵',
      message: 'Driver Johan Henders is on his way with your Flat White.',
      timestamp: DateTime.now().subtract(const Duration(minutes: 10)),
      isRead: false,
      type: NotificationType.order,
    ),
  ];

  List<AppNotification> get notifications =>
      List.unmodifiable(_notifications);

  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.isRead).length;

  void addNotification({
    required String title,
    required String message,
    NotificationType type = NotificationType.system,
  }) {
    _notifications.insert(
      0,
      AppNotification(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        message: message,
        timestamp: DateTime.now(),
        isRead: false,
        type: type,
      ),
    );
    notifyListeners();
  }

  void markNotificationAsRead(String id) {
    final notif = _notifications.firstWhere((n) => n.id == id);
    notif.isRead = true;
    notifyListeners();
  }

  void markAllNotificationsAsRead() {
    for (var n in _notifications) {
      n.isRead = true;
    }
    notifyListeners();
  }

  void clearNotifications() {
    _notifications.clear();
    notifyListeners();
  }
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState super.notifier,
    required super.child,
  });

  static AppState of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'No AppStateScope found in context');
    return scope!.notifier!;
  }
}
