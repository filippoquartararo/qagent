import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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
  Map<String, dynamic>? clienteSelezionato;
  List<Map<String, dynamic>> risultatiRicerca = List.empty();
  bool cercando = false;

  Future<void> cercaLocale(String testo) async {
    final q = testo.trim();
    if (q.length < 2) {
      setState(() => risultatiRicerca = List.empty());
      return;
    }
    setState(() => cercando = true);
    final res = await Supabase.instance.client
        .from('anagrafica_locali')
        .select()
        .or('nome.ilike.%$q%,id_locale.ilike.%$q%,barcode.ilike.%$q%,localita.ilike.%$q%')
        .limit(15);
    if (!mounted) return;
    setState(() {
      risultatiRicerca = List<Map<String, dynamic>>.from(res);
      cercando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
        children: List.of({
          const Text('1. SELEZIONA CLIENTE / LOCALE (DB REALE)',
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
          const SizedBox(height: 8),
          TextField(
            controller: ricercaCtrl,
            onChanged: cercaLocale,
            decoration: InputDecoration(
              labelText: 'Cerca per Nome Bar, Codice Locale, BarCode o Città...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: cercando
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)))
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          if (risultatiRicerca.isNotEmpty && clienteSelezionato == null)
            Card(
              child: Column(
                children: risultatiRicerca
                    .map((c) => ListTile(
                          title: Text('${c['id_locale']} - ${c['nome']}',
                              style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(
                              '${c['localita']} (${c['provincia']}) | Zona: ${c['zona_nome']} | Esattore: ${c['esattore_nome']}'),
                          onTap: () => setState(() {
                            clienteSelezionato = c;
                            ricercaCtrl.clear();
                            risultatiRicerca = List.empty();
                          }),
                        ))
                    .toList(),
              ),
            ),
          if (clienteSelezionato != null)
            Card(
              color: Colors.indigo.shade50,
              child: ListTile(
                leading: const Icon(Icons.store, color: Colors.indigo, size: 30),
                title: Text('${clienteSelezionato!['id_locale']} - ${clienteSelezionato!['nome']}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${clienteSelezionato!['indirizzo']} - ${clienteSelezionato!['localita']}\nZona: ${clienteSelezionato!['zona_nome']} • Esattore: ${clienteSelezionato!['esattore_nome']}\nAWP (C6): ${clienteSelezionato!['num_c6']} | VLT: ${clienteSelezionato!['num_vlt']} | Cambiamonete: ${clienteSelezionato!['num_cha']}'),
                isThreeLine: true,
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
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloEsercentePage(locale: clienteSelezionato)));
              }),
              moduloCard('Controllo AWP', Icons.casino, Colors.purple, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloAwpPage(locale: clienteSelezionato)));
              }),
              moduloCard('Intervista DR 15', Icons.star_rate, Colors.orange, () {
                Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ModuloDr15Page(locale: clienteSelezionato)));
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
