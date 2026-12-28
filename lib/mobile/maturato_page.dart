import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

enum _TipoOrdinamentoMaturato { importoDecrescente, zonaEIndirizzo }

class MaturatoPage extends StatefulWidget {
  const MaturatoPage({super.key});

  @override
  State<MaturatoPage> createState() => _MaturatoPageState();
}

class _MaturatoPageState extends State<MaturatoPage> {
  final _supabase = Supabase.instance.client;

  bool _caricamento = true;
  String? _errore;
  List<Map<String, dynamic>> _locali = [];
  _TipoOrdinamentoMaturato _ordinamento =
      _TipoOrdinamentoMaturato.importoDecrescente;

  @override
  void initState() {
    super.initState();
    _caricaMaturato();
  }

  Future<void> _caricaMaturato() async {
    setState(() {
      _caricamento = true;
      _errore = null;
    });

    try {
      final email = _supabase.auth.currentUser?.email?.trim().toLowerCase() ?? '';
      if (email.isEmpty) {
        setState(() {
          _locali = [];
          _caricamento = false;
        });
        return;
      }

      final dati = await _supabase
          .from('maturato_locali')
          .select()
          .ilike('esattore_email', email);

      final lista = List<Map<String, dynamic>>.from(dati);
      _applicaOrdinamento(lista);

      setState(() {
        _locali = lista;
        _caricamento = false;
      });
    } catch (e) {
      setState(() {
        _errore = 'Errore nel caricamento del maturato: $e';
        _caricamento = false;
      });
    }
  }

  void _applicaOrdinamento(List<Map<String, dynamic>> lista) {
    if (_ordinamento == _TipoOrdinamentoMaturato.importoDecrescente) {
      lista.sort((a, b) {
        final va = ((a['maturato_effettivo'] as num?) ?? 0).toDouble();
        final vb = ((b['maturato_effettivo'] as num?) ?? 0).toDouble();
        return vb.compareTo(va);
      });
      return;
    }

    int confrontaTesto(dynamic a, dynamic b) {
      return (a ?? '')
          .toString()
          .trim()
          .toLowerCase()
          .compareTo((b ?? '').toString().trim().toLowerCase());
    }

    lista.sort((a, b) {
      final perZona = confrontaTesto(a['zona'], b['zona']);
      if (perZona != 0) return perZona;
      final perLocalita = confrontaTesto(a['localita'], b['localita']);
      if (perLocalita != 0) return perLocalita;
      return confrontaTesto(a['indirizzo'], b['indirizzo']);
    });
  }

  void _cambiaOrdinamento(_TipoOrdinamentoMaturato nuovo) {
    setState(() {
      _ordinamento = nuovo;
      _applicaOrdinamento(_locali);
    });
  }

