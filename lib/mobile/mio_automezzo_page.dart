import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class MioAutomezzoPage extends StatefulWidget {
  final String nomeOperatore;
  const MioAutomezzoPage({super.key, required this.nomeOperatore});

  @override
  State<MioAutomezzoPage> createState() => MioAutomezzoPageState();
}

class MioAutomezzoPageState extends State<MioAutomezzoPage> {
  bool loading = true;
  Map<String, dynamic>? veicolo;
  List<Map<String, dynamic>> manutenzioni = [];
  List<Map<String, dynamic>> rilevazioni = [];

  @override
  void initState() {
    super.initState();
    caricaDatiVeicolo();
  }

  Future<void> caricaDatiVeicolo() async {
    setState(() => loading = true);
    try {
      final db = Supabase.instance.client;
      final nome = widget.nomeOperatore.trim().toUpperCase();
      final resMezzi = await db.from('parco_automezzi').select();
      final listaMezzi = List<Map<String, dynamic>>.from(resMezzi);

      Map<String, dynamic>? trovato;
      for (final m in listaMezzi) {
        final u1 = '${m['utilizzatore'] ?? ''}'.trim().toUpperCase();
        final u2 = '${m['assegnatario'] ?? ''}'.trim().toUpperCase();
        final u3 = '${m['driver'] ?? ''}'.trim().toUpperCase();
        if (u1 == nome || u2 == nome || u3 == nome) {
          trovato = m;
          break;
        }
      }

      if (trovato != null) {
        final targa = '${trovato['targa'] ?? ''}'.trim().toUpperCase();
        final resMan = await db
            .from('automezzi_manutenzioni')
            .select()
            .eq('targa', targa)
            .order('data_intervento', ascending: false)
            .limit(20);
        final resRil = await db
            .from('automezzi_rilevazioni_mensili')
            .select()
            .eq('targa', targa)
            .order('anno', ascending: false)
            .order('mese', ascending: false)
            .limit(12);

        manutenzioni = List<Map<String, dynamic>>.from(resMan);
        rilevazioni = List<Map<String, dynamic>>.from(resRil);
      }

      if (!mounted) return;
      setState(() {
        veicolo = trovato;
        loading = false;
      });

      if (trovato != null) {
        controllaPromemoriaMensile(trovato);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore caricamento veicolo: $e'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> controllaPromemoriaMensile(Map<String, dynamic> mezzo) async {
    final oggi = DateTime.now();
    // Attivo dal 25 del mese fino al 5 del mese successivo
    if (oggi.day < 25 && oggi.day > 5) return;

    final int meseRif = oggi.day <= 5 ? (oggi.month == 1 ? 12 : oggi.month - 1) : oggi.month;
    final int annoRif = (oggi.day <= 5 && oggi.month == 1) ? oggi.year - 1 : oggi.year;

    final giaInserita = rilevazioni.any((r) => r['anno'] == annoRif && r['mese'] == meseRif);
    if (giaInserita) return;

    final prefs = await SharedPreferences.getInstance();
    final chiaveOggi = 'km_prompt_${mezzo['targa']}_${annoRif}_${meseRif}_${oggi.day}';
    if (prefs.getBool(chiaveOggi) == true) return;
    await prefs.setBool(chiaveOggi, true);

    if (!mounted) return;
    apriInserimentoKmDialog(mezzo, mesePredefinito: meseRif, annoPredefinito: annoRif);
  }

  Future<void> apriInserimentoKmDialog(
    Map<String, dynamic> mezzo, {
    int? mesePredefinito,
    int? annoPredefinito,
  }) async {
    final oggi = DateTime.now();
    final mese = mesePredefinito ?? oggi.month;
    final anno = annoPredefinito ?? oggi.year;
    final kmCtrl = TextEditingController();
    bool salvataggio = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.speed, color: Colors.teal),
              const SizedBox(width: 8),
              Expanded(child: Text('Rilevazione Km • $mese/$anno')),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Targa: ${mezzo['targa']} (${mezzo['modello'] ?? ''})'),
              const SizedBox(height: 12),
              TextField(
                controller: kmCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Chilometri attuali sul cruscotto *',
                  prefixIcon: Icon(Icons.edit_road),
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
                          const SnackBar(content: Text('Inserisci un valore chilometri valido')),
                        );
                        return;
                      }
                      setDialogState(() => salvataggio = true);
                      try {
                        await Supabase.instance.client.from('automezzi_rilevazioni_mensili').insert({
                          'targa': mezzo['targa'],
                          'anno': anno,
                          'mese': mese,
                          'km_attuali': km,
                          'driver': widget.nomeOperatore.trim().toUpperCase(),
                        });
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          const SnackBar(
                            content: Text('Chilometri mensili registrati con successo!'),
                            backgroundColor: Colors.green,
                          ),
                        );
                        caricaDatiVeicolo();
                      } catch (e) {
                        setDialogState(() => salvataggio = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text('Errore salvataggio km: $e'), backgroundColor: Colors.red),
                        );
                      }
                    },
              icon: const Icon(Icons.check),
              label: Text(salvataggio ? 'SALVATAGGIO...' : 'INVIA KM'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Il Mio Automezzo')),
      floatingActionButton: veicolo == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () => apriInserimentoKmDialog(veicolo!),
              backgroundColor: Colors.teal,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.speed),
              label: const Text('INSERISCI KM'),
            ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : veicolo == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Nessun veicolo risulta attualmente assegnato al tuo profilo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                    ),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: caricaDatiVeicolo,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.directions_car, color: Colors.teal, size: 30),
                                  const SizedBox(width: 10),
                                  Text(
                                    '${veicolo!['targa'] ?? ''}',
                                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${veicolo!['marca'] ?? ''} ${veicolo!['modello'] ?? ''}'.trim(),
                                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                              ),
                              const Divider(height: 20),
                              Text('Alimentazione: ${veicolo!['alimentazione'] ?? '-'}'),
                              Text('Scadenza Assicurazione: ${veicolo!['scadenza_assicurazione'] ?? '-'}'),
                              Text('Scadenza Revisione: ${veicolo!['scadenza_revisione'] ?? '-'}'),
                              if ('${veicolo!['carta_dkv'] ?? ''}'.isNotEmpty)
Text('Carta DKV: ${veicolo!['carta_dkv']}'),
if ('${veicolo!['telepass'] ?? ''}'.isNotEmpty)
Text('Telepass: ${veicolo!['telepass']}'),
],
),
),
),
const SizedBox(height: 16),
const Text(
'STORICO MANUTENZIONI & TAGLIANDI',
style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo),
),
const SizedBox(height: 8),
if (manutenzioni.isEmpty)
const Card(
child: ListTile(title: Text('Nessuna manutenzione registrata')),
)
else
...manutenzioni.map((m) => Card(
child: ListTile(
leading: const Icon(Icons.build_circle, color: Colors.orange),
title: Text('${m['descrizione'] ?? m['tipo_intervento'] ?? 'Intervento'}'),
subtitle: Text(
'Data: ${m['data_intervento'] ?? '-'} • Km: ${m['km'] ?? '-'}',
),
),
)),
],
),
),
);
}
}