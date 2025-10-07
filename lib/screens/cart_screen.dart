import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/firebase_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final user = FirebaseAuth.instance.currentUser!;
  final _db = FirebaseDatabase.instance.ref();
  final _service = FirebaseService();

  Future<void> _updateQuantity(String key, int newQty) async {
    if (newQty <= 0) {
      // Remove item if quantity is 0
      await _db.child('cart/${user.uid}/$key').remove();
    } else {
      await _db.child('cart/${user.uid}/$key/quantity').set(newQty);
    }
  }

  Future<void> _removeItem(String key) async {
    await _db.child('cart/${user.uid}/$key').remove();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Your Cart"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder(
        stream: _db.child('cart/${user.uid}').onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(child: Text("Your cart is empty."));
          }

          final cartMap = Map<String, dynamic>.from(
            snapshot.data!.snapshot.value as Map,
          );
          final cartItems = cartMap.entries.toList();

          double total = 0;
          for (var item in cartItems) {
            final product = Map<String, dynamic>.from(item.value);
            final qty = (product['quantity'] ?? 1) as int;
            total += (product['price'] as num).toDouble() * qty;
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final entry = cartItems[index];
                    final key = entry.key;
                    final product = Map<String, dynamic>.from(
                      entry.value as Map,
                    );
                    final qty = (product['quantity'] ?? 1) as int;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ListTile(
                        leading: Image.network(product['image'], height: 50),
                        title: Text(product['title']),
                        subtitle: Text(
                          "\$${product['price']} x $qty = \$${(product['price'] * qty).toStringAsFixed(2)}",
                        ),
                        trailing: SizedBox(
                          width: 130,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () {
                                  _updateQuantity(key, qty - 1);
                                },
                              ),
                              Text(
                                "$qty",
                                style: const TextStyle(fontSize: 16),
                              ),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () {
                                  _updateQuantity(key, qty + 1);
                                },
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                ),
                                onPressed: () {
                                  _removeItem(key);
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.blueAccent.withOpacity(0.1),
                child: Column(
                  children: [
                    Text(
                      "Total: \$${total.toStringAsFixed(2)}",
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blueAccent,
                        minimumSize: const Size.fromHeight(50),
                      ),
                      onPressed: () async {
                        await _db.child('orders/${user.uid}').push().set({
                          'items': cartMap,
                          'timestamp': DateTime.now().toIso8601String(),
                        });
                        await _service.clearCart(user.uid);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text("Order placed successfully!"),
                            ),
                          );
                        }
                      },
                      child: const Text(
                        "Checkout",
                        style: TextStyle(fontSize: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
