import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'main.dart';
import 'mobile/documenti_aziendali_page.dart';
import 'mobile/maturato_page.dart';
import 'mobile/mio_automezzo_page.dart';
import 'mobile/modulo_awp_page.dart';
import 'mobile/modulo_dr15_page.dart';
import 'mobile/modulo_esercente_page.dart';
import 'mobile/riepilogo_giornata_page.dart';
import 'moduli_cassa_mezzi.dart';

class DashboardControllerPage extends StatefulWidget {
  final String nomeController;
  final Map<String, dynamic> profiloUtente;

  const DashboardControllerPage({
    super.key,
    required this.nomeController,
    this.profiloUtente = const {},
  });

  @override
  State<DashboardControllerPage> createState() => DashboardControllerPageState();
}

class DashboardControllerPageState extends State<DashboardControllerPage> {
  @override
  void initState() {
    super.initState();
    verificaPromemoriaKmAllAvvio();
  }

  bool isFinestraKmValida(DateTime oggi) {
    final ultimoGiornoMese = DateTime(oggi.year, oggi.month + 1, 0).day;
    final inizioApertura = ultimoGiornoMese < 30 ? ultimoGiornoMese : 30;
    return oggi.day >= inizioApertura || oggi.day <= 2;
  }

  ({int mese, int anno}) periodoRiferimento(DateTime oggi) {
    final int mese = oggi.day <= 2 ? (oggi.month == 1 ? 12 : oggi.month - 1) : oggi.month;
    final int anno = (oggi.day <= 2 && oggi.month == 1) ? oggi.year - 1 : oggi.year;
    return (mese: mese, anno: anno);
  }

  Future<void> verificaPromemoriaKmAllAvvio() async {
    final oggi = DateTime.now();
    if (!isFinestraKmValida(oggi)) return;

    try {
      final db = Supabase.instance.client;
      final nome = widget.nomeController.trim().toUpperCase();
      final resMezzi = await db.from('parco_automezzi').select().order('targa');
      final listaMezzi = List<Map<String, dynamic>>.from(resMezzi);

      final mieiVeicoli = <Map<String, dynamic>>[];
      for (final m in listaMezzi) {
        final u1 = '${m['utilizzatore'] ?? ''}'.trim().toUpperCase();
        final u2 = '${m['assegnatario'] ?? ''}'.trim().toUpperCase();
        final u3 = '${m['driver'] ?? ''}'.trim().toUpperCase();
        if (u1 == nome || u2 == nome || u3 == nome) {
          mieiVeicoli.add(m);
        }
      }
      if (mieiVeicoli.isEmpty) return;

      final rif = periodoRiferimento(oggi);
      for (final veicolo in mieiVeicoli) {
        final targa = '${veicolo['targa'] ?? ''}'.trim().toUpperCase();
        final esistente = await db
            .from('automezzi_rilevazioni_mensili')
            .select('id')
            .eq('targa', targa)
            .eq('anno', rif.anno)
            .eq('mese', rif.mese)
            .maybeSingle();

        if (esistente == null && mounted) {
          await mostraPopupKm(veicolo, rif.mese, rif.anno);
        }
      }
    } catch (_) {}
  }

