import 'package:flutter/material.dart';
import 'dash_controlli_section.dart';
import 'dash_maturato_section.dart';
import 'dash_parco_mezzi_section.dart';

class DashboardGraficiMezzi extends StatefulWidget {
  final List<Map<String, dynamic>> mezzi;
  final bool vediMaturato;
  final bool vediParco;
  final bool vediControlli;

  const DashboardGraficiMezzi({
    super.key,
    required this.mezzi,
    this.vediMaturato = true,
    this.vediParco = true,
    this.vediControlli = true,
  });

  @override
  State<DashboardGraficiMezzi> createState() => DashboardGraficiMezziState();
}

class DashboardGraficiMezziState extends State<DashboardGraficiMezzi> {
  int chiaveRefresh = 0;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Dashboard Analitica',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                tooltip: 'Aggiorna dati dashboard',
                onPressed: () => setState(() => chiaveRefresh++),
                icon: const Icon(Icons.refresh),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (!widget.vediMaturato && !widget.vediParco && !widget.vediControlli)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text('Nessuna sezione dashboard abilitata per questo utente.'),
              ),
            )
          else ...[
            if (widget.vediMaturato) ...[
              DashMaturatoSection(key: ValueKey('mat_$chiaveRefresh')),
              const SizedBox(height: 16),
            ],
            if (widget.vediParco) ...[
              DashParcoMezziSection(key: ValueKey('parco_$chiaveRefresh')),
              const SizedBox(height: 16),
            ],
            if (widget.vediControlli)
              DashControlliSection(key: ValueKey('ctrl_$chiaveRefresh')),
          ],
        ],
      ),
    );
  }
}
