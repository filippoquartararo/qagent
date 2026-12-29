import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DashMaturatoSection extends StatefulWidget {
  const DashMaturatoSection({super.key});

  @override
  State<DashMaturatoSection> createState() => _DashMaturatoSectionState();
}

class _DashMaturatoSectionState extends State<DashMaturatoSection> {
  bool _caricamento = true;
  double _totaleMaturato = 0;
  int _totaleMacchine = 0;
  int _numeroLocali = 0;
  List<MapEntry<String, double>> _topLocali = [];
  List<MapEntry<String, double>> _topEsattori = [];

  @override
  void initState() {
    super.initState();
    _caricaDati();
  }

  double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse('${v ?? 0}'.replaceAll(',', '.')) ?? 0;
  }

  int _intero(dynamic v) {
    if (v is num) return v.toInt();
    return int.tryParse('${v ?? 0}') ?? 0;
  }

  String _euro(double valore) {
    final neg = valore < 0;
    final parti = valore.abs().toStringAsFixed(2).split('.');
    final intStr = parti[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (Match _) => '.',
    );
    return '${neg ? '-' : ''}€ $intStr,${parti[1]}';
  }

  Future<void> _caricaDati() async {
    setState(() => _caricamento = true);
    try {
      final sb = Supabase.instance.client;
      final List<Map<String, dynamic>> righe = [];
      for (int off = 0; ; off += 1000) {
        final blocco = List<Map<String, dynamic>>.from(
          await sb
              .from('maturato_locali')
              .select('codice, locale, maturato_effettivo, num_apparecchi, esattore, esattore_rif')
              .range(off, off + 999),
        );
        righe.addAll(blocco);
        if (blocco.length < 1000) break;
      }

      double totMat = 0;
      int totMac = 0;
      final Map<String, double> perLocale = {};
      final Map<String, double> perEsattore = {};

      for (final r in righe) {
        final mat = _num(r['maturato_effettivo']);
        totMat += mat;
        totMac += _intero(r['num_apparecchi']);

        final nomeLoc = '${r['locale'] ?? ''}'.trim();
        final codLoc = '${r['codice'] ?? ''}'.trim();
        final chiaveLoc = nomeLoc.isNotEmpty
            ? (codLoc.isNotEmpty ? '$nomeLoc ($codLoc)' : nomeLoc)
            : (codLoc.isNotEmpty ? codLoc : 'Locale n.d.');
        perLocale[chiaveLoc] = (perLocale[chiaveLoc] ?? 0) + mat;

        final esa = '${r['esattore'] ?? ''}'.trim();
        final esaRif = '${r['esattore_rif'] ?? ''}'.trim();
        final chiaveEsa = esa.isNotEmpty
            ? esa
            : (esaRif.isNotEmpty ? esaRif : 'Non assegnato');
        perEsattore[chiaveEsa] = (perEsattore[chiaveEsa] ?? 0) + mat;
      }

      final topL = perLocale.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      final topE = perEsattore.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));

      if (!mounted) return;
      setState(() {
        _totaleMaturato = totMat;
        _totaleMacchine = totMac;
        _numeroLocali = righe.length;
        _topLocali = topL.take(5).toList();
        _topEsattori = topE.take(5).toList();
        _caricamento = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _caricamento = false);
    }
  }
  Widget _riquadroKpi(String titolo, String valore, IconData icona, Color colore) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colore.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colore.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        Icon(icona, color: colore, size: 28),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titolo, style: const TextStyle(fontSize: 12, color: Colors.black54)),
            const SizedBox(height: 2),
            Text(valore, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: colore)),
          ]),
        ),
      ]),
    );
  }

  Widget _classificaTop5(String titolo, List<MapEntry<String, double>> voci, Color colore) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titolo, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        const Divider(height: 14),
        if (voci.isEmpty)
          const Text('Nessun dato disponibile.', style: TextStyle(fontSize: 12, color: Colors.black54))
        else
          for (int i = 0; i < voci.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Text('${i + 1}.', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colore)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    voci[i].key,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(width: 8),
                Text(_euro(voci[i].value), style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colore)),
              ]),
            ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.euro, color: Colors.teal, size: 24),
            const SizedBox(width: 8),
            const Text('Riepilogo Maturato', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const Spacer(),
            IconButton(onPressed: _caricaDati, icon: const Icon(Icons.refresh)),
          ]),
          const SizedBox(height: 12),
          if (_caricamento)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
          else ...[
            Wrap(spacing: 12, runSpacing: 12, children: [
              _riquadroKpi('Totale Maturato Effettivo', _euro(_totaleMaturato), Icons.payments, Colors.teal.shade700),
              _riquadroKpi('Totale Macchine', '$_totaleMacchine', Icons.casino, Colors.indigo.shade700),
              _riquadroKpi('Numero Locali', '$_numeroLocali', Icons.store, Colors.deepOrange.shade700),
            ]),
            const SizedBox(height: 16),
            Wrap(spacing: 16, runSpacing: 12, children: [
              _classificaTop5('Top 5 Locali per Maturato Effettivo', _topLocali, Colors.indigo.shade800),
              _classificaTop5('Top 5 Esattori per Maturato Effettivo', _topEsattori, Colors.teal.shade800),
            ]),
          ],
        ]),
      ),
    );
  }
}