  Future<void> mostraPopupKm(Map<String, dynamic> mezzo, int meseRif, int annoRif) async {
    final kmCtrl = TextEditingController();
    bool salvataggio = false;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.notifications_active, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(child: Text('Inserisci Km • $meseRif/$annoRif')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Veicolo ${mezzo['targa']} (${'${mezzo['marca'] ?? ''} ${mezzo['modello'] ?? ''}'.trim()}): inserisci i chilometri del mese $meseRif/$annoRif. L\'avviso riapparirà finché il dato non viene inviato.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: kmCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Chilometri attuali sul cruscotto *',
                  prefixIcon: Icon(Icons.speed),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: salvataggio ? null : () => Navigator.pop(ctx),
              child: const Text('PIÙ TARDI'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: Colors.teal),
              onPressed: salvataggio
                  ? null
                  : () async {
                      final km = int.tryParse(kmCtrl.text.trim().replaceAll('.', ''));
                      if (km == null || km <= 0) {
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Inserisci un valore chilometri valido'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }
                      setDialogState(() => salvataggio = true);
                      try {
                        await Supabase.instance.client
                            .from('automezzi_rilevazioni_mensili')
                            .insert({
                          'targa': mezzo['targa'],
                          'anno': annoRif,
                          'mese': meseRif,
                          'km_attuali': km,
                          'driver': widget.nomeController.trim().toUpperCase(),
                        });
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Km salvati per ${mezzo['targa']} ($meseRif/$annoRif)!',
                            ),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (e) {
                        setDialogState(() => salvataggio = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text('Errore salvataggio km: $e'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                    },
              icon: const Icon(Icons.check),
              label: Text(salvataggio ? 'INVIO...' : 'INVIA KM'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool puoControlli = widget.profiloUtente['app_controlli'] == true;
    final bool puoAutomezzo = widget.profiloUtente['app_automezzo'] == true;
    final bool puoDocumenti = widget.profiloUtente['app_documenti'] != false;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.nomeController),
        actions: [
          IconButton(
            tooltip: 'Esci',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (!context.mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (BuildContext ctx) => const LoginUnicoPage()),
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
                        builder: (BuildContext ctx) =>
                            MioAutomezzoPage(nomeOperatore: widget.nomeController),
                      ),
                    );
                  }),
                  
                 FutureBuilder<Map<String, dynamic>?>(
                  future: Supabase.instance.client.auth.currentUser?.email == null
                      ? Future.value(null)
                      : Supabase.instance.client
                          .from('utenti_autorizzazioni')
                          .select('is_super_admin, puo_vedere_maturato, puo_caricare_maturato')
                          .ilike('email', Supabase.instance.client.auth.currentUser!.email!.trim())
                          .maybeSingle(),
                  builder: (context, snap) {
                    final perm = snap.data;
                    final puoVedereMaturato = perm != null &&
                        (perm['is_super_admin'] == true ||
                            perm['puo_vedere_maturato'] == true ||
                            perm['puo_caricare_maturato'] == true);
                    if (!puoVedereMaturato) return const SizedBox.shrink();
                    return moduloCard('Maturato', Icons.payments, Colors.green, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (BuildContext ctx) => const MaturatoPage(),
                        ),
                      );
                    });
                  },
                ),
                

                if (puoDocumenti)
                  moduloCard('Documenti & Procedure', Icons.picture_as_pdf, Colors.redAccent, () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (BuildContext ctx) => const DocumentiAziendaliPage(),
                      ),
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
MaterialPageRoute(
builder: (BuildContext ctx) =>
ModuloEsercentePage(operatore: widget.nomeController),
),
);
}),
moduloCard('Controllo AWP', Icons.casino, Colors.purple, () {
Navigator.push(
context,
MaterialPageRoute(
builder: (BuildContext ctx) =>
ModuloAwpPage(operatore: widget.nomeController),
),
);
}),
moduloCard('Intervista DR 15', Icons.star_rate, Colors.orange, () {
Navigator.push(
context,
MaterialPageRoute(
builder: (BuildContext ctx) =>
ModuloDr15Page(operatore: widget.nomeController),
),
);
}),
moduloCard('Controllo Automezzo', Icons.fact_check_outlined, Colors.teal, () {
Navigator.push(
context,
MaterialPageRoute(
builder: (BuildContext ctx) =>
ModuloAutomezzoPage(operatore: widget.nomeController),
),
);
}),
moduloCard('Verifica Fondo Cassa', Icons.euro, Colors.green, () {
Navigator.push(
context,
MaterialPageRoute(
builder: (BuildContext ctx) =>
ModuloFondoCassaPage(operatore: widget.nomeController),
),
);
}),
moduloCard('Riepilogo Giornata', Icons.assignment_turned_in, Colors.indigo, () {
Navigator.push(
context,
MaterialPageRoute(
builder: (BuildContext ctx) =>
RiepilogoGiornataPage(operatore: widget.nomeController),
),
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