import 'package:flutter/material.dart';
import 'main.dart';
import 'mobile/modulo_esercente_page.dart';
import 'mobile/modulo_awp_page.dart';
import 'mobile/modulo_dr15_page.dart';
import 'mobile/riepilogo_giornata_page.dart';
import 'moduli_cassa_mezzi.dart';

class DashboardControllerPage extends StatelessWidget {
  final String nomeController;
  const DashboardControllerPage({super.key, required this.nomeController});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Controller: $nomeController'),
        actions: List.of({
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const LoginUnicoPage())),
          )
        }),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
        children: List.of({
          const Text('MODULI DI CONTROLLO OPERATIVO',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 15)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.05,
            children: List.of({
              moduloCard('Controllo Esercente', Icons.storefront, Colors.blue, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloEsercentePage(operatore: nomeController)));
              }),
              moduloCard('Controllo AWP', Icons.casino, Colors.purple, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloAwpPage(operatore: nomeController)));
              }),
              moduloCard('Intervista DR 15', Icons.star_rate, Colors.orange, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloDr15Page(operatore: nomeController)));
              }),
              moduloCard('Controllo Automezzo', Icons.directions_car, Colors.teal, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloAutomezzoPage(operatore: nomeController)));
              }),
              moduloCard('Verifica Fondo Cassa', Icons.euro, Colors.green, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloFondoCassaPage(operatore: nomeController)));
              }),
              moduloCard('Riepilogo Giornata', Icons.fact_check, Colors.indigo, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => RiepilogoGiornataPage(operatore: nomeController)));
              }),
            }),
          ),
        }),
      ),
    );
  }

  Widget moduloCard(String titolo, IconData icona, Color colore, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.of({
              CircleAvatar(
                  backgroundColor: colore.withOpacity(0.15),
                  radius: 22,
                  child: Icon(icona, color: colore, size: 26)),
              const SizedBox(height: 8),
              Text(titolo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            }),
          ),
        ),
      ),
    );
  }
}
