import 'package:flutter/material.dart';

class DashboardGraficiMezzi extends StatelessWidget {
  final List<Map<String, dynamic>> mezzi;
  const DashboardGraficiMezzi({super.key, required this.mezzi});

  @override
  Widget build(BuildContext context) {
    final totale = mezzi.length;
    final conDanni = mezzi
        .where((m) => (m['descrizione_danni_carrozzeria'] ?? '').toString().trim().isNotEmpty)
        .length;
    final spieAccese =
        mezzi.where((m) => (m['spie_accese'] ?? '').toString().toLowerCase() == 'sì').length;

    final Map<String, int> conteggioGomme = {};
    for (var m in mezzi) {
      final tipo = (m['pneumatici'] ?? 'Non spec.').toString();
      conteggioGomme[tipo] = (conteggioGomme[tipo] ?? 0) + 1;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.of({
          const Text('Dashboard Analitica • Parco Automezzi',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: List.of({
              kpiCard('Controlli Totali', '$totale', Icons.assignment_turned_in, Colors.indigo),
              kpiCard('Con Danni Segnalati', '$conDanni', Icons.car_crash, Colors.orange),
              kpiCard('Spie Motore Accese', '$spieAccese', Icons.warning_amber, Colors.red),
            }),
          ),
          const SizedBox(height: 28),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.of({
                  const Text('Distribuzione Stato Pneumatici',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  ...conteggioGomme.entries.map((e) {
                    final perc = totale == 0 ? 0.0 : e.value / totale;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: List.of({
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: List.of({
                              Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('${e.value} mezzi (${(perc * 100).toStringAsFixed(0)}%)'),
                            }),
                          ),
                          const SizedBox(height: 6),
                          LinearProgressIndicator(
                            value: perc,
                            minHeight: 12,
                            borderRadius: BorderRadius.circular(6),
                            color: Colors.indigo,
                            backgroundColor: Colors.indigo.shade50,
                          ),
                        }),
                      ),
                    );
                  }),
                }),
              ),
            ),
          ),
        }),
      ),
    );
  }

  Widget kpiCard(String titolo, String valore, IconData icona, Color colore) {
    return SizedBox(
      width: 240,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: List.of({
              CircleAvatar(
                backgroundColor: colore.withOpacity(0.15),
                child: Icon(icona, color: colore),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.of({
                  Text(valore,
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: colore)),
                  Text(titolo, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                }),
              ),
            }),
          ),
        ),
      ),
    );
  }
}
