import 'package:flutter/material.dart';
import 'package:signature/signature.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloDr15Page extends StatefulWidget {
  final String operatore;
  const ModuloDr15Page({super.key, this.operatore = ''});

  @override
  State<ModuloDr15Page> createState() => ModuloDr15PageState();
}

class ModuloDr15PageState extends State<ModuloDr15Page> {
  final cercaLocaleCtrl = TextEditingController();
  final codCtrl = TextEditingController();
  final nomeCtrl = TextEditingController();
  final esattoreCtrl = TextEditingController();
  final tecnicoCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  String tempiGuasti = 'OTTIMO';
  String tempiRicambi = 'OTTIMO';
  String profEsattore = 'OTTIMO';
  String cortEsattore = 'OTTIMO';
  String profTecnico = 'OTTIMO';
  String cortTecnico = 'OTTIMO';
  String soddisfattoAwp = 'SI';
  String consiglierebbeRgi = 'SI';

  List<Map<String, dynamic>> localiTrovati = List.empty();
  bool salvataggio = false;
  final firmaCtrl = SignatureController(penStrokeWidth: 3, penColor: Colors.black);

  void impostaLocale(Map<String, dynamic> loc) {
    final idLoc = '${loc['IdLocale'] ?? ''}'.trim();
    final nomeLoc = '${loc['locale'] ?? ''}'.trim();
    codCtrl.text = idLoc;
    nomeCtrl.text = nomeLoc;
    esattoreCtrl.text = '${loc['EsattoreNome'] ?? ''}'.trim();
    cercaLocaleCtrl.text = '$idLoc - $nomeLoc';
    setState(() => localiTrovati = List.empty());
  }

  Future<void> cercaLocale(String testo) async {
    final q = testo.trim();
    if (q.length < 2) {
      setState(() => localiTrovati = List.empty());
      return;
    }
    final res = await Supabase.instance.client
        .from('vista_locali_apparecchi')
        .select()
        .or('locale.ilike.%$q%,"IdLocale".ilike.%$q%,"Localita".ilike.%$q%')
        .limit(50);

    final mappaUnici = <String, Map<String, dynamic>>{};
    for (final r in List<Map<String, dynamic>>.from(res)) {
      final key = '${r['IdLocale']}_${r['Filiale']}';
      if (!mappaUnici.containsKey(key)) mappaUnici[key] = r;
    }
    if (!mounted) return;
    setState(() => localiTrovati = mappaUnici.values.take(10).toList());
  }

