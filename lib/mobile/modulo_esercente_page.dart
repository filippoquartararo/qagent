import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloEsercentePage extends StatefulWidget {
  final String operatore;
  final Map<String, dynamic>? recordIniziale;
  const ModuloEsercentePage({super.key, this.operatore = '', this.recordIniziale});

  @override
  State<ModuloEsercentePage> createState() => ModuloEsercentePageState();
}

class ModuloEsercentePageState extends State<ModuloEsercentePage> {
  final cercaLocaleCtrl = TextEditingController();
  final codCtrl = TextEditingController();
  final nomeCtrl = TextEditingController();
  final filialeCtrl = TextEditingController();
  final ragSocCtrl = TextEditingController();
  final nomeAltroGestCtrl = TextEditingController();
  final numAltroGestCtrl = TextEditingController();
  final concAltroGestCtrl = TextEditingController();
  final scadenzaCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  String ludopatiaEsposta = 'SI';
  String divietoMinori = 'SI';
  String tabProibiti = 'SI';
  String licenza = 'SI';
  String areaDedicata = 'SI';
  String pcScommesse = 'NO';
  String corrispCashAwp = 'SI';
  String altroGestore = 'NO';
  String posizPdaCavi = 'SI';

  List<XFile> foto = [];
  List<String> fotoEsistentiUrls = [];
  List<Map<String, dynamic>> localiTrovati = [];
  List<Map<String, dynamic>> domandeExtra = [];
  final Map<String, String> risposteExtra = {};
  bool salvataggio = false;
  dynamic idRecordInModifica;

  @override
  void initState() {
    super.initState();
    caricaDomandeExtra();
    if (widget.recordIniziale != null) {
      final r = widget.recordIniziale!;
      idRecordInModifica = r['id'];
      codCtrl.text = '${r['codice_cliente'] ?? ''}';
      nomeCtrl.text = '${r['ragione_sociale'] ?? ''}';
      filialeCtrl.text = '${r['filiale'] ?? ''}';
      cercaLocaleCtrl.text = '${codCtrl.text} - ${nomeCtrl.text}';
      ludopatiaEsposta = '${r['ludopatia_esposta'] ?? 'SI'}';
      divietoMinori = '${r['divieto_minori'] ?? 'SI'}';
      tabProibiti = '${r['tabella_giochi_proibiti'] ?? 'SI'}';
      licenza = '${r['licenza_tulps'] ?? 'SI'}';
      areaDedicata = '${r['area_gioco_dedicata'] ?? 'SI'}';
      pcScommesse = '${r['pc_raccolta_scommesse'] ?? 'NO'}';
      corrispCashAwp = '${r['corrispondenza_cash_awp'] ?? 'SI'}';
      altroGestore = '${r['altro_gestore_presente'] ?? 'NO'}';
      nomeAltroGestCtrl.text = '${r['nome_altro_gestore'] ?? ''}';
      numAltroGestCtrl.text = '${r['num_awp_altro_gestore'] ?? ''}';
      concAltroGestCtrl.text = '${r['concessionario_altro_gestore'] ?? ''}';
      posizPdaCavi = '${r['posizionamento_pda_cavi'] ?? 'SI'}';
      scadenzaCtrl.text = '${r['scadenza'] ?? ''}';
      noteCtrl.text = '${r['note'] ?? ''}';
      if (r['risposte_extra'] is Map) {
        (r['risposte_extra'] as Map).forEach((k, v) {
          risposteExtra['$k'] = '$v';
        });
      }
      final rawUrls = '${r['foto_urls'] ?? ''}'.trim();
      if (rawUrls.isNotEmpty) {
        fotoEsistentiUrls = rawUrls.split('\n').where((u) => u.trim().isNotEmpty).toList();
      }
      caricaRagioneSociale(codCtrl.text);
    }
  }
    Future<void> caricaDomandeExtra() async {
    try {
      final res = await Supabase.instance.client
          .from('config_domande_controllo')
          .select()
          .eq('modulo', 'CONTROLLO_ESERCENTE')
          .eq('attiva', true)
          .eq('domanda_extra', true)
          .order('ordine');
      if (!mounted) return;
      setState(() {
        domandeExtra = List<Map<String, dynamic>>.from(res);
        for (final d in domandeExtra) {
          final cod = '${d['codice_campo']}';
          risposteExtra.putIfAbsent(cod, () => 'SI');
        }
      });
    } catch (_) {}
  }
  Future<void> caricaRagioneSociale(String idLoc) async {
    if (idLoc.isEmpty) return;
    final res = await Supabase.instance.client
        .from('vista_locali_apparecchi')
        .select('RagioneSociale')
        .eq('IdLocale', idLoc)
        .limit(1)
        .maybeSingle();
    if (!mounted || res == null) return;
    setState(() {
      ragSocCtrl.text = '${res['RagioneSociale'] ?? ''}'.trim();
    });
  }

