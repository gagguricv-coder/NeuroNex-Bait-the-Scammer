
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../services/scam_store.dart';

class SimulatedChatScreen extends StatefulWidget {
  const SimulatedChatScreen({super.key});

  @override
  State<SimulatedChatScreen> createState() =>
      _SimulatedChatScreenState();
}

class _SimulatedChatScreenState extends State<SimulatedChatScreen> {
  // Android Emulator address.
  // For a physical phone, use your PC's local network IPv4 address.
  static const String apiUrl = 'http://10.0.2.2:3000/api/chat';

  final TextEditingController messageController =
      TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<Map<String, String>> messages = [
    {
      'text': 'Hello! Your courier delivery is currently on hold.',
      'sender': 'scammer',
    },
    {
      'text': 'Please confirm your delivery details.',
      'sender': 'scammer',
    },
  ];

  int riskScore = 0;
  String riskLevel = 'LOW';
  String warning = 'Send a message to analyse its risk.';
  bool isSending = false;

  // Sends current message and previous conversation context to Gemini.
  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty || isSending) return;

    // Collect previous user and assistant messages.
    // Scammer messages are excluded from Gemini conversation history.
    final history = messages
        .where((message) =>
            message['sender'] == 'user' ||
            message['sender'] == 'assistant')
        .map((message) => {
              'role': message['sender'] == 'assistant'
                  ? 'assistant'
                  : 'user',
              'text': message['text'] ?? '',
            })
        .toList();

    setState(() {
      messages.add({
        'text': text,
        'sender': 'user',
      });

      isSending = true;
      warning = 'Analysing message...';
    });

    messageController.clear();
    _scrollToBottom();

    try {
      final response = await http
          .post(
            Uri.parse(apiUrl),
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'message': text,
              'history': history,
            }),
          )
          .timeout(const Duration(seconds: 100));

      if (response.statusCode != 200) {
        throw Exception(
          'Server returned ${response.statusCode}: ${response.body}',
        );
      }

      final Map<String, dynamic> data =
          jsonDecode(response.body) as Map<String, dynamic>;

      if (data['success'] != true) {
        throw Exception(data['error'] ?? 'Analysis failed');
      }

      final score =
          (data['riskScore'] as num?)?.toInt() ?? 0;

      final level =
          (data['riskLevel'] as String?) ?? 'LOW';

      final explanation =
          (data['warning'] as String?) ??
              'Analysis completed.';

      final reply =
          (data['reply'] as String?) ??
              'Analysis completed. Please stay cautious.';

      if (!mounted) return;

      setState(() {
        riskScore = score.clamp(0, 100);
        riskLevel = level;
        warning = explanation;

        messages.add({
          'text': reply,
          'sender': 'assistant',
        });
      });

      // Preserve existing Firestore incident recording.
      ScamStore.instance.add(
        ScamIncident(
          message: text,
          score: riskScore,
          level: riskLevel,
          explanation: warning,
          createdAt: DateTime.now(),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      setState(() {
        messages.add({
          'text': 'I could not connect to the ScamShield server. '
              'Please check that node server.js is still running and '
              'the API address is correct. Details: $error',
          'sender': 'assistant',
        });

        warning =
            'Server connection failed. No new risk result was produced.';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not connect to the AI backend. Check server and network.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => isSending = false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Color get riskColor {
    if (riskLevel == 'HIGH') return Colors.redAccent;
    if (riskLevel == 'MEDIUM') return Colors.orangeAccent;
    return Colors.greenAccent;
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B1020),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141B30),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Simulated Scam Chat',
              style: TextStyle(fontSize: 17),
            ),
            Text(
              'Backend-connected prototype',
              style: TextStyle(
                fontSize: 11,
                color: Colors.greenAccent,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: const Color(0xFF1B2540),
                  title: const Text(
                    'About this simulation',
                    style: TextStyle(color: Colors.white),
                  ),
                  content: const Text(
                    'Messages are sent to your local ScamShield backend. '
                    'The current backend uses rule-based risk scoring and '
                    'Olostep research for selected suspicious messages. '
                    'Previous user and assistant messages are sent as '
                    'conversation context to Gemini. '
                    'It is a prototype, not a guaranteed scam detector.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Close'),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // AI Risk Analysis Card
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF18213A),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: riskColor.withOpacity(0.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.security,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'AI Risk Analysis',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isSending)
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    else
                      Text(
                        riskLevel,
                        style: TextStyle(
                          color: riskColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 15),
                LinearProgressIndicator(
                  value: riskScore / 100,
                  backgroundColor: Colors.white12,
                  color: riskColor,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(10),
                ),
                const SizedBox(height: 10),
                Text(
                  'Risk Score: $riskScore / 100',
                  style: const TextStyle(
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  warning,
                  style: TextStyle(
                    color: riskColor,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Assistant Header
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 10,
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  backgroundColor: Color(0xFF3A315F),
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ScamShield Assistant',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Prototype assistant',
                      style: TextStyle(
                        color: Colors.white54,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const Divider(color: Colors.white12),

          // Chat Messages
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(14),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];

                final isUser =
                    message['sender'] == 'user';

                return Align(
                  alignment: isUser
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    constraints: BoxConstraints(
                      maxWidth:
                          MediaQuery.of(context).size.width * 0.78,
                    ),
                    margin: const EdgeInsets.symmetric(
                      vertical: 6,
                    ),
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF5746A8)
                          : const Color(0xFF202A43),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      message['text'] ?? '',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // High Risk Warning
          if (riskLevel == 'HIGH')
            Container(
              width: double.infinity,
              margin: const EdgeInsets.symmetric(
                horizontal: 12,
              ),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Colors.redAccent,
                ),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.redAccent,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Never share OTP, PIN or banking details!',
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Message Input
          Container(
            padding: const EdgeInsets.all(12),
            color: const Color(0xFF141B30),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: messageController,
                    enabled: !isSending,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Type your message...',
                      hintStyle: const TextStyle(
                        color: Colors.white38,
                      ),
                      filled: true,
                      fillColor: const Color(0xFF202A43),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => sendMessage(),
                  ),
                ),
                const SizedBox(width: 8),
                CircleAvatar(
                  backgroundColor: const Color(0xFF7864D9),
                  child: IconButton(
                    onPressed: isSending ? null : sendMessage,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