  Widget sceltaCard(String titolo, String val, List<String> opzioni, Function(String) onSet) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.of({
            Text(titolo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              children: opzioni
                  .map((o) => ChoiceChip(
                      label: Text(o, style: const TextStyle(fontSize: 12)),
                      selected: val == o,
                      onSelected: (_) => onSet(o)))
                  .toList(),
            ),
          }),
        ),
      ),
    );
  }
  Future<void> salva() async {
    setState(() => salvataggio = true);
    final now = DateTime.now();
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final cod = codCtrl.text.trim().isEmpty ? 'NO_COD' : codCtrl.text.trim().toUpperCase();
      final ts = now.millisecondsSinceEpoch;
      String firmaUrl = '';

      if (firmaCtrl.isNotEmpty) {
        final bytes = await firmaCtrl.toPngBytes();
        if (bytes != null) {
          final path = 'firme/dr15_${cod}_$ts.png';
          await storage.uploadBinary(path, bytes);
          firmaUrl = storage.getPublicUrl(path);
        }
      }

      await Supabase.instance.client.from('intervista_soddisfazione').insert({
        'informazioni_cronologiche': now.toIso8601String(),
        'operatore': widget.operatore,
        'nome_locale': nomeCtrl.text.trim(),
        'codice_cliente': cod,
        'tempi_risposta_guasti': tempiGuasti,
        'tempi_risposta_ricarica_change': tempiRicambi,
        'nome_esattore': esattoreCtrl.text.trim(),
        'professionalita_esattore': profEsattore,
        'cortesia_dialogo_esattore': cortEsattore,
        'nome_tecnico_installatore': tecnicoCtrl.text.trim(),
        'professionalita_tecnico': profTecnico,
        'cortesia_dialogo_tecnico': cortTecnico,
        'soddisfatto_awp': soddisfattoAwp,
        'consiglierebbe_rgi': consiglierebbeRgi,
        'suggerimenti_note': noteCtrl.text.trim(),
        'firma_esercente_url': firmaUrl,
      });

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Intervista DR 15 salvata su Supabase!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore DR 15: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final giudizi = List.of({'OTTIMO', 'BUONO', 'SUFFICIENTE', 'SCARSO'});
    final siNo = List.of({'SI', 'NO'});
    return Scaffold(
      appBar: AppBar(title: const Text('Intervista DR 15')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: List.of({
            TextField(
              controller: cercaLocaleCtrl,
              onChanged: cercaLocale,
              decoration: const InputDecoration(
                labelText: 'Cerca / Seleziona Locale (Nome, Codice o Città)',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
            ),
            if (localiTrovati.isNotEmpty)
              Card(
                child: Column(
                  children: localiTrovati
                      .map((c) => ListTile(
                            title: Text('${c['IdLocale']} - ${c['locale']}',
                                style: const TextStyle(fontWeight: FontWeight.bold)),
                            subtitle: Text('${c['Localita']} (${c['Filiale']})'),
                            onTap: () => impostaLocale(c),
                          ))
                      .toList(),
                ),
              ),
            const SizedBox(height: 10),
            TextField(
                controller: codCtrl,
                decoration:
                    const InputDecoration(labelText: 'Codice Locale', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: nomeCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nome Locale', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            sceltaCard('Tempi di risposta per guasti', tempiGuasti, giudizi,
                (v) => setState(() => tempiGuasti = v)),
            sceltaCard('Tempi di risposta ricarica change / ricambi', tempiRicambi, giudizi,
                (v) => setState(() => tempiRicambi = v)),
            const SizedBox(height: 6),
            TextField(
                controller: esattoreCtrl,
                decoration:
                    const InputDecoration(labelText: 'Nome Esattore', border: OutlineInputBorder())),
            sceltaCard('Professionalità Esattore', profEsattore, giudizi,
                (v) => setState(() => profEsattore = v)),
            sceltaCard('Cortesia e Dialogo Esattore', cortEsattore, giudizi,
                (v) => setState(() => cortEsattore = v)),
            const SizedBox(height: 6),
            TextField(
                controller: tecnicoCtrl,
                decoration: const InputDecoration(
                    labelText: 'Nome Tecnico Installatore', border: OutlineInputBorder())),
            sceltaCard('Professionalità Tecnico Installatore', profTecnico, giudizi,
                (v) => setState(() => profTecnico = v)),
            sceltaCard('Cortesia e Dialogo Tecnico', cortTecnico, giudizi,
                (v) => setState(() => cortTecnico = v)),
            sceltaCard('Soddisfatto delle AWP', soddisfattoAwp, siNo,
                (v) => setState(() => soddisfattoAwp = v)),
            sceltaCard('Consiglierebbe la RGI ad un collega?', consiglierebbeRgi, siNo,
                (v) => setState(() => consiglierebbeRgi = v)),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                    labelText: 'Suggerimenti / Note Esercente', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            const Text('FIRMA DELL\'ESERCENTE:', style: TextStyle(fontWeight: FontWeight.bold)),
            Container(
              decoration: BoxDecoration(border: Border.all(color: Colors.grey)),
              child:
                  Signature(controller: firmaCtrl, height: 120, backgroundColor: Colors.grey.shade100),
            ),
            TextButton(onPressed: () => firmaCtrl.clear(), child: const Text('Cancella Firma')),
            const SizedBox(height: 8),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA INTERVISTA DR 15'),
                  ),
          }),
        ),
      ),
    );
  }
}
