import 'web_vista_controlli_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';
import 'foto_zoom_dialog.dart';
import 'web_dashboard_widgets.dart';
import 'web_permessi_page.dart';
import 'web_sezioni_extra.dart';
import 'web_controlli_nc_page.dart';
import 'web_parco_mezzi_page.dart';
import 'web_dr31_archivio_page.dart';
import 'web_documenti_page.dart';
import 'web_anagrafica_clienti_page.dart';
import 'web_anagrafica_fornitori_page.dart';
import 'web_maturato_upload_page.dart';

class WebPortalPage extends StatefulWidget {
  final Map<String, dynamic> profiloUtente;
  const WebPortalPage({super.key, required this.profiloUtente});

  @override
  State<WebPortalPage> createState() => WebPortalPageState();
}

class WebPortalPageState extends State<WebPortalPage> {
  String sezione = 'dashboard';
  bool menuAperto = true;
  List<Map<String, dynamic>> mezzi = List<Map<String, dynamic>>.empty();
  String filtroRicerca = '';
  bool loading = false;

  bool get isSuperAdmin => widget.profiloUtente['is_super_admin'] == true;
  bool get puoMaturato =>
      isSuperAdmin ||
      widget.profiloUtente['puo_vedere_maturato'] == true ||
      widget.profiloUtente['puo_caricare_maturato'] == true;

