import 'package:flutter/material.dart';
import 'main.dart';
import 'mobile/modulo_esercente_page.dart';
import 'mobile/modulo_awp_page.dart';
import 'mobile/modulo_dr15_page.dart';
import 'moduli_cassa_mezzi.dart';

class DashboardControllerPage extends StatefulWidget {
  final String nomeController;
  const DashboardControllerPage({super.key, required this.nomeController});

  @override
  State<DashboardControllerPage> createState() => DashboardControllerPageState();
}

class DashboardControllerPageState extends State<DashboardControllerPage> {
  final ricercaCtrl = TextEditingController();
  Map<String, String>? clienteSelezionato;

  final List<Map<String, String>> clientiDb = List.of({
    {'codice': 'CLI-101', 'nome': 'Bar Centrale', 'filiale': 'Palermo', 'esattore': 'Marco'},
    {'codice': 'CLI-102', 'nome': 'Ristorante Il Porto', 'filiale': 'Palermo', 'esattore': 'Marco'},
    {'codice': 'CLI-205', 'nome': 'Sala Slot Vittoria', 'filiale': 'Catania', 'esattore': 'Luca'},
  });

  @override
  Widget build(BuildContext context) {
    final query = ricercaCtrl.text.toLowerCase();
    final filtrati = clientiDb
        .where((c) =>
            (c['codice'] ?? '').toLowerCase().contains(query) ||
            (c['nome'] ?? '').toLowerCase().contains(query))
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text('Controller: ${widget.nomeController}'),
        actions: List.of({
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const LoginUnicoPage())),
          )
        }),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: List.of({
          const Text('1. SELEZIONA CLIENTE / LOCALE',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 8),
          TextField(
            controller: ricercaCtrl,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Cerca per Codice o Nome Locale...',
              prefixIcon: Icon(Icons.search),
              border: OutlineInputBorder(),
            ),
          ),
          if (ricercaCtrl.text.isNotEmpty && clienteSelezionato == null)
            Card(
              child: Column(
                children: filtrati
                    .map((c) => ListTile(
                          title: Text('${c['codice']} - ${c['nome']}'),
                          subtitle: Text('Filiale: ${c['filiale']} | Esattore: ${c['esattore']}'),
                          onTap: () => setState(() {
                            clienteSelezionato = c;
                            ricercaCtrl.clear();
                          }),
                        ))
                    .toList(),
              ),
            ),
          if (clienteSelezionato != null)
            Card(
              color: Colors.indigo.shade50,
              child: ListTile(
                leading: const Icon(Icons.store, color: Colors.indigo),
                title: Text('${clienteSelezionato!['codice']} - ${clienteSelezionato!['nome']}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    'Filiale: ${clienteSelezionato!['filiale']} • Esattore: ${clienteSelezionato!['esattore']}'),
                trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => clienteSelezionato = null)),
              ),
            ),
          const SizedBox(height: 20),
          const Text('2. MODULI DI CONTROLLO OPERATIVO',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 10),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.3,
            children: List.of({
              moduloCard('Controllo Esercente', Icons.storefront, Colors.blue, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ModuloEsercentePage()));
              }),
              moduloCard('Controllo AWP', Icons.casino, Colors.purple, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ModuloAwpPage()));
              }),
              moduloCard('Intervista DR 15', Icons.star_rate, Colors.orange, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ModuloDr15Page()));
              }),
              moduloCard('Controllo Automezzo', Icons.directions_car, Colors.teal, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ModuloAutomezzoPage()));
              }),
              moduloCard('Verifica Fondo Cassa', Icons.euro, Colors.green, () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ModuloFondoCassaPage()));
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.of({
            CircleAvatar(
                backgroundColor: colore.withOpacity(0.15),
                radius: 24,
                child: Icon(icona, color: colore, size: 28)),
            const SizedBox(height: 8),
            Text(titolo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          }),
        ),
      ),
    );
  }
}
