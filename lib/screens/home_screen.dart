import 'dart:async';
import 'package:flutter/material.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'package:light/light.dart';
import 'package:provider/provider.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'profile_screen.dart';
import 'product_detail_screen.dart';
import '../provider/theme_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Product>> _products;
  StreamSubscription<AccelerometerEvent>? _accelSub;
  Light? _light;
  StreamSubscription<int>? _lightSub;

  double _lastX = 0, _lastY = 0, _lastZ = 0;
  int _shakeCount = 0;

  @override
  void initState() {
    super.initState();
    _products = ApiService.fetchClothing();
    _startAccelerometer();
    _startLightSensor();
  }

  void _startAccelerometer() {
    _accelSub = accelerometerEvents.listen((event) {
      double deltaX = (event.x - _lastX).abs();
      double deltaY = (event.y - _lastY).abs();
      double deltaZ = (event.z - _lastZ).abs();

      if (deltaX + deltaY + deltaZ > 30) {
        _shakeCount++;
        if (_shakeCount > 1) {
          _refreshProducts();
          _shakeCount = 0;
        }
      }

      _lastX = event.x;
      _lastY = event.y;
      _lastZ = event.z;
    });
  }

  void _startLightSensor() {
    final themeProvider = Provider.of<ThemeProvider>(context, listen: false);
    _light = Light();
    _lightSub = _light!.lightSensorStream.listen((lux) {
      if (lux < 50) {
        themeProvider.setDarkMode(true);
      } else {
        themeProvider.setDarkMode(false);
      }
    });
  }

  void _refreshProducts() {
    setState(() {
      _products = ApiService.fetchClothing();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Products refreshed via shake!')),
    );
  }

  @override
  void dispose() {
    _accelSub?.cancel();
    _lightSub?.cancel();
    super.dispose();
  }

  int _selectedIndex = 0;
  final _pages = const [SizedBox(), CartScreen(), ProfileScreen()];

  void _onNavTap(int index) {
    if (index == 0) {
      setState(() => _selectedIndex = 0);
    } else {
      Navigator.push(context, MaterialPageRoute(builder: (_) => _pages[index]));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Clothify 🛍️"),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<List<Product>>(
        future: _products,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("No products available"));
          }

          final products = snapshot.data!;
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.7,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(product: product),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavTap,
        selectedItemColor: Colors.blueAccent,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(
            icon: Icon(Icons.shopping_cart),
            label: "Cart",
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}