  void impostaLocale(Map<String, dynamic> loc) {
    final idLoc = '${loc['IdLocale'] ?? ''}'.trim();
    final nomeLoc = '${loc['locale'] ?? ''}'.trim();
    codCtrl.text = idLoc;
    nomeCtrl.text = nomeLoc;
    filialeCtrl.text = '${loc['Filiale'] ?? ''}'.trim();
    ragSocCtrl.text = '${loc['RagioneSociale'] ?? ''}'.trim();
    cercaLocaleCtrl.text = '$idLoc - $nomeLoc';
    setState(() => localiTrovati = []);
  }

  Future<void> cercaLocale(String testo) async {
    final q = testo.trim();
    if (q.length < 2) {
      setState(() => localiTrovati = []);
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
  Future<void> scattaFoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.camera, imageQuality: 70);
    if (img != null) setState(() => foto = [...foto, img]);
  }

  Future<void> scegliDaGalleria() async {
    final imgs = await ImagePicker().pickMultiImage(imageQuality: 70);
    if (imgs.isNotEmpty) setState(() => foto = [...foto, ...imgs]);
  }

  Widget chipSiNo(String titolo, String val, Function(String) onSet) {
    final opzioni = ['SI', 'NO', 'NON VERIFICATO'];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(titolo,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              children: opzioni
                  .map((o) => ChoiceChip(
                      label: Text(o, style: const TextStyle(fontSize: 12)),
                      selected: val == o,
                      onSelected: (sel) => onSet(o)))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> salva() async {
    setState(() => salvataggio = true);
    final now = DateTime.now();
    final dataStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    try {
      final storage = Supabase.instance.client.storage.from('allegati');
      final cod = codCtrl.text.trim().isEmpty ? 'NO_COD' : codCtrl.text.trim().toUpperCase();
      final ts = now.millisecondsSinceEpoch;
      final urls = List<String>.from(fotoEsistentiUrls);

      for (int i = 0; i < foto.length; i++) {
        final bytes = await File(foto[i].path).readAsBytes();
        final path = 'esercenti/${cod}_${ts}_$i.jpg';
        await storage.uploadBinary(path, bytes);
        urls.add(storage.getPublicUrl(path));
      }
      final payload = {
        'informazioni_cronologiche': now.toIso8601String(),
        'operatore': widget.operatore,
        'data_controllo': dataStr,
        'codice_cliente': cod,
        'ragione_sociale': nomeCtrl.text.trim(),
        'filiale': filialeCtrl.text.trim(),
        'ludopatia_esposta': ludopatiaEsposta,
        'divieto_minori': divietoMinori,
        'tabella_giochi_proibiti': tabProibiti,
        'licenza_tulps': licenza,
        'area_gioco_dedicata': areaDedicata,
        'pc_raccolta_scommesse': pcScommesse,
        'corrispondenza_cash_awp': corrispCashAwp,
        'altro_gestore_presente': altroGestore,
        'nome_altro_gestore': altroGestore == 'SI' ? nomeAltroGestCtrl.text.trim() : '',
        'num_awp_altro_gestore': altroGestore == 'SI' ? numAltroGestCtrl.text.trim() : '',
        'concessionario_altro_gestore': altroGestore == 'SI' ? concAltroGestCtrl.text.trim() : '',
        'posizionamento_pda_cavi': posizPdaCavi,
        'scadenza': scadenzaCtrl.text.trim(),
        'note': noteCtrl.text.trim(),
        'foto_urls': urls.join('\n'),
        'risposte_extra': risposteExtra,
        'stato_invio': 'bozza',
      };

      if (idRecordInModifica != null) {
        await Supabase.instance.client
            .from('controllo_esercente')
            .update(payload)
            .eq('id', idRecordInModifica);
      } else {
        await Supabase.instance.client.from('controllo_esercente').insert(payload);
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Controllo Esercente salvato in bozza!'), backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo Esercente')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 95),
          children: [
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
                controller: ragSocCtrl,
                decoration: const InputDecoration(
                    labelText: 'Ragione Sociale', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            chipSiNo('Materiale Ludopatia Esposto', ludopatiaEsposta,
                (v) => setState(() => ludopatiaEsposta = v)),
            chipSiNo('Cartello Divieto ai Minori Esposto', divietoMinori,
                (v) => setState(() => divietoMinori = v)),
            chipSiNo('Tabella Giochi Proibiti Esposta', tabProibiti,
                (v) => setState(() => tabProibiti = v)),
            chipSiNo('Licenza TULPS Esposta / Valida', licenza, (v) => setState(() => licenza = v)),
            chipSiNo('Area Gioco Dedicata Conforme', areaDedicata,
                (v) => setState(() => areaDedicata = v)),
            chipSiNo('Presenza PC Raccolta Scommesse', pcScommesse,
                (v) => setState(() => pcScommesse = v)),
            chipSiNo('Corrispondenza Cash / AWP', corrispCashAwp,
                (v) => setState(() => corrispCashAwp = v)),
            chipSiNo('Presenza Altro Gestore', altroGestore,
                (v) => setState(() => altroGestore = v)),
            if (altroGestore == 'SI') ...[
              const SizedBox(height: 8),
              TextField(
                  controller: nomeAltroGestCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Nome Altro Gestore', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(
                  controller: numAltroGestCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Numero AWP Altro Gestore', border: OutlineInputBorder())),
              const SizedBox(height: 8),
              TextField(
                  controller: concAltroGestCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Concessionario Altro Gestore', border: OutlineInputBorder())),
              const SizedBox(height: 8),
            ],
            chipSiNo('Posizionamento PDA e Cavi Conforme', posizPdaCavi,
                (v) => setState(() => posizPdaCavi = v)),
            if (domandeExtra.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('DOMANDE EXTRA REGIA',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.indigo)),
              ...domandeExtra.map((d) {
               final cod = '${d['codice_campo']}';
                final testo = '${d['testo_domanda'] ?? cod}';
                return chipSiNo(
                    testo, risposteExtra[cod] ?? 'SI', (v) => setState(() => risposteExtra[cod] = v));
              }),
            ],
            const SizedBox(height: 10),
            TextField(
                controller: scadenzaCtrl,
                decoration: const InputDecoration(
                    labelText: 'Scadenza / Data Prossima Verifica', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                    labelText: 'Note / Rilievi', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: scattaFoto,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('SCATTA FOTO'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: scegliDaGalleria,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('GALLERIA'),
                  ),
                ),
              ],
            ),
            if (fotoEsistentiUrls.isNotEmpty || foto.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                    'Foto allegate: ${fotoEsistentiUrls.length + foto.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
              ),
            const SizedBox(height: 16),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA CONTROLLO ESERCENTE'),
                  ),
          ],
        ),
      ),
    );
  }
}