import 'package:flutter/material.dart';
import 'foto_zoom_dialog.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'web_dashboard_widgets.dart';
import 'web_login_page.dart';
import 'web_permessi_page.dart';
import 'web_sezioni_extra.dart';
import 'web_controlli_nc_page.dart';


class WebPortalPage extends StatefulWidget {
  final Map<String, dynamic> profiloUtente;
  const WebPortalPage({super.key, required this.profiloUtente});

  @override
  State<WebPortalPage> createState() => WebPortalPageState();
}

class WebPortalPageState extends State<WebPortalPage> {
  String sezione = 'dashboard';
  List<Map<String, dynamic>> mezzi = List.empty();
  String filtroRicerca = '';
  bool loading = false;

  bool get isSuperAdmin => widget.profiloUtente['is_super_admin'] == true;
  String livello(String col) => (widget.profiloUtente[col] ?? 'nessuno').toString();

  @override
  void initState() {
    super.initState();
    caricaMezzi();
  }

  Future<void> caricaMezzi() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from('controllo_automezzo')
        .select()
        .order('id', ascending: false);
    setState(() {
      mezzi = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  List<Map<String, dynamic>> get mezziFiltrati {
    if (filtroRicerca.trim().isEmpty) return mezzi;
    final q = filtroRicerca.toLowerCase();
    return mezzi.where((m) {
      final targa = (m['targa'] ?? '').toString().toLowerCase();
      final driver = (m['driver'] ?? '').toString().toLowerCase();
      return targa.contains(q) || driver.contains(q);
    }).toList();
  }

  void copiaCsv() {
    final buf = StringBuffer('ID;Data;Targa;Driver;Km;Cabina;Vano;Carrozzeria;Danni;Pneumatici\n');
    for (var m in mezziFiltrati) {
      buf.writeln(
          '${m['id']};${m['informazioni_cronologiche']};${m['targa']};${m['driver']};${m['km']};${m['stato_cabina']};${m['vano_carico']};${m['carrozzeria']};${m['descrizione_danni_carrozzeria']};${m['pneumatici']}');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tabella copiata in CSV per Excel!'), backgroundColor: Colors.green),
    );
  }
  void apriScheda(Map<String, dynamic> m) {
    final righeFoto = (m['foto_urls'] ?? '').toString().split('\n').where((r) => r.contains('http')).toList();
    final firma = (m['firma_driver_url'] ?? '').toString();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Verbale #${m['id']} • ${m['targa']} (${m['driver']})'),
        content: SizedBox(
          width: 680,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.of({
                Text('Data: ${m['informazioni_cronologiche']} | Km: ${m['km']} | Gomme: ${m['pneumatici']}'),
                Text('Cabina: ${m['stato_cabina']} | Vano: ${m['vano_carico']} | Carrozzeria: ${m['carrozzeria']}'),
                Text('Libretto: ${m['libretto_e_assicurazione']} | Spie: ${m['spie_accese']} | GPS: ${m['funzionalita_gps']} | DR31: ${m['dr_31_presente']}'),
                if ((m['descrizione_danni_carrozzeria'] ?? '').toString().isNotEmpty)
                  Text('Danni: ${m['descrizione_danni_carrozzeria']}',
                      style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: righeFoto.map((r) {
                    final idx = r.indexOf('http');
                    final lbl = idx > 2 ? r.substring(0, idx - 2) : 'Foto';
                    return Column(
                      children: List.of({
                        Text(lbl, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        InkWell(
  onTap: () => apriFotoIngrandita(context, r.substring(idx).trim(), '$lbl • ${m['targa']}'),
  child: Tooltip(
    message: 'Clicca per ingrandire',
    child: Image.network(r.substring(idx).trim(), width: 180, height: 130, fit: BoxFit.cover),
  ),
),
                      }),
                    );
                  }).toList(),
                ),
                if (firma.startsWith('http')) ...List.of({
                  const SizedBox(height: 12),
                  const Text('Firma Driver:', style: TextStyle(fontWeight: FontWeight.bold)),
                  InkWell(
  onTap: () => apriFotoIngrandita(context, firma, 'Firma Driver • ${m['targa']}'),
  child: Tooltip(
    message: 'Clicca per ingrandire',
    child: Image.network(firma, height: 90),
  ),
),

                }),
              }),
            ),
          ),
        ),
        actions: List.of({
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CHIUDI'))
        }),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('QAgent Web • ${widget.profiloUtente['nome_completo']}'),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
        actions: List.of({
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (!mounted) return;
              Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const WebLoginPage()));
            },
          )
        }),
      ),
      body: Row(
        children: List.of({
          Container(
            width: 230,
            color: Colors.grey.shade100,
            child: ListView(
              children: List.of({
                if (livello('perm_dashboard') != 'nessuno')
                  ListTile(
                    leading: const Icon(Icons.analytics),
                    title: const Text('Dashboard & Grafici'),
                    selected: sezione == 'dashboard',
                    onTap: () => setState(() => sezione = 'dashboard'),
                  ),
                if (livello('perm_automezzi') != 'nessuno')
                  ListTile(
                    leading: const Icon(Icons.directions_car),
                    title: const Text('Tabella Automezzi'),
                    selected: sezione == 'automezzi',
                    onTap: () => setState(() => sezione = 'automezzi'),
                  ),
                if (livello('perm_controlli_locali') != 'nessuno') ...List.of({
                  ListTile(
                    leading: const Icon(Icons.storefront),
                    title: const Text('Controlli Esercenti'),
                    selected: sezione == 'esercenti',
                    onTap: () => setState(() => sezione = 'esercenti'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.casino),
                    title: const Text('Controlli AWP'),
                    selected: sezione == 'awp',
                    onTap: () => setState(() => sezione = 'awp'),
                  ),
                }),
                if (livello('perm_soddisfazione') != 'nessuno')
                  ListTile(
                    leading: const Icon(Icons.star_rate),
                    title: const Text('Interviste DR 15'),
                    selected: sezione == 'dr15',
                    onTap: () => setState(() => sezione = 'dr15'),
                  ),
                if (livello('perm_fondo_cassa') != 'nessuno')
                  ListTile(
                    leading: const Icon(Icons.euro),
                    title: const Text('Verifica Fondo Cassa'),
                    selected: sezione == 'cassa',
                    onTap: () => setState(() => sezione = 'cassa'),
                  ),
                             ListTile(
               leading: const Icon(Icons.report_problem, color: Colors.red),
               title: const Text('Non Conformità'),
               selected: sezione == 'non_conformita',
               onTap: () => setState(() => sezione = 'non_conformita'),
             ),
             ListTile(
               leading: const Icon(Icons.fact_check, color: Colors.indigo),
               title: const Text('Copertura Controlli 2026'),
               selected: sezione == 'copertura_2026',
               onTap: () => setState(() => sezione = 'copertura_2026'),
             ),
             if (isSuperAdmin) ...List.of({
               const Divider(),
               ListTile(
                 leading: const Icon(Icons.tune, color: Colors.teal),
                 title: const Text('Regia Domande & NC'),
                 selected: sezione == 'regia_domande',
                 onTap: () => setState(() => sezione = 'regia_domande'),
               ),

    ListTile(
                    leading: const Icon(Icons.admin_panel_settings, color: Colors.indigo),
                    title: const Text('Gestione Permessi'),
                    selected: sezione == 'permessi',
                    onTap: () => setState(() => sezione = 'permessi'),
                  ),
                }),
              }),
            ),
          ),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : sezione == 'permessi'
                    ? const GestionePermessiPage()
                                     : sezione == 'non_conformita'
                     ? Padding(
                         padding: const EdgeInsets.all(20),
                         child: GestioneNonConformitaWeb(
                             nomeAdmin: '${widget.profiloUtente['nome_completo'] ?? 'Admin'}'),
                       )
                     : sezione == 'copertura_2026'
                         ? const Padding(
                             padding: EdgeInsets.all(20),
                             child: CoperturaControlli2026Web(),
                           )
                         : sezione == 'regia_domande'
                             ? const Padding(
                                 padding: EdgeInsets.all(20),
                                 child: RegiaDomandeWeb(),
                               )
                    : sezione == 'automezzi'
                        ? buildTabellaAutomezzi()
                        : sezione == 'esercenti'
                            ? SezioneGenericaWeb(
                                titolo: 'Controlli Esercenti',
                                tabella: 'controllo_esercente',
                                colonne: List.of({'id', 'codice_cliente', 'ragione_sociale', 'licenza_tulps', 'decoro_sala', 'note'}),
                                isSuperAdmin: isSuperAdmin,
                                puoScrivere: livello('perm_controlli_locali') == 'scrittura',
                              )
                            : sezione == 'awp'
                                ? SezioneGenericaWeb(
                                    titolo: 'Controlli AWP',
                                    tabella: 'controllo_awp',
                                    colonne: List.of({'id', 'codice_cliente', 'matricola_awp', 'sigilli_integri', 'collegamento_rete', 'note'}),
                                    isSuperAdmin: isSuperAdmin,
                                    puoScrivere: livello('perm_controlli_locali') == 'scrittura',
                                  )
                                : sezione == 'dr15'
                                    ? SezioneGenericaWeb(
                                        titolo: 'Interviste Soddisfazione DR 15',
                                        tabella: 'intervista_soddisfazione',
                                        colonne: List.of({'id', 'codice_cliente', 'nome_locale', 'voto_assistenza_tecnica', 'voto_soddisfazione_generale', 'suggerimenti_note'}),
                                        isSuperAdmin: isSuperAdmin,
                                        puoScrivere: livello('perm_soddisfazione') == 'scrittura',
                                      )
                                    : sezione == 'cassa'
                                        ? SezioneGenericaWeb(
                                            titolo: 'Verifiche Fondo Cassa',
                                            tabella: 'verifica_fondo_cassa',
                                            colonne: List.of({'id', 'filiale', 'nome_esattore', 'fondo_teorico', 'totale_rilevato', 'differenza'}),
                                            isSuperAdmin: isSuperAdmin,
                                            puoScrivere: livello('perm_fondo_cassa') == 'scrittura',
                                          )
                                        : DashboardGraficiMezzi(mezzi: mezzi),
          ),
        }),
      ),
    );
  }
  Widget buildTabellaAutomezzi() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: List.of({
          Row(
            children: List.of({
              Expanded(
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Cerca per Targa o Nome Driver...',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => filtroRicerca = v),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: copiaCsv,
                icon: const Icon(Icons.download),
                label: const Text('ESPORTA EXCEL (CSV)'),
              ),
              IconButton(icon: const Icon(Icons.refresh), onPressed: caricaMezzi),
            }),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(Colors.indigo.shade50),
                columns: const <DataColumn>[
                  DataColumn(label: Text('Data')),
                  DataColumn(label: Text('Targa')),
                  DataColumn(label: Text('Driver')),
                  DataColumn(label: Text('Km')),
                  DataColumn(label: Text('Carrozzeria')),
                  DataColumn(label: Text('Azioni')),
                ],
                rows: mezziFiltrati.map((m) {
                  final danni = (m['descrizione_danni_carrozzeria'] ?? '').toString().trim().isNotEmpty;
                  return DataRow(
                    cells: <DataCell>[
                      DataCell(Text('${m['informazioni_cronologiche'] ?? '-'}')),
                      DataCell(Text('${m['targa'] ?? '-'}', style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text('${m['driver'] ?? '-'}')),
                      DataCell(Text('${m['km'] ?? '-'}')),
                      DataCell(Chip(
                        label: Text(danni ? 'Danni' : '${m['carrozzeria'] ?? 'OK'}'),
                        backgroundColor: danni ? Colors.orange.shade100 : Colors.green.shade100,
                      )),
                      DataCell(Row(
                        children: List.of({
                          TextButton(onPressed: () => apriScheda(m), child: const Text('Scheda')),
                          if (isSuperAdmin)
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
                              onPressed: () async {
                                await Supabase.instance.client.from('controllo_automezzo').delete().eq('id', m['id']);
                                caricaMezzi();
                              },
                            ),
                        }),
                      )),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        }),
      ),
    );
  }
}
class RegiaDomandeWeb extends StatefulWidget {
  const RegiaDomandeWeb({super.key});

  @override
  State<RegiaDomandeWeb> createState() => RegiaDomandeWebState();
}

class RegiaDomandeWebState extends State<RegiaDomandeWeb> {
  List<Map<String, dynamic>> domande = List.empty();
  bool loading = true;
  String moduloFiltro = 'CONTROLLO_ESERCENTE';

  @override
  void initState() {
    super.initState();
    carica();
  }

  Future<void> carica() async {
    setState(() => loading = true);
    final res = await Supabase.instance.client
        .from('config_domande_controllo')
        .select()
        .order('ordine', ascending: true);
    if (!mounted) return;
    setState(() {
      domande = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  Future<void> aggiornaCampo(dynamic id, Map<String, dynamic> campi) async {
    await Supabase.instance.client.from('config_domande_controllo').update(campi).eq('id', id);
    carica();
  }

  Future<void> aggiungiNuovaDomanda() async {
    final testoCtrl = TextEditingController();
    String mod = moduloFiltro;
    bool genNc = true;
    String riscCrit = 'NO';
    String dest = (mod == 'CONTROLLO_AUTOMEZZO' || mod == 'VERIFICA_FONDO_CASSA')
        ? 'DIRETTORE_FILIALE'
        : 'ESATTORE';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Aggiungi Nuova Domanda di Controllo'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.of({
              DropdownButtonFormField<String>(
                value: mod,
                decoration: const InputDecoration(labelText: 'Modulo', border: OutlineInputBorder()),
                items: const [
                  DropdownMenuItem(value: 'CONTROLLO_ESERCENTE', child: Text('Controllo Esercente')),
                  DropdownMenuItem(value: 'CONTROLLO_AWP', child: Text('Controllo AWP')),
                  DropdownMenuItem(value: 'CONTROLLO_AUTOMEZZO', child: Text('Controllo Automezzo')),
                ],
                onChanged: (v) => setD(() => mod = v ?? mod),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: testoCtrl,
                decoration: const InputDecoration(
                    labelText: 'Testo della nuova domanda', border: OutlineInputBorder()),
              ),
              const SizedBox(height: 10),
              SwitchListTile(
                title: const Text('Genera Non Conformità'),
                value: genNc,
                onChanged: (v) => setD(() => genNc = v),
              ),
              if (genNc) ...List.of({
                DropdownButtonFormField<String>(
                  value: riscCrit,
                  decoration: const InputDecoration(
                      labelText: 'Risposta che apre NC', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'NO', child: Text('Se risposta = NO')),
                    DropdownMenuItem(value: 'SI', child: Text('Se risposta = SI')),
                  ],
                  onChanged: (v) => setD(() => riscCrit = v ?? 'NO'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: dest,
                  decoration: const InputDecoration(
                      labelText: 'Destinatario NC', border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: 'ESATTORE', child: Text('Esattore del Locale')),
                    DropdownMenuItem(value: 'DIRETTORE_FILIALE', child: Text('Direttore di Filiale')),
                  ],
                  onChanged: (v) => setD(() => dest = v ?? 'ESATTORE'),
                ),
              }),
            }),
          ),
          actions: List.of({
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('SALVA DOMANDA')),
          }),
        ),
      ),
    );

    if (ok != true || testoCtrl.text.trim().isEmpty) return;
    final slug = 'extra_${DateTime.now().millisecondsSinceEpoch}';
    await Supabase.instance.client.from('config_domande_controllo').insert({
      'modulo': mod,
      'codice_campo': slug,
      'testo_domanda': testoCtrl.text.trim(),
      'ordine': 99,
      'attiva': true,
      'domanda_extra': true,
      'genera_nc': genNc,
      'risposta_critica': riscCrit,
      'ruolo_destinatario': dest,
    });
    carica();
  }
  @override
  Widget build(BuildContext context) {
    final filtrate = domande.where((d) => '${d['modulo']}' == moduloFiltro).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: List.of({
        Row(
          children: List.of({
            const Icon(Icons.tune, color: Colors.indigo, size: 28),
            const SizedBox(width: 10),
            const Text('Regia Domande & Regole Non Conformità',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Spacer(),
            FilledButton.icon(
              onPressed: aggiungiNuovaDomanda,
              icon: const Icon(Icons.add),
              label: const Text('Nuova Domanda'),
            ),
          }),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: List.of({
            ChoiceChip(
              label: const Text('Controllo Esercente'),
              selected: moduloFiltro == 'CONTROLLO_ESERCENTE',
              onSelected: (_) => setState(() => moduloFiltro = 'CONTROLLO_ESERCENTE'),
            ),
            ChoiceChip(
              label: const Text('Controllo AWP'),
              selected: moduloFiltro == 'CONTROLLO_AWP',
              onSelected: (_) => setState(() => moduloFiltro = 'CONTROLLO_AWP'),
            ),
            ChoiceChip(
              label: const Text('Controllo Automezzo'),
              selected: moduloFiltro == 'CONTROLLO_AUTOMEZZO',
              onSelected: (_) => setState(() => moduloFiltro = 'CONTROLLO_AUTOMEZZO'),
            ),
            ChoiceChip(
              label: const Text('Verifica Fondo Cassa'),
              selected: moduloFiltro == 'VERIFICA_FONDO_CASSA',
              onSelected: (_) => setState(() => moduloFiltro = 'VERIFICA_FONDO_CASSA'),
            ),
          }),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : ListView.builder(
                  itemCount: filtrate.length,
                  itemBuilder: (_, i) {
                    final d = filtrate[i];
                    final genNc = d['genera_nc'] == true;
                    return Card(
                      margin: const EdgeInsets.only(bottom: 6),
                      child: ListTile(
                        title: Text('${d['testo_domanda']}',
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(genNc
                            ? 'Apre NC se risposta = ${d['risposta_critica']} • Destinatario: ${d['ruolo_destinatario']}'
                            : 'Solo informativa (non apre Non Conformità)'),
                        trailing: Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: List.of({
                            if (genNc)
                              DropdownButton<String>(
                                value: '${d['ruolo_destinatario'] ?? 'ESATTORE'}',
                                items: const [
                                  DropdownMenuItem(value: 'ESATTORE', child: Text('Esattore')),
                                  DropdownMenuItem(
                                      value: 'DIRETTORE_FILIALE', child: Text('Dir. Filiale')),
                                ],
                                onChanged: (v) =>
                                    aggiornaCampo(d['id'], {'ruolo_destinatario': v}),
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: List.of({
                                const Text('Genera NC: '),
                                Switch(
                                  value: genNc,
                                  onChanged: (v) => aggiornaCampo(d['id'], {'genera_nc': v}),
                                ),
                              }),
                            ),
                          }),
                        ),
                      ),
                    );
                  },
                ),
        ),
      }),
    );
  }
}
