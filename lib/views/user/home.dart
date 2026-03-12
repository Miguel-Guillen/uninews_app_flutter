import 'package:flutter/material.dart';
import '../widgets/cards.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: 6,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        return CardItem(
          title: 'Card ${index + 1}',
          imageUrl: 'https://www.tecnm.mx/vistas/escolares/convocatorias_ingreso/plantillas/banner_licenciaturasv3.jpg',
        );
      },
    );
  }
}
