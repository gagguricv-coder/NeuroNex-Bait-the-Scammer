import 'package:flutter/material.dart';
import '../services/scam_store.dart';

class SmartAlertsScreen extends StatefulWidget {
  const SmartAlertsScreen({super.key});
  @override
  State<SmartAlertsScreen> createState() => _SmartAlertsScreenState();
}

class _SmartAlertsScreenState extends State<SmartAlertsScreen> {
  @override
  void initState() {
    super.initState();
    ScamStore.instance.addListener(refresh);
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ScamStore.instance.removeListener(refresh);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final alerts = ScamStore.instance.incidents
        .where((item) => item.level == 'HIGH' || item.level == 'MEDIUM')
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Alerts')),
      body: alerts.isEmpty
          ? const Center(
              child: Text(
                'No suspicious alerts yet.\nAlerts appear when a message is rated MEDIUM or HIGH risk.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(14),
              itemCount: alerts.length,
              itemBuilder: (context, index) {
                final item = alerts[index];
                final high = item.level == 'HIGH';
                final color = high ? Colors.redAccent : Colors.orangeAccent;
                return Card(
                  color: const Color(0xFF171E33),
                  child: ListTile(
                    leading: Icon(
                      high ? Icons.warning_rounded : Icons.info_outline,
                      color: color,
                    ),
                    title: Text('${item.level} RISK • ${item.score}/100',
                        style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                    subtitle: Text('${item.message}\n${item.explanation}'),
                    isThreeLine: true,
                  ),
                );
              },
            ),
    );
  }
}
