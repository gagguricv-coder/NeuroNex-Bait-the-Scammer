import 'package:flutter/material.dart';
import '../services/scam_store.dart';

class IncidentReportsScreen extends StatefulWidget {
  const IncidentReportsScreen({super.key});
  @override
  State<IncidentReportsScreen> createState() => _IncidentReportsScreenState();
}

class _IncidentReportsScreenState extends State<IncidentReportsScreen> {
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
    final reports = ScamStore.instance.incidents;
    final high = reports.where((e) => e.level == 'HIGH').length;
    final medium = reports.where((e) => e.level == 'MEDIUM').length;

    return Scaffold(
      appBar: AppBar(title: const Text('Incident Reports')),
      body: reports.isEmpty
          ? const Center(
              child: Text(
                'No incidents recorded yet.\nMessages analysed in Simulated Scam Chat will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    _summary('Total', '${reports.length}', Colors.white),
                    const SizedBox(width: 8),
                    _summary('High', '$high', Colors.redAccent),
                    const SizedBox(width: 8),
                    _summary('Medium', '$medium', Colors.orangeAccent),
                  ],
                ),
                const SizedBox(height: 18),
                const Text('Recorded incidents',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                for (final item in reports)
                  Card(
                    color: const Color(0xFF171E33),
                    child: ListTile(
                      title: Text(item.message, maxLines: 3, overflow: TextOverflow.ellipsis),
                      subtitle: Text('${item.level} risk • Score ${item.score}/100\n${item.createdAt.toLocal()}'),
                      isThreeLine: true,
                      trailing: Icon(
                        item.level == 'HIGH'
                            ? Icons.dangerous
                            : item.level == 'MEDIUM'
                                ? Icons.warning_amber
                                : Icons.check_circle_outline,
                        color: item.level == 'HIGH'
                            ? Colors.redAccent
                            : item.level == 'MEDIUM'
                                ? Colors.orangeAccent
                                : Colors.greenAccent,
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _summary(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF171E33),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(color: color, fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
