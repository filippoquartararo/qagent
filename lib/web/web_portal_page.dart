import 'package:flutter/material.dart';
import 'foto_zoom_dialog.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'web_dashboard_widgets.dart';
import 'web_login_page.dart';
import 'web_permessi_page.dart';
import 'web_sezioni_extra.dart';
import 'web_controlli_nc_page.dart';
import 'web_parco_mezzi_page.dart';

class WebPortalPage extends StatefulWidget {
  final Map<String, dynamic> profiloUtente;
  const WebPortalPage({super.key, required this.profiloUtente});

  @override
  State<WebPortalPage> createState() => WebPortalPageState();
}

class WebPortalPageState extends State<WebPortalPage> {
  String sezione = 'dashboard';
  bool menuAperto = true;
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
    final righeFoto =
       (m['foto_urls'] ?? '').toString().split(RegExp(r'[,\n]')).map((r) => r.trim()).where((r) => r.contains('http')).toList(); 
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
              children: [
                Text(
                    'Data: ${m['informazioni_cronologiche']} | Km: ${m['km']} | Gomme: ${m['pneumatici']}'),
                Text(
                    'Cabina: ${m['stato_cabina']} | Vano: ${m['vano_carico']} | Carrozzeria: ${m['carrozzeria']}'),
                Text(
                    'Libretto: ${m['libretto_e_assicurazione']} | Spie: ${m['spie_accese']} | GPS: ${m['funzionalita_gps']} | DR31: ${m['dr_31_presente']}'),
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
                      children: [
                        Text(lbl,
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                        InkWell(
                          onTap: () => apriFotoIngrandita(
                              context, r.substring(idx).trim(), '$lbl • ${m['targa']}'),
                          child: Tooltip(
                            message: 'Clicca per ingrandire',
                            child: Image.network(r.substring(idx).trim(),
                                width: 180, height: 130, fit: BoxFit.cover),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
                if (firma.startsWith('http')) ...[
                  const SizedBox(height: 12),
                  const Text('Firma Driver:', style: TextStyle(fontWeight: FontWeight.bold)),
                  InkWell(
                    onTap: () =>
                        apriFotoIngrandita(context, firma, 'Firma Driver • ${m['targa']}'),
                    child: Tooltip(
                      message: 'Clicca per ingrandire',
                      child: Image.network(firma, height: 90),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CHIUDI'))
        ],
      ),
    );
  }

  Widget voceMenu({
    required IconData icona,
    required String titolo,
    required String codice,
    Color? coloreIcona,
    bool isSottoVoce = false,
  }) {
    final selezionato = sezione == codice;
    if (!menuAperto) {
      return Tooltip(
        message: titolo,
        child: IconButton(
          icon: Icon(icona, color: selezionato ? Colors.indigo : coloreIcona),
          onPressed: () => setState(() => sezione = codice),
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.only(left: isSottoVoce ? 32 : 16, right: 12),
      dense: isSottoVoce,
      leading: Icon(icona, color: coloreIcona, size: isSottoVoce ? 20 : 24),
      title: Text(titolo, style: TextStyle(fontSize: isSottoVoce ? 13 : 14)),
      selected: selezionato,
      onTap: () => setState(() => sezione = codice),
    );
  }
  @override
  Widget build(BuildContext context) {
    final puoVedereMezzi = livello('perm_parco_mezzi') != 'nessuno' ||
        livello('perm_automezzi') != 'nessuno' ||
        isSuperAdmin;
    final puoScrivereParco = livello('perm_parco_mezzi') == 'scrittura' || isSuperAdmin;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: menuAperto ? 'Comprimi menu' : 'Espandi menu',
          icon: const Icon(Icons.menu),
          onPressed: () => setState(() => menuAperto = !menuAperto),
        ),
        title: Text('QAgent Web • ${widget.profiloUtente['nome_completo']}'),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (!mounted) return;
              Navigator.pushReplacement(
                  context, MaterialPageRoute(builder: (_) => const WebLoginPage()));
            },
          )
        ],
      ),
      body: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: menuAperto ? 245 : 64,
            color: Colors.grey.shade100,
            child: ListView(
              children: [
                if (livello('perm_dashboard') != 'nessuno')
                  voceMenu(
                      icona: Icons.analytics, titolo: 'Dashboard & Grafici', codice: 'dashboard'),
                if (puoVedereMezzi)
                  menuAperto
                      ? ExpansionTile(
                          leading: const Icon(Icons.local_shipping, color: Color(0xFF075E54)),
                          title: const Text('Automezzi',
                              style: TextStyle(fontWeight: FontWeight.w600)),
                          initiallyExpanded: sezione.startsWith('mezzi_'),
                          children: [
                            voceMenu(
                                icona: Icons.directions_car,
                                titolo: 'Anagrafica Automezzi',
                                codice: 'mezzi_anagrafica',
                                isSottoVoce: true),
                            voceMenu(
                                icona: Icons.history,
                                titolo: 'Assegnazioni & Storico',
                                codice: 'mezzi_assegnazioni',
                                isSottoVoce: true),
                            voceMenu(
                                icona: Icons.speed,
                                titolo: 'Rilevazioni Km & Consumi',
                                codice: 'mezzi_km',
                                isSottoVoce: true),
                            voceMenu(
                                icona: Icons.build,
                                titolo: 'Manutenzioni & Fatture',
                                codice: 'mezzi_manutenzioni',
                                isSottoVoce: true),
                            voceMenu(
                                icona: Icons.fact_check_outlined,
                                titolo: 'Verbali Controllo App',
                                codice: 'mezzi_verbali',
                                isSottoVoce: true),
                            voceMenu(
                                icona: Icons.calculate,
                                titolo: 'Costi & Budget',
                                codice: 'mezzi_budget',
                                isSottoVoce: true),
                          ],
                        )
                      : voceMenu(
                          icona: Icons.local_shipping,
                          titolo: 'Automezzi',
                          codice: 'mezzi_anagrafica',
                          coloreIcona: const Color(0xFF075E54),
                        ),
                if (livello('perm_controlli_locali') != 'nessuno') ...[
                  voceMenu(
                      icona: Icons.storefront,
                      titolo: 'Controlli Esercenti',
                      codice: 'esercenti'),
                  voceMenu(icona: Icons.casino, titolo: 'Controlli AWP', codice: 'awp'),
                ],
                if (livello('perm_soddisfazione') != 'nessuno')
                  voceMenu(icona: Icons.star_rate, titolo: 'Interviste DR 15', codice: 'dr15'),
                if (livello('perm_fondo_cassa') != 'nessuno')
                  voceMenu(icona: Icons.euro, titolo: 'Verifica Fondo Cassa', codice: 'cassa'),
                voceMenu(
                    icona: Icons.report_problem,
                    titolo: 'Non Conformità',
                    codice: 'non_conformita',
                    coloreIcona: Colors.red),
                voceMenu(
                    icona: Icons.fact_check,
                    titolo: 'Copertura Controlli 2026',
                    codice: 'copertura_2026',
                    coloreIcona: Colors.indigo),
                if (isSuperAdmin) ...[
                  const Divider(),
                  voceMenu(
                      icona: Icons.tune,
                      titolo: 'Regia Domande & NC',
                      codice: 'regia_domande',
                      coloreIcona: Colors.teal),
                  voceMenu(
                      icona: Icons.admin_panel_settings,
                      titolo: 'Gestione Permessi',
                      codice: 'permessi',
                      coloreIcona: Colors.indigo),
                ],
              ],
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
                                : sezione == 'mezzi_verbali'
                                    ? buildTabellaAutomezzi()
                                    : sezione.startsWith('mezzi_')
                                        ? ParcoAutomezziPage(
                                            key: ValueKey(sezione),
                                            sottoSezione: sezione.replaceFirst('mezzi_', ''),
                                            puoScrivere: puoScrivereParco,
                                            isSuperAdmin: isSuperAdmin,
                                          )
                                        : sezione == 'esercenti'
                                            ? SezioneGenericaWeb(
                                                titolo: 'Controlli Esercenti',
                                                tabella: 'controllo_esercente',
                                                colonne: const [
                                                  'id',
                                                  'data_controllo',
                                                  'operatore',
                                                  'filiale',
                                                  'codice_cliente',
                                                  'ragione_sociale',
                                                  'ludopatia_esposta',
                                                  'divieto_minori',
                                                  'tabella_giochi_proibiti',
                                                  'licenza_tulps',
                                                  'area_gioco_dedicata',
                                                  'pc_raccolta_scommesse',
                                                  'corrispondenza_cash_awp',
                                                  'altro_gestore_presente',
                                                  'posizionamento_pda_cavi',
                                                  'scadenza',
                                                  'note'
                                                ],
                                                isSuperAdmin: isSuperAdmin,
                                                puoScrivere: livello('perm_controlli_locali') ==
                                                    'scrittura',
                                              )
                                            : sezione == 'awp'
                                                ? SezioneGenericaWeb(
                                                    titolo: 'Controlli AWP',
                                                    tabella: 'controllo_awp',
                                                    colonne: const [
                                                      'id',
                                                      'data_controllo',
                                                      'operatore',
                                                      'filiale',
                                                      'esattore',
                                                      'codice_cliente',
                                                      'nome_locale',
                                                      'matricola_awp',
                                                      'carica_fisica_cash',
                                                      'scheda_ancorata_mobile',
                                                      'ludopatia_presente_awp',
                                                      'pulsanti_esternamente_integri',
                                                      'nulla_osta_esposto',
                                                      'etichetta_esterna_presente',
                                                      'sigilli_integri',
                                                      'scheda_esplicativa_presente',
                                                      'luci_testatina_funzionanti',
                                                      'luci_plancia_funzionanti',
                                                      'apparecchio_esternamente_pulito',
                                                      'apparecchio_internamente_pulito',
                                                      'cambiamonete_ancorato',
                                                      'batteria_gruppo_continuita',
                                                      'qrcode',
                                                      'scadenza',
                                                      'note'
                                                    ],
                                                    isSuperAdmin: isSuperAdmin,
                                                    puoScrivere:
                                                        livello('perm_controlli_locali') ==
                                                            'scrittura',
                                                  )
                                                : sezione == 'dr15'
                                                    ? SezioneGenericaWeb(
                                                        titolo: 'Interviste Soddisfazione DR 15',
                                                        tabella: 'intervista_soddisfazione',
                                                        colonne: const [
                                                          'id',
                                                          'operatore',
                                                          'codice_cliente',
                                                          'nome_locale',
                                                          'nome_esattore',
                                                          'tempi_risposta_guasti',
                                                          'tempi_risposta_ricarica_change',
                                                          'professionalita_esattore',
                                                          'cortesia_dialogo_esattore',
                                                          'nome_tecnico_installatore',
                                                          'professionalita_tecnico',
                                                          'cortesia_dialogo_tecnico',
                                                          'soddisfatto_awp',
                                                          'consiglierebbe_rgi',
                                                          'suggerimenti_note'
                                                        ],
                                                        isSuperAdmin: isSuperAdmin,
                                                        puoScrivere:
                                                            livello('perm_soddisfazione') ==
                                                                'scrittura',
                                                      )
                                                    : sezione == 'cassa'
                                                        ? SezioneGenericaWeb(
                                                            titolo: 'Verifiche Fondo Cassa',
                                                            tabella: 'verifica_fondo_cassa',
                                                            colonne: const [
                                                              'id',
                                                              'operatore',
                                                              'filiale',
                                                              'nome_esattore_cassiere',
                                                              'importo_fondo_cassa_athena',
                                                              'importo_fondo_cassa_contato',
                                                              'scarti_athena',
                                                              'non_presenti_athena',
                                                              'totale_rilevato',
                                                              'differenza',
                                                              'ricevi_report_change',
                                                              'ricevi_report_maturato',
                                                              'note'
                                                            ],
                                                            isSuperAdmin: isSuperAdmin,
                                                            puoScrivere:
livello('perm_fondo_cassa') ==
'scrittura',
)
: DashboardGraficiMezzi(mezzi: mezzi),
),
],
),
);
}
Widget buildTabellaAutomezzi() {
return Padding(
padding: const EdgeInsets.all(20),
child: Column(
crossAxisAlignment: CrossAxisAlignment.stretch,
children: [
Row(
children: [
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
],
),
const SizedBox(height: 16),
Expanded(
child: SingleChildScrollView(
child: DataTable(
headingRowColor: WidgetStateProperty.all(Colors.indigo.shade50),
columns: const [
DataColumn(label: Text('Data')),
DataColumn(label: Text('Targa')),
DataColumn(label: Text('Driver')),
DataColumn(label: Text('Km')),
DataColumn(label: Text('Carrozzeria')),
DataColumn(label: Text('Azioni')),
],
rows: mezziFiltrati.map((m) {
final danni =
(m['descrizione_danni_carrozzeria'] ?? '').toString().trim().isNotEmpty;
String dataFormattata = '${m['informazioni_cronologiche'] ?? '-'}';
final parsed = DateTime.tryParse(dataFormattata);
if (parsed != null) {
final loc = parsed.toLocal();
dataFormattata =
'${loc.day.toString().padLeft(2, '0')}/${loc.month.toString().padLeft(2, '0')}/${loc.year} ${loc.hour.toString().padLeft(2, '0')}.${loc.minute.toString().padLeft(2, '0')}.${loc.second.toString().padLeft(2, '0')}';
}
return DataRow(
cells: [
DataCell(Text(dataFormattata)),
DataCell(Text('${m['targa'] ?? '-'}',
style: const TextStyle(fontWeight: FontWeight.bold))),
DataCell(Text('${m['driver'] ?? '-'}')),
DataCell(Text('${m['km'] ?? '-'}')),
DataCell(Chip(
label: Text(danni ? 'Danni' : '${m['carrozzeria'] ?? 'OK'}'),
backgroundColor: danni ? Colors.orange.shade100 : Colors.green.shade100,
)),
DataCell(Row(
children: [
TextButton(onPressed: () => apriScheda(m), child: const Text('Scheda')),
if (isSuperAdmin)
IconButton(
icon: const Icon(Icons.delete, color: Colors.red, size: 20),
onPressed: () async {
await Supabase.instance.client
.from('controllo_automezzo')
.delete()
.eq('id', m['id']);
caricaMezzi();
},
),
],
)),
],
);
}).toList(),
),
),
),
],
),
);
}
}