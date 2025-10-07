import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;
    final dbRef = FirebaseDatabase.instance.ref("orders/${user.uid}");

    return Scaffold(
      appBar: AppBar(
        title: const Text("Order History"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder(
        stream: dbRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(child: Text("No orders yet."));
          }

          final orderMap = Map<String, dynamic>.from(
            snapshot.data!.snapshot.value as Map,
          );
          final orders = orderMap.entries.toList().reversed.toList();

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index].value;
              final items = List<Map>.from(order['items']);
              final time = DateTime.parse(order['timestamp']);

              double total = 0;
              for (var item in items) {
                total +=
                    (item['price'] as num).toDouble() *
                    ((item['quantity'] ?? 1) as num);
              }

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
                child: ExpansionTile(
                  leading: const Icon(
                    Icons.receipt_long,
                    color: Colors.blueAccent,
                  ),
                  title: Text(
                    "Order #${orders.length - index}",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                    "Placed on ${time.day}/${time.month}/${time.year}",
                  ),
                  children: [
                    const Divider(),
                    ...items.map(
                      (item) => ListTile(
                        leading: Image.network(
                          item['image'],
                          height: 40,
                          width: 40,
                          fit: BoxFit.cover,
                        ),
                        title: Text(item['title']),
                        subtitle: Text(
                          "\$${item['price']} x ${item['quantity'] ?? 1}",
                        ),
                        trailing: Text(
                          "\$${((item['price'] as num) * ((item['quantity'] ?? 1) as num)).toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    const Divider(),
                    Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Total:",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "\$${total.toStringAsFixed(2)}",
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blueAccent,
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
    );
  }
}