  String livello(String col) =>
      isSuperAdmin ? 'scrittura' : (widget.profiloUtente[col] ?? 'nessuno').toString();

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
    if (!mounted) return;
    setState(() {
      mezzi = List<Map<String, dynamic>>.from(res);
      loading = false;
    });
  }

  List<Map<String, dynamic>> get mezziFiltrati {
    if (filtroRicerca.trim().isEmpty) return mezzi;
    final q = filtroRicerca.toLowerCase();
    return mezzi.where((Map<String, dynamic> m) {
      final targa = (m['targa'] ?? '').toString().toLowerCase();
      final driver = (m['driver'] ?? '').toString().toLowerCase();
      return targa.contains(q) || driver.contains(q);
    }).toList();
  }

  void copiaCsv() {
    final buf = StringBuffer('ID;Data;Targa;Driver;Km;Cabina;Vano;Carrozzeria;Danni;Pneumatici\n');
    for (final m in mezziFiltrati) {
      buf.writeln(
          '${m['id']};${m['informazioni_cronologiche']};${m['targa']};${m['driver']};${m['km']};${m['stato_cabina']};${m['vano_carico']};${m['carrozzeria']};${m['descrizione_danni_carrozzeria']};${m['pneumatici']}');
    }
    Clipboard.setData(ClipboardData(text: buf.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Tabella copiata in CSV per Excel!'), backgroundColor: Colors.green),
    );
  }

  void apriScheda(Map<String, dynamic> m) {
    final righeFoto = (m['foto_urls'] ?? '')
        .toString()
        .split(RegExp(r'[,\n]'))
        .map((String r) => r.trim())
        .where((String r) => r.contains('http'))
        .toList();
    final firma = (m['firma_driver_url'] ?? '').toString();

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogCtx) => AlertDialog(
        title: Text('Verbale #${m['id']} • ${m['targa']} (${m['driver']})'),
        content: SizedBox(
          width: 680,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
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
                  children: righeFoto.map<Widget>((String r) {
                    final idx = r.indexOf('http');
                    final lbl = idx > 2 ? r.substring(0, idx - 2) : 'Foto';
                    return Column(
                      children: <Widget>[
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
                if (firma.startsWith('http')) ...<Widget>[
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
        actions: <Widget>[
          TextButton(onPressed: () => Navigator.pop(dialogCtx), child: const Text('CHIUDI'))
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
        livello('perm_automezzi') != 'nessuno';
    final puoScrivereParco = livello('perm_parco_mezzi') == 'scrittura';

    final puoEsercenti = livello('perm_controlli_locali') != 'nessuno';
    final puoAwp = livello('perm_controlli_locali') != 'nessuno';
    final puoDr15 = livello('perm_soddisfazione') != 'nessuno';
    final puoCassa = livello('perm_fondo_cassa') != 'nessuno';
    final puoNc = livello('perm_non_conformita') != 'nessuno';
    final puoCopertura = livello('perm_copertura_2026') != 'nessuno';
    final puoRegia = livello('perm_regia_domande') != 'nessuno';

    final puoVedereControlli =
        puoEsercenti || puoAwp || puoDr15 || puoCassa || puoNc || puoCopertura || puoRegia;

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
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final navigator = Navigator.of(context);
              await Supabase.instance.client.auth.signOut();
              if (!mounted) return;
              navigator.pushReplacement(
                  MaterialPageRoute<void>(builder: (BuildContext ctx) => const LoginUnicoPage()));
            },
          )
        ],
      ),
      body: Row(
        children: <Widget>[
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: menuAperto ? 255 : 64,
            color: Colors.grey.shade100,
            child: ListView(
              children: <Widget>[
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
                          children: <Widget>[
                            if (livello('perm_parco_mezzi') != 'nessuno') ...<Widget>[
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
icona: Icons.calculate,
titolo: 'Costi & Budget',
codice: 'mezzi_budget',
isSottoVoce: true),
],
if (livello('perm_automezzi') != 'nessuno')
voceMenu(
icona: Icons.fact_check_outlined,
titolo: 'Verbali Controllo App',
codice: 'mezzi_verbali',
isSottoVoce: true),
],
)
: voceMenu(
icona: Icons.local_shipping,
titolo: 'Automezzi',
codice: 'mezzi_anagrafica',
coloreIcona: const Color(0xFF075E54),
),
if (puoVedereControlli)
menuAperto
? ExpansionTile(
leading: const Icon(Icons.checklist_rtl, color: Colors.indigo),
title: const Text('Controlli',
style: TextStyle(fontWeight: FontWeight.w600)),
initiallyExpanded: sezione.startsWith('controlli_'),
children: [
if (puoEsercenti)
voceMenu(
icona: Icons.storefront,
titolo: 'Controlli Esercenti',
codice: 'controlli_esercenti',
isSottoVoce: true),
if (puoAwp)
voceMenu(
icona: Icons.casino,
titolo: 'Controlli AWP',
codice: 'controlli_awp',
isSottoVoce: true),
if (puoDr15)
voceMenu(
icona: Icons.star_rate,
titolo: 'Interviste DR 15',
codice: 'controlli_dr15',
isSottoVoce: true),
if (puoCassa)
voceMenu(
icona: Icons.euro,
titolo: 'Verifica Fondo Cassa',
codice: 'controlli_cassa',
isSottoVoce: true),
if (puoNc)
voceMenu(
icona: Icons.report_problem,
titolo: 'Non Conformità',
codice: 'controlli_nc',
coloreIcona: Colors.red,
isSottoVoce: true),
if (puoCopertura)
voceMenu(
icona: Icons.fact_check,
titolo: 'Copertura Controlli 2026',
codice: 'controlli_copertura',
coloreIcona: Colors.indigo,
isSottoVoce: true),
if (puoRegia)
voceMenu(
icona: Icons.tune,
titolo: 'Regia Domande & NC',
codice: 'controlli_regia',
coloreIcona: Colors.teal,
isSottoVoce: true),
if (isSuperAdmin || livello('perm_copertura_2026') != 'nessuno')
  voceMenu(
    icona: Icons.table_view,
    titolo: 'Vista Controlli',
    codice: 'vista_controlli',
    isSottoVoce: true,
  ),

],
)
: voceMenu(
icona: Icons.checklist_rtl,
titolo: 'Controlli',
codice: 'controlli_esercenti',
coloreIcona: Colors.indigo,
),
if (puoMaturato) ...[
if (!isSuperAdmin) const Divider(),
voceMenu(
icona: Icons.payments,
titolo: 'Maturato',
codice: 'maturato_upload',
coloreIcona: Colors.green,
),
],

if (isSuperAdmin) ...[
  const Divider(),
  voceMenu(
    icona: Icons.contacts,
    titolo: 'Anagrafiche',
    codice: 'anag_clienti',
    coloreIcona: Colors.teal,
  ),

voceMenu(
icona: Icons.storefront,
titolo: 'Clienti',
codice: 'anag_clienti',
isSottoVoce: true),
voceMenu(
icona: Icons.build_outlined,
titolo: 'Fornitori',
codice: 'anag_fornitori',
isSottoVoce: true),
if (livello('perm_documenti') != 'nessuno')
voceMenu(
icona: Icons.picture_as_pdf,
titolo: 'Documenti & Mansionari',
codice: 'documenti',
coloreIcona: Colors.redAccent),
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
: sezione == 'controlli_nc'
? Padding(
padding: const EdgeInsets.all(20),
child: GestioneNonConformitaWeb(
nomeAdmin: '${widget.profiloUtente['nome_completo'] ?? 'Admin'}'),
)
: sezione == 'controlli_copertura'
? const Padding(
padding: EdgeInsets.all(20),
child: CoperturaControlli2026Web(),
)
: sezione == 'controlli_regia'
? const Padding(
padding: EdgeInsets.all(20),
child: RegiaDomandeWeb(),
)
:sezione == 'vista_controlli'
    ? WebVistaControlliPage(isSuperAdmin: isSuperAdmin)
: sezione == 'anag_clienti'
? const WebAnagraficaClientiPage()
: sezione == 'anag_fornitori'
? const WebAnagraficaFornitoriPage()
: sezione == 'maturato_upload' && puoMaturato
? const WebMaturatoUploadPage()
: sezione == 'documenti'
? const WebDocumentiPage()
: sezione == 'mezzi_dr31'
? const WebDr31ArchivioPage()
: sezione == 'mezzi_verbali'
? buildTabellaAutomezzi()
: sezione.startsWith('mezzi_')
? ParcoAutomezziPage(
key: ValueKey(sezione),
sottoSezione:
sezione.replaceFirst('mezzi_', ''),
puoScrivere: puoScrivereParco,
isSuperAdmin: isSuperAdmin,
)
: sezione == 'controlli_esercenti'
? SezioneGenericaWeb(
titolo: 'Controlli Esercenti',
tabella: 'controllo_esercente',
colonne: const [
'id',
'created_at',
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
puoScrivere:
livello('perm_controlli_locali') ==
'scrittura',
)
: sezione == 'controlli_awp'
? SezioneGenericaWeb(
titolo: 'Controlli AWP',
tabella: 'controllo_awp',
colonne: const [
'id',
'created_at',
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
: sezione == 'controlli_dr15'
? SezioneGenericaWeb(
titolo:
'Interviste Soddisfazione DR 15',
tabella:
'intervista_soddisfazione',
colonne: const [
'id',
'created_at',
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
: sezione == 'controlli_cassa'
? SezioneGenericaWeb(
titolo:
'Verifiche Fondo Cassa',
tabella:
'verifica_fondo_cassa',
colonne: const [
'id',
'created_at',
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
isSuperAdmin:
isSuperAdmin,
puoScrivere:
livello('perm_fondo_cassa') ==
'scrittura',
)
: DashboardGraficiMezzi(
  mezzi: mezzi,
  vediMaturato: isSuperAdmin || livello('perm_dash_maturato') != 'nessuno',
  vediParco: isSuperAdmin || livello('perm_dash_parco_mezzi') != 'nessuno',
  vediControlli: isSuperAdmin || livello('perm_dash_controlli') != 'nessuno',
)
,
),
],
),
);
}
Widget buildTabellaAutomezzi() {
const List<double> larghezze = [125.0, 90.0, 145.0, 75.0, 110.0, 105.0];
const List<String> titoli = ['Data', 'Targa', 'Driver', 'Km', 'Carrozzeria', 'Azioni'];
final double larghezzaTotale = larghezze.fold<double>(0.0, (double a, double b) => a + b);

return Padding(
padding: const EdgeInsets.all(16),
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
onChanged: (String v) => setState(() => filtroRicerca = v),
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
const SizedBox(height: 12),
Expanded(
child: SingleChildScrollView(
scrollDirection: Axis.horizontal,
child: SizedBox(
width: larghezzaTotale,
child: Column(
children: [
Container(
color: Colors.indigo.shade50,
padding: const EdgeInsets.symmetric(vertical: 8),
child: Row(
children: List.generate(titoli.length, (int i) {
return SizedBox(
width: larghezze.elementAt(i),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
titoli.elementAt(i),
style: const TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
),
),
),
);
}),
),
),
const Divider(height: 1),
Expanded(
child: ListView.separated(
itemCount: mezziFiltrati.length,
separatorBuilder: (BuildContext context, int index) =>
const Divider(height: 1),
itemBuilder: (BuildContext context, int idx) {
final m = mezziFiltrati.elementAt(idx);
final danni = (m['descrizione_danni_carrozzeria'] ?? '')
.toString()
.trim()
.isNotEmpty;
String dataFormattata = '${m['informazioni_cronologiche'] ?? '-'}';
final parsed = DateTime.tryParse(dataFormattata);
if (parsed != null) {
final loc = parsed.toLocal();
dataFormattata =
'${loc.day.toString().padLeft(2, '0')}/${loc.month.toString().padLeft(2, '0')}/${loc.year} ${loc.hour.toString().padLeft(2, '0')}.${loc.minute.toString().padLeft(2, '0')}';
}
return Padding(
padding: const EdgeInsets.symmetric(vertical: 4),
child: Row(
children: [
SizedBox(
width: larghezze.elementAt(0),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(dataFormattata, style: const TextStyle(fontSize: 12)),
),
),
SizedBox(
width: larghezze.elementAt(1),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
'${m['targa'] ?? '-'}',
style: const TextStyle(
fontSize: 12,
fontWeight: FontWeight.bold,
),
),
),
),
SizedBox(
width: larghezze.elementAt(2),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
'${m['driver'] ?? '-'}',
style: const TextStyle(fontSize: 12),
),
),
),
SizedBox(
width: larghezze.elementAt(3),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Text(
'${m['km'] ?? '-'}',
style: const TextStyle(fontSize: 12),
),
),
),
SizedBox(
width: larghezze.elementAt(4),
child: Padding(
padding: const EdgeInsets.symmetric(horizontal: 6),
child: Container(
padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
decoration: BoxDecoration(
color: danni
? Colors.orange.shade100
: Colors.green.shade100,
borderRadius: BorderRadius.circular(10),
),
child: Text(
danni ? 'Danni' : '${m['carrozzeria'] ?? 'OK'}',
style: const TextStyle(fontSize: 11),
overflow: TextOverflow.ellipsis,
),
),
),
),
SizedBox(
width: larghezze.elementAt(5),
child: Row(
children: [
TextButton(
style: TextButton.styleFrom(
padding: const EdgeInsets.symmetric(horizontal: 6),
minimumSize: Size.zero,
tapTargetSize: MaterialTapTargetSize.shrinkWrap,
),
onPressed: () => apriScheda(m),
child: const Text('Scheda', style: TextStyle(fontSize: 12)),
),
if (isSuperAdmin)
IconButton(
padding: EdgeInsets.zero,
constraints: const BoxConstraints(),
icon: const Icon(Icons.delete, color: Colors.red, size: 18),
onPressed: () async {
await Supabase.instance.client
.from('controllo_automezzo')
.delete()
.eq('id', m['id']);
caricaMezzi();
},
),
],
),
),
],
),
);
},
),
),
],
),
),
),
),
],
),
);
}
}