import 'package:flutter/material.dart';
import '../services/scam_store.dart';

class AiRiskAnalysisScreen extends StatefulWidget {
  const AiRiskAnalysisScreen({super.key});
  @override
  State<AiRiskAnalysisScreen> createState() => _AiRiskAnalysisScreenState();
}

class _AiRiskAnalysisScreenState extends State<AiRiskAnalysisScreen> {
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

  Color colorFor(String level) => level == 'HIGH'
      ? Colors.redAccent
      : level == 'MEDIUM'
          ? Colors.orangeAccent
          : Colors.greenAccent;

  @override
  Widget build(BuildContext context) {
    final items = ScamStore.instance.incidents;
    return Scaffold(
      appBar: AppBar(title: const Text('AI Risk Analysis')),
      body: items.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(25),
                child: Text(
                  'No messages analysed yet.\nOpen Simulated Scam Chat and send a message first.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Recent message analysis',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                for (final item in items)
                  Card(
                    color: const Color(0xFF171E33),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Expanded(child: Text(item.level,
                                style: TextStyle(color: colorFor(item.level), fontWeight: FontWeight.bold))),
                            Text('${item.score}/100'),
                          ]),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: item.score / 100, color: colorFor(item.level)),
                          const SizedBox(height: 10),
                          Text(item.message),
                          const SizedBox(height: 7),
                          Text(item.explanation,
                              style: const TextStyle(color: Colors.white60, fontSize: 12)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
