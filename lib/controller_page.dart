import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart';
import 'mobile/aree_esterne_page.dart';
import 'mobile/documenti_aziendali_page.dart';
import 'mobile/mio_automezzo_page.dart';
import 'mobile/modulo_awp_page.dart';
import 'mobile/modulo_dr15_page.dart';
import 'mobile/modulo_esercente_page.dart';
import 'mobile/riepilogo_giornata_page.dart';
import 'moduli_cassa_mezzi.dart';

class DashboardControllerPage extends StatelessWidget {
  final String nomeController;
  final Map<String, dynamic> profiloUtente;

  const DashboardControllerPage({
    super.key,
    required this.nomeController,
    this.profiloUtente = const {},
  });

  @override
  Widget build(BuildContext context) {
    final bool puoControlli = profiloUtente['app_controlli'] == true;
    final bool puoAutomezzo = profiloUtente['app_automezzo'] == true || profiloUtente['is_driver'] == true;
    final bool puoDocumenti = profiloUtente['app_documenti'] != false;

    return Scaffold(
      appBar: AppBar(
        title: Text(nomeController),
        actions: [
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginUnicoPage()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
        children: [
          if (puoAutomezzo || puoDocumenti) ...[
            const Text(
              'AREA PERSONALE & FLOTTA',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.teal, fontSize: 15),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
              children: [
                if (puoAutomezzo)
                  moduloCard('Il Mio Automezzo', Icons.directions_car_filled, Colors.teal, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => MioAutomezzoPage(nomeOperatore: nomeController),
                      ),
                    );
                  }),
                if (puoDocumenti)
                  moduloCard('Documenti & Procedure', Icons.picture_as_pdf, Colors.redAccent, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const DocumentiAziendaliPage()),
                    );
                  }),
              ],
            ),
            const SizedBox(height: 20),
          ],
          if (puoControlli) ...[
            const Text(
              'MODULI DI CONTROLLO OPERATIVO',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo, fontSize: 15),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.05,
              children: [
                moduloCard('Controllo Esercente', Icons.storefront, Colors.blue, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ModuloEsercentePage(operatore: nomeController)),
                  );
                }),
                moduloCard('Controllo AWP', Icons.casino, Colors.purple, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ModuloAwpPage(operatore: nomeController)),
                  );
                }),
                moduloCard('Intervista DR 15', Icons.star_rate, Colors.orange, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ModuloDr15Page(operatore: nomeController)),
                  );
                }),
                moduloCard('Controllo Automezzo', Icons.fact_check_outlined, Colors.teal, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ModuloAutomezzoPage(operatore: nomeController)),
                  );
                }),
                moduloCard('Verifica Fondo Cassa', Icons.euro, Colors.green, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ModuloFondoCassaPage(operatore: nomeController)),
                  );
                }),
                moduloCard('Riepilogo Giornata', Icons.assignment_turned_in, Colors.indigo, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => RiepilogoGiornataPage(operatore: nomeController)),
                  );
                }),
              ],
            ),
          ],
        ],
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
            children: [
              CircleAvatar(
                backgroundColor: colore.withOpacity(0.15),
                radius: 22,
                child: Icon(icona, color: colore, size: 26),
              ),
              const SizedBox(height: 8),
              Text(
                titolo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}