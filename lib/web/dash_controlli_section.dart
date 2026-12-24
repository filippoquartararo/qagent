import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashControlliSection extends StatefulWidget {
  const DashControlliSection({super.key});

  @override
  State<DashControlliSection> createState() => DashControlliSectionState();
}

class DashControlliSectionState extends State<DashControlliSection> {
  bool loading = true;

  int esCorr = 0;
  int esPrec = 0;
  int awpCorr = 0;
  int awpPrec = 0;
  int intCorr = 0;
  int intPrec = 0;
  int fcCorr = 0;
  int fcPrec = 0;

  int ncTotCorr = 0;
  int ncTotPrec = 0;
  int ncChiuseCorr = 0;
  int ncChiusePrec = 0;
  int ncAperteCorr = 0;
  int ncApertePrec = 0;

  @override
  void initState() {
    super.initState();
    caricaControlli();
  }

  Future<List<Map<String, dynamic>>> leggiPrimaTabellaValida(
    List<String> nomiTabella,
  ) async {
    final db = Supabase.instance.client;
    for (final nome in nomiTabella) {
      try {
        final res = await db.from(nome).select();
        return List<Map<String, dynamic>>.from(res);
      } catch (_) {}
    }
    return [];
  }

  int? estraiAnno(Map<String, dynamic> riga) {
    const chiaviData = [
      'data_controllo',
      'data_intervista',
      'data_verifica',
      'data',
      'informazioni_cronologiche',
      'created_at',
      'updated_at',
    ];
    for (final k in chiaviData) {
      final raw = '${riga[k] ?? ''}'.trim();
      if (raw.isEmpty) continue;
      final iso = DateTime.tryParse(raw);
      if (iso != null) return iso.year;
      final matchAnno = RegExp(r'\b(20\d{2})\b').firstMatch(raw);
      if (matchAnno != null) {
        return int.tryParse(matchAnno.group(1)!);
      }
    }
    return null;
  }

  ({int corr, int prec}) contaPerAnno(
    List<Map<String, dynamic>> righe,
    int annoCorr,
    int annoPrec,
  ) {
    int c = 0;
    int p = 0;
    for (final r in righe) {
      final anno = estraiAnno(r);
      if (anno == annoCorr || anno == null) {
        c++;
      } else if (anno == annoPrec) {
        p++;
      }
    }
    return (corr: c, prec: p);
  }

  bool isNcChiusa(Map<String, dynamic> r) {
    final stato = '${r['stato'] ?? r['stato_nc'] ?? r['esito'] ?? ''}'
        .trim()
        .toLowerCase();
    if (r['chiusa'] == true || r['risolta'] == true) return true;
    return stato.contains('chius') ||
        stato.contains('risolt') ||
        stato.contains('completat');
  }

  Future<void> caricaControlli() async {
    setState(() => loading = true);
    final annoCorr = DateTime.now().year;
    final annoPrec = annoCorr - 1;

    final righeEs = await leggiPrimaTabellaValida([
      'controllo_esercente',
      'controlli_esercente',
    ]);
    final righeAwp = await leggiPrimaTabellaValida([
      'controllo_awp',
      'controlli_awp',
    ]);
    final righeInt = await leggiPrimaTabellaValida([
      'intervista_soddisfazione',
      'interviste_dr15',
      'intervista_dr15',
      'interviste_clienti',
      'intervista_clienti',
      'controllo_dr15',
      'questionario_dr15',
      'dr15',
    ]);
    final righeFc = await leggiPrimaTabellaValida([
      'verifica_fondo_cassa',
      'fondo_cassa',
      'controllo_fondo_cassa',
      'verifiche_fondo_cassa',
    ]);
    final righeNc = await leggiPrimaTabellaValida([
      'non_conformita',
      'nc',
      'registro_nc',
      'segnalazioni_nc',
    ]);

    final cEs = contaPerAnno(righeEs, annoCorr, annoPrec);
    final cAwp = contaPerAnno(righeAwp, annoCorr, annoPrec);
    final cInt = contaPerAnno(righeInt, annoCorr, annoPrec);
    final cFc = contaPerAnno(righeFc, annoCorr, annoPrec);

    int totC = 0;
    int totP = 0;
    int chiuseC = 0;
    int chiuseP = 0;
    int aperteC = 0;
    int aperteP = 0;

    for (final nc in righeNc) {
      final anno = estraiAnno(nc);
      final chiusa = isNcChiusa(nc);
      if (anno == annoCorr || anno == null) {
        totC++;
        if (chiusa) {
          chiuseC++;
        } else {
          aperteC++;
        }
      } else if (anno == annoPrec) {
        totP++;
        if (chiusa) {
          chiuseP++;
        } else {
          aperteP++;
        }
      }
    }

    if (!mounted) return;
    setState(() {
      esCorr = cEs.corr;
      esPrec = cEs.prec;
      awpCorr = cAwp.corr;
      awpPrec = cAwp.prec;
      intCorr = cInt.corr;
      intPrec = cInt.prec;
      fcCorr = cFc.corr;
      fcPrec = cFc.prec;
      ncTotCorr = totC;
      ncTotPrec = totP;
      ncChiuseCorr = chiuseC;
      ncChiusePrec = chiuseP;
      ncAperteCorr = aperteC;
      ncApertePrec = aperteP;
      loading = false;
    });
  }

  Widget cardConfronto(
    String titolo,
    int valCorr,
    int valPrec,
    int annoCorr,
    int annoPrec,
    IconData icona,
    Color colore,
  ) {
    return SizedBox(
      width: 270,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: colore.withOpacity(0.15),
                child: Icon(icona, color: colore),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titolo,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '$annoCorr: $valCorr',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: colore,
                          ),
                        ),
                        Text(
                          '$annoPrec: $valPrec',
                          style: const TextStyle(
                            fontSize: 13,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final annoCorr = DateTime.now().year;
    final annoPrec = annoCorr - 1;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: true,
        leading: const Icon(Icons.fact_check, color: Colors.indigo),
        title: const Text(
          'Dashboard Controlli Operativi',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LinearProgressIndicator(),
            )
          else ...[
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                cardConfronto(
                  'Controlli Esercente',
                  esCorr,
                  esPrec,
                  annoCorr,
                  annoPrec,
                  Icons.storefront,
                  Colors.blue,
                ),
                cardConfronto(
                  'AWP Controllate',
                  awpCorr,
                  awpPrec,
                  annoCorr,
                  annoPrec,
                  Icons.casino,
                  Colors.purple,
                ),
                cardConfronto(
                  'Interviste Clienti',
                  intCorr,
                  intPrec,
                  annoCorr,
                  annoPrec,
                  Icons.star_rate,
                  Colors.orange.shade800,
                ),
                cardConfronto(
                  'Fondi Cassa Controllati',
                  fcCorr,
                  fcPrec,
                  annoCorr,
                  annoPrec,
                  Icons.euro,
                  Colors.green.shade700,
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Non Conformità (NC)',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.indigo,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                cardConfronto(
                  'NC Rilevate',
                  ncTotCorr,
                  ncTotPrec,
                  annoCorr,
                  annoPrec,
                  Icons.report_problem,
                  Colors.indigo,
                ),
                cardConfronto(
                  'NC Chiuse',
                  ncChiuseCorr,
                  ncChiusePrec,
                  annoCorr,
                  annoPrec,
                  Icons.task_alt,
                  Colors.green.shade700,
                ),
                cardConfronto(
                  'NC Aperte',
                  ncAperteCorr,
                  ncApertePrec,
                  annoCorr,
                  annoPrec,
                  Icons.pending_actions,
                  Colors.red,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
