import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ModuloAwpPage extends StatefulWidget {
  final String operatore;
  final Map<String, dynamic>? recordIniziale;
  const ModuloAwpPage({super.key, this.operatore = '', this.recordIniziale});

  @override
  State<ModuloAwpPage> createState() => ModuloAwpPageState();
}

class ModuloAwpPageState extends State<ModuloAwpPage> {
  final cercaLocaleCtrl = TextEditingController();
  final codCtrl = TextEditingController();
  final nomeLocaleCtrl = TextEditingController();
  final filialeCtrl = TextEditingController();
  final esattoreCtrl = TextEditingController();
  final matCtrl = TextEditingController();
  final scadenzaCtrl = TextEditingController();
  final qrcodeCtrl = TextEditingController();
  final noteCtrl = TextEditingController();

  String caricaCash = 'NON VERIFICATO';
  String schedaAncorata = 'SI';
  String ludopatiaAwp = 'SI';
  String pulsantiIntegri = 'SI';
  String nullaOsta = 'SI';
  String etichettaEsterna = 'SI';
  String sigilliIntegri = 'SI';
  String schedaEsplicativa = 'SI';
  String luciTestatina = 'SI';
  String luciPlancia = 'SI';
  String pulitoEsterno = 'SI';
  String pulitoInterno = 'SI';
  String cambiamoneteAncorato = 'NON VERIFICATO';
  String batteriaContinuita = 'NON VERIFICATO';

  bool salvataggio = false;
  bool caricamentoApp = false;
  List<Map<String, dynamic>> localiTrovati = [];
  List<Map<String, dynamic>> apparecchiLocale = [];
  List<Map<String, dynamic>> domandeExtra = [];
  final Map<String, String> risposteExtra = {};
  Map<String, Map<String, dynamic>> compilatiOggi = {};
  String? pkaSelezionato;
  dynamic idRecordInModifica;

  @override
  void initState() {
    super.initState();
    caricaDomandeExtra();
    if (widget.recordIniziale != null) {
      caricaDaRecordEsistente(widget.recordIniziale!);
    }
  }
  Future<void> caricaDomandeExtra() async {
    try {
      final res = await Supabase.instance.client
          .from('config_domande_controllo')
          .select()
          .eq('modulo', 'CONTROLLO_AWP')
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
  void caricaDaRecordEsistente(Map<String, dynamic> r) {
    idRecordInModifica = r['id'];
    codCtrl.text = '${r['codice_cliente'] ?? ''}';
    nomeLocaleCtrl.text = '${r['nome_locale'] ?? ''}';
    filialeCtrl.text = '${r['filiale'] ?? ''}';
    esattoreCtrl.text = '${r['esattore'] ?? ''}';
    matCtrl.text = '${r['matricola_awp'] ?? ''}';
    scadenzaCtrl.text = '${r['scadenza'] ?? ''}';
    qrcodeCtrl.text = '${r['qrcode'] ?? ''}';
    noteCtrl.text = '${r['note'] ?? ''}';
    cercaLocaleCtrl.text = '${codCtrl.text} - ${nomeLocaleCtrl.text}';
    caricaCash = '${r['carica_fisica_cash'] ?? 'NON VERIFICATO'}';
    schedaAncorata = '${r['scheda_ancorata_mobile'] ?? 'SI'}';
    ludopatiaAwp = '${r['ludopatia_presente_awp'] ?? 'SI'}';
    pulsantiIntegri = '${r['pulsanti_esternamente_integri'] ?? 'SI'}';
    nullaOsta = '${r['nulla_osta_esposto'] ?? 'SI'}';
    etichettaEsterna = '${r['etichetta_esterna_presente'] ?? 'SI'}';
    sigilliIntegri = '${r['sigilli_integri'] ?? 'SI'}';
    schedaEsplicativa = '${r['scheda_esplicativa_presente'] ?? 'SI'}';
    luciTestatina = '${r['luci_testatina_funzionanti'] ?? 'SI'}';
    luciPlancia = '${r['luci_plancia_funzionanti'] ?? 'SI'}';
    pulitoEsterno = '${r['apparecchio_esternamente_pulito'] ?? 'SI'}';
    pulitoInterno = '${r['apparecchio_internamente_pulito'] ?? 'SI'}';
    cambiamoneteAncorato = '${r['cambiamonete_ancorato'] ?? 'NON VERIFICATO'}';
    batteriaContinuita = '${r['batteria_gruppo_continuita'] ?? 'NON VERIFICATO'}';
    if (r['risposte_extra'] is Map) {
      (r['risposte_extra'] as Map).forEach((k, v) {
        risposteExtra['$k'] = '$v';
      });
    }
    caricaApparecchiDelLocale(codCtrl.text);
  }

  void resetRispostePerNuovaMacchina() {
    idRecordInModifica = null;
    caricaCash = 'NON VERIFICATO';
    schedaAncorata = 'SI';
    ludopatiaAwp = 'SI';
    pulsantiIntegri = 'SI';
    nullaOsta = 'SI';
    etichettaEsterna = 'SI';
    sigilliIntegri = 'SI';
    schedaEsplicativa = 'SI';
    luciTestatina = 'SI';
    luciPlancia = 'SI';
    pulitoEsterno = 'SI';
    pulitoInterno = 'SI';
    cambiamoneteAncorato = 'NON VERIFICATO';
    batteriaContinuita = 'NON VERIFICATO';
    scadenzaCtrl.clear();
    qrcodeCtrl.clear();
    noteCtrl.clear();
    for (final d in domandeExtra) {
      risposteExtra['${d['codice_campo']}'] = 'SI';
    }
  }

  void impostaLocale(Map<String, dynamic> loc) {
    final idLoc = '${loc['IdLocale'] ?? ''}'.trim();
    final nomeLoc = '${loc['locale'] ?? ''}'.trim();
    codCtrl.text = idLoc;
    nomeLocaleCtrl.text = nomeLoc;
    filialeCtrl.text = '${loc['Filiale'] ?? ''}'.trim();
    esattoreCtrl.text = '${loc['EsattoreNome'] ?? ''}'.trim();
    cercaLocaleCtrl.text = '$idLoc - $nomeLoc';
    setState(() {
      localiTrovati = [];
      pkaSelezionato = null;
      matCtrl.clear();
      resetRispostePerNuovaMacchina();
    });
    caricaApparecchiDelLocale(idLoc);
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

  Future<void> caricaApparecchiDelLocale(String idLoc) async {
    if (idLoc.isEmpty) return;
    setState(() => caricamentoApp = true);
    final resApp = await Supabase.instance.client
        .from('vista_locali_apparecchi')
        .select()
        .eq('IdLocale', idLoc);
    final resFatti = await Supabase.instance.client
        .from('controllo_awp')
        .select()
        .eq('codice_cliente', idLoc)
        .eq('stato_invio', 'bozza');

    final mappaFatti = <String, Map<String, dynamic>>{};
    for (final f in List<Map<String, dynamic>>.from(resFatti)) {
      mappaFatti['${f['matricola_awp'] ?? ''}'.trim().toUpperCase()] = f;
    }

    if (!mounted) return;
    setState(() {
      apparecchiLocale = List<Map<String, dynamic>>.from(resApp);
      compilatiOggi = mappaFatti;
      caricamentoApp = false;
    });
  }

  void selezionaMacchina(Map<String, dynamic> a) {
    final idApp = ('${a['Identificativo'] ?? ''}'.trim().isNotEmpty &&
            '${a['Identificativo']}' != 'NULL')
        ? '${a['Identificativo']}'.trim().toUpperCase()
        : '${a['Codice'] ?? ''}'.trim().toUpperCase();

    setState(() {
      pkaSelezionato = '${a['PKA']}';
      matCtrl.text = idApp;
      if (compilatiOggi.containsKey(idApp)) {
        caricaDaRecordEsistente(compilatiOggi[idApp]!);
      } else {
        resetRispostePerNuovaMacchina();
      }
    });
  }

  Widget chipDomanda(String titolo, String val, Function(String) onSet) {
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
    final mat = matCtrl.text.trim().toUpperCase();
    if (mat.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Seleziona o inserisci la matricola della macchina'),
            backgroundColor: Colors.orange),
      );
      return;
    }

    setState(() => salvataggio = true);
    final now = DateTime.now();
    final dataStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}';
    final payload = {
      'informazioni_cronologiche': now.toIso8601String(),
      'operatore': widget.operatore,
      'data_controllo': dataStr,
      'matricola_awp': mat,
      'codice_cliente': codCtrl.text.trim().toUpperCase(),
      'nome_locale': nomeLocaleCtrl.text.trim(),
      'filiale': filialeCtrl.text.trim(),
      'esattore': esattoreCtrl.text.trim(),
      'carica_fisica_cash': caricaCash,
      'scheda_ancorata_mobile': schedaAncorata,
      'ludopatia_presente_awp': ludopatiaAwp,
      'pulsanti_esternamente_integri': pulsantiIntegri,
      'nulla_osta_esposto': nullaOsta,
      'etichetta_esterna_presente': etichettaEsterna,
      'sigilli_integri': sigilliIntegri,
      'scheda_esplicativa_presente': schedaEsplicativa,
      'luci_testatina_funzionanti': luciTestatina,
      'luci_plancia_funzionanti': luciPlancia,
      'apparecchio_esternamente_pulito': pulitoEsterno,
      'apparecchio_internamente_pulito': pulitoInterno,
      'cambiamonete_ancorato': cambiamoneteAncorato,
      'batteria_gruppo_continuita': batteriaContinuita,
      'scadenza': scadenzaCtrl.text.trim(),
      'qrcode': qrcodeCtrl.text.trim(),
      'note': noteCtrl.text.trim(),
      'risposte_extra': risposteExtra,
      'stato_invio': 'bozza',
    };

    try {
      if (idRecordInModifica != null) {
        await Supabase.instance.client
            .from('controllo_awp')
            .update(payload)
            .eq('id', idRecordInModifica);
      } else {
        await Supabase.instance.client.from('controllo_awp').insert(payload);
      }
      await caricaApparecchiDelLocale(codCtrl.text.trim());
      if (!mounted) return;
      setState(() {
        pkaSelezionato = null;
        matCtrl.clear();
        resetRispostePerNuovaMacchina();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Macchina $mat salvata! Seleziona la prossima dal menu.'),
            backgroundColor: Colors.green),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Errore AWP: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() => salvataggio = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Controllo AWP')),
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
            if (caricamentoApp)
              const Padding(
                  padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator())),
            if (apparecchiLocale.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                value: pkaSelezionato,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText:
                      'Seleziona Macchina (${compilatiOggi.length}/${apparecchiLocale.length} compilate)',
                  border: const OutlineInputBorder(),
                ),
                items: apparecchiLocale.map((a) {
                  final idApp = ('${a['Identificativo'] ?? ''}'.trim().isNotEmpty &&
                          '${a['Identificativo']}' != 'NULL')
                      ? '${a['Identificativo']}'.trim().toUpperCase()
                      : '${a['Codice'] ?? ''}'.trim().toUpperCase();
                  final giaFatto = compilatiOggi.containsKey(idApp);
                  return DropdownMenuItem<String>(
                    value: '${a['PKA']}',
                    child: Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 13,
                          color: giaFatto ? Colors.green : Colors.grey.shade400,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${a['Categoria']} • $idApp - ${a['Nome']}${giaFatto ? ' (Modifica)' : ''}',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: giaFatto ? FontWeight.bold : FontWeight.normal,
                              color: giaFatto ? Colors.green.shade800 : Colors.black87,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (v) {
                  if (v == null) return;
                  final sc = apparecchiLocale.firstWhere((e) => '${e['PKA']}' == v);
                  selezionaMacchina(sc);
                },
              ),
              const SizedBox(height: 10),
            ],
            if (idRecordInModifica != null)
              Container(
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                    color: Colors.amber.shade100, borderRadius: BorderRadius.circular(8)),
                child: Text('Modifica controllo già compilato per: ${matCtrl.text}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
              ),
            TextField(
                controller: matCtrl,
                decoration: const InputDecoration(
                    labelText: 'Identificativo o Matricola AWP', border: OutlineInputBorder())),
            const SizedBox(height: 10),
            chipDomanda('Carica Fisica Cash corrispondente al Q.odi', caricaCash,
                (v) => setState(() => caricaCash = v)),
            chipDomanda('Scheda Ancorata su Mobile', schedaAncorata,
                (v) => setState(() => schedaAncorata = v)),
            chipDomanda('Ludopatia Presente su AWP', ludopatiaAwp,
                (v) => setState(() => ludopatiaAwp = v)),
            chipDomanda('Pulsanti Esternamente Integri', pulsantiIntegri,
                (v) => setState(() => pulsantiIntegri = v)),
            chipDomanda('Nulla Osta Esposti', nullaOsta, (v) => setState(() => nullaOsta = v)),
            chipDomanda('Etichetta Esterna Presente', etichettaEsterna,
                (v) => setState(() => etichettaEsterna = v)),
            chipDomanda('Sigillo Scheda Presente / Integro', sigilliIntegri,
                (v) => setState(() => sigilliIntegri = v)),
            chipDomanda('Scheda Esplicativa Presente', schedaEsplicativa,
                (v) => setState(() => schedaEsplicativa = v)),
            chipDomanda('Luci Testatina Funzionanti', luciTestatina,
                (v) => setState(() => luciTestatina = v)),
            chipDomanda('Luci Plancia Funzionanti', luciPlancia,
                (v) => setState(() => luciPlancia = v)),
            chipDomanda('Apparecchio Esternamente Pulito', pulitoEsterno,
                (v) => setState(() => pulitoEsterno = v)),
            chipDomanda('Apparecchio Internamente Pulito', pulitoInterno,
                (v) => setState(() => pulitoInterno = v)),
            chipDomanda('Cambiamonete Ancorato', cambiamoneteAncorato,
                (v) => setState(() => cambiamoneteAncorato = v)),
            chipDomanda('Batteria Gruppo Continuità', batteriaContinuita,
                (v) => setState(() => batteriaContinuita = v)),
            if (domandeExtra.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('DOMANDE EXTRA REGIA',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.purple)),
              ...domandeExtra.map((d) {
                final cod = '${d['codice_domanda']}';
                final testo = '${d['testo_domanda'] ?? cod}';
                return chipDomanda(
                    testo, risposteExtra[cod] ?? 'SI', (v) => setState(() => risposteExtra[cod] = v));
              }),
            ],
            const SizedBox(height: 10),
            TextField(
                controller: qrcodeCtrl,
                decoration: const InputDecoration(
                    labelText: 'Codice QR / Identificativo Esterno', border: OutlineInputBorder())),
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
            const SizedBox(height: 16),
            salvataggio
                ? const Center(child: CircularProgressIndicator())
                : FilledButton.icon(
                    onPressed: salva,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.all(16)),
                    icon: const Icon(Icons.save),
                    label: const Text('SALVA CONTROLLO AWP'),
                  ),
          ],
        ),
      ),
    );
  }
}

