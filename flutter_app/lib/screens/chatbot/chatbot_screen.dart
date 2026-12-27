import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/core.dart';

// Provide GEMINI_API_KEY via --dart-define=GEMINI_API_KEY=... (never hardcode keys in APK)
const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  late final GenerativeModel _model;
  ChatSession? _chat;
  bool _isLoading = false;

  final List<Map<String, String>> _messages = [
    {
      "role": "ai",
      "content":
          "Hello! I'm your Edukkit AI Learning Assistant. How can I help you with your robotics or coding projects today?",
    },
  ];

  @override
  void initState() {
    super.initState();
    if (geminiApiKey.isNotEmpty) {
      _model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: geminiApiKey,
        systemInstruction: Content.system("You are Edukkit AI, a helpful, encouraging, and expert tutor for students learning robotics, electronics (Arduino, ESP32, IoT), and coding. Keep your answers concise, practical, and easy to understand for beginners. Use formatting like bolding and bullet points to make steps clear."),
      );
      _chat = _model.startChat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _messages.add({"role": "user", "content": text});
      _isLoading = true;
    });
    
    _controller.clear();
    _scrollToBottom();

    if (geminiApiKey.isEmpty) {
      // Handle missing API key gracefully
      await Future.delayed(const Duration(seconds: 1));
      setState(() {
        _messages.add({
          "role": "ai",
          "content": "To make me smart, please add your Google Gemini API key to the code!\n\n1. Go to **aistudio.google.com** to get a free key.\n2. Open `lib/screens/chatbot/chatbot_screen.dart`.\n3. Paste your key into the `geminiApiKey` variable.",
        });
        _isLoading = false;
      });
      _scrollToBottom();
      return;
    }

    try {
      final response = await _chat!.sendMessage(Content.text(text));
      
      setState(() {
        _messages.add({
          "role": "ai",
          "content": response.text ?? "I'm sorry, I couldn't process that.",
        });
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _messages.add({
          "role": "ai",
          "content": "Oops, something went wrong. Please check your internet connection and API key. Error: $e",
        });
        _isLoading = false;
      });
    }
    _scrollToBottom();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF5D3AC8),
        foregroundColor: Colors.white,
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.white),
            SizedBox(width: 8),
            Text("AI Assistant", style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ],
        automaticallyImplyLeading: false, 
      ),
      body: Column(
        children: [
          if (geminiApiKey.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: isDark ? const Color(0x30D97706) : Colors.amber.shade100,
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Colors.amber),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "API Key missing! Get a free Gemini key to enable AI.",
                      style: TextStyle(fontSize: 12, color: context.textPrimary),
                    ),
                  ),
                  TextButton(
                    onPressed: () async {
                      final url = Uri.parse('https://aistudio.google.com/app/apikey');
                      if (await canLaunchUrl(url)) {
                        await launchUrl(url);
                      }
                    },
                    child: const Text("Get Key"),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg["role"] == "user";
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.8,
                    ),
                    decoration: BoxDecoration(
                      color: isUser
                          ? const Color(0xFF5D3AC8)
                          : (isDark ? context.cardBg : const Color(0xFFF1F1F1)),
                      border: (!isUser && isDark) ? Border.all(color: context.borderColor) : null,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(isUser ? 16 : 0),
                        bottomRight: Radius.circular(isUser ? 0 : 16),
                      ),
                    ),
                    child: _buildMessageContent(context, msg["content"]!, isUser),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                margin: const EdgeInsets.only(left: 16, bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? context.cardBg : const Color(0xFFF1F1F1),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomRight: Radius.circular(16),
                  ),
                ),
                child: const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF5D3AC8)),
                ),
              ),
            ),
          _buildMessageInput(context),
        ],
      ),
    );
  }

  Widget _buildMessageContent(BuildContext context, String text, bool isUser) {
    return Text(
      text,
      style: TextStyle(
        color: isUser ? Colors.white : context.textPrimary,
        fontSize: 15,
        height: 1.4,
      ),
    );
  }

  Widget _buildMessageInput(BuildContext context) {
    final isDark = context.isDarkMode;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceBg,
        border: Border(top: BorderSide(color: context.borderColor)),
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x33000000) : Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                style: TextStyle(color: context.textPrimary),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: "Ask about robotics, code...",
                  hintStyle: TextStyle(color: context.textSecondary),
                  filled: true,
                  fillColor: isDark ? context.cardBg : const Color(0xFFF8F9FA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: context.borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: const BorderSide(color: Color(0xFF5D3AC8), width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFF5D3AC8),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white),
                onPressed: _isLoading ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