  Future<void> _apriSuMaps(Map<String, dynamic> locale) async {
    final parti = [
      (locale['indirizzo'] ?? '').toString().trim(),
      (locale['localita'] ?? '').toString().trim(),
      (locale['provincia'] ?? '').toString().trim(),
    ].where((p) => p.isNotEmpty).join(', ');

    if (parti.isEmpty) return;

    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': parti,
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  String _formatEuro(num valore) {
    final negativo = valore < 0;
    final parti = valore.abs().toStringAsFixed(2).split('.');
    final intero = parti[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return '${negativo ? '-' : ''}€ $intero,${parti[1]}';
  }

  String _formatDataAggiornamento(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return '';
    String due(int n) => n.toString().padLeft(2, '0');
    return '${due(dt.day)}/${due(dt.month)}/${dt.year} ${due(dt.hour)}:${due(dt.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final totaleEffettivo = _locali.fold<double>(
      0,
      (somma, r) => somma + (((r['maturato_effettivo'] as num?) ?? 0).toDouble()),
    );
    final ultimoAggiornamento = _locali.isEmpty
        ? ''
        : _formatDataAggiornamento(_locali.first['caricato_il']?.toString());

    return Scaffold(
      appBar: AppBar(
        title: const Text('Maturato'),
        actions: [
          IconButton(
            onPressed: _caricaMaturato,
            icon: const Icon(Icons.refresh),
            tooltip: 'Aggiorna',
          ),
        ],
      ),
      body: _caricamento
          ? const Center(child: CircularProgressIndicator())
          : _errore != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(_errore!, textAlign: TextAlign.center),
                  ),
                )
              : Column(
                  children: [
                    Container(
                      width: double.infinity,
                      margin: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Totale Maturato Effettivo (${_locali.length} locali)',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.green.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _formatEuro(totaleEffettivo),
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.green.shade900,
                            ),
                          ),
                          if (ultimoAggiornamento.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Aggiornato al $ultimoAggiornamento',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.green.shade800,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('Maturato €')),
                              selected: _ordinamento ==
                                  _TipoOrdinamentoMaturato.importoDecrescente,
                              onSelected: (_) => _cambiaOrdinamento(
                                _TipoOrdinamentoMaturato.importoDecrescente,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ChoiceChip(
                              label: const Center(child: Text('Zona e indirizzo')),
                              selected: _ordinamento ==
                                  _TipoOrdinamentoMaturato.zonaEIndirizzo,
                              onSelected: (_) => _cambiaOrdinamento(
                                _TipoOrdinamentoMaturato.zonaEIndirizzo,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Expanded(
                      child: _locali.isEmpty
                          ? const Center(
                              child: Text(
                                'Nessun locale assegnato al tuo account.',
                              ),
                            )
                          : RefreshIndicator(
                              onRefresh: _caricaMaturato,
                              child: ListView.builder(
                                padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
                                itemCount: _locali.length,
                                itemBuilder: (context, index) {
                                  final r = _locali[index];
                                  final indirizzo =
                                      (r['indirizzo'] ?? '').toString().trim();
                                  final localita =
                                      (r['localita'] ?? '').toString().trim();
                                  final provincia =
                                      (r['provincia'] ?? '').toString().trim();
                                  final zona =
                                      (r['zona'] ?? '').toString().trim();
                                  final rigaLuogo = [
                                    if (zona.isNotEmpty) zona,
                                    if (localita.isNotEmpty) localita,
                                    if (provincia.isNotEmpty) '($provincia)',
                                  ].join(' · ');

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    child: ExpansionTile(
                                      tilePadding: const EdgeInsets.symmetric(
horizontal: 14,
vertical: 4,
),
title: Text(
(r['locale'] ?? '').toString(),
style: const TextStyle(
fontWeight: FontWeight.bold,
),
),
subtitle: Column(
crossAxisAlignment:
CrossAxisAlignment.start,
children: [
if (indirizzo.isNotEmpty)
Text(indirizzo),
if (rigaLuogo.isNotEmpty)
Text(
rigaLuogo,
style: TextStyle(
fontSize: 12,
color: Colors.grey.shade700,
),
),
],
),
trailing: Text(
_formatEuro(
(r['maturato_effettivo'] as num?) ?? 0,
),
style: const TextStyle(
fontWeight: FontWeight.bold,
fontSize: 15,
),
),
children: [
Padding(
padding: const EdgeInsets.fromLTRB(
14,
0,
14,
12,
),
child: Column(
crossAxisAlignment:
CrossAxisAlignment.start,
children: [
Text(
'Maturato lordo: ${_formatEuro((r['maturato'] as num?) ?? 0)}',
),
Text(
'Acconto: ${_formatEuro((r['acconto'] as num?) ?? 0)}',
),
Text(
'Ultimo incasso: ${(r['ultimo_incasso'] ?? '-').toString()}',
),
Text(
'Apparecchi: ${(r['num_apparecchi'] ?? 0).toString()}',
),
const SizedBox(height: 8),
Align(
alignment: Alignment.centerRight,
child: OutlinedButton.icon(
onPressed: () => _apriSuMaps(r),
icon: const Icon(Icons.map),
label: const Text('Apri in Maps'),
),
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
),
],
),
);
}
}