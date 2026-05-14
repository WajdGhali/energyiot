import 'package:flutter/material.dart';
import 'package:energyiot/services/chatbot_service.dart';

class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({
    required this.text,
    required this.isUser,
  });
}

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final TextEditingController messageController = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final ChatbotService chatbotService = ChatbotService();

  final List<ChatMessage> messages = [];

  bool isLoading = false;

  Future<void> sendMessage() async {
    final text = messageController.text.trim();

    if (text.isEmpty) return;

    setState(() {
      messages.add(
        ChatMessage(
          text: text,
          isUser: true,
        ),
      );

      isLoading = true;
    });

    messageController.clear();
    _scrollToBottom();

    final response = await chatbotService.getResponse(text);

    setState(() {
      messages.add(
        ChatMessage(
          text: response,
          isUser: false,
        ),
      );

      isLoading = false;
    });

    _scrollToBottom();
  }

  void sendQuickQuestion(String question) {
    messageController.text = question;
    sendMessage();
  }

  void _scrollToBottom() {
    Future.delayed(
      const Duration(milliseconds: 250),
      () {
        if (scrollController.hasClients) {
          scrollController.animateTo(
            scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      },
    );
  }

  @override
  void dispose() {
    messageController.dispose();
    scrollController.dispose();
    super.dispose();
  }

  // ================= HEADER =================

  Widget buildHeader() {
    return Container(
      height: 66,
      padding: const EdgeInsets.fromLTRB(20, 8, 10, 8),
      decoration: const BoxDecoration(
        color: Color(0xFF0057A3),
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(28),
        ),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              "Your STEG assistant",
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            onPressed: () {
              Navigator.pop(context);
            },
            icon: const Icon(
              Icons.close,
              color: Colors.white,
              size: 28,
            ),
          ),
        ],
      ),
    );
  }

  // ================= MESSAGE =================

  Widget buildMessageBubble(ChatMessage message) {
    return Align(
      alignment:
          message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        constraints: const BoxConstraints(
          maxWidth: 560,
        ),
        decoration: BoxDecoration(
          color: message.isUser
              ? const Color(0xFF0057A3)
              : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(
              message.isUser ? 18 : 4,
            ),
            bottomRight: Radius.circular(
              message.isUser ? 4 : 18,
            ),
          ),
          border: message.isUser
              ? null
              : Border.all(
                  color: const Color(0xFF0057A3).withOpacity(0.10),
                ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: message.isUser ? Colors.white : Colors.black87,
            fontSize: 14.5,
            height: 1.4,
          ),
        ),
      ),
    );
  }

  Widget buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 6,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFF0057A3).withOpacity(0.10),
          ),
        ),
        child: const Text(
          "Assistant writes...",
          style: TextStyle(
            color: Colors.black54,
            fontStyle: FontStyle.italic,
          ),
        ),
      ),
    );
  }

  // ================= QUICK QUESTIONS =================

  Widget quickQuestion({
    required String text,
    required IconData icon,
    Color iconColor = const Color(0xFF0057A3),
  }) {
    return InkWell(
      onTap: () => sendQuickQuestion(text),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFF0057A3).withOpacity(0.35),
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 19,
              color: iconColor,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF0F3D63),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildQuickQuestions() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Quick questions",
            style: TextStyle(
              color: Color(0xFF0057A3),
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),

          LayoutBuilder(
            builder: (context, constraints) {
              final bool isSmallScreen = constraints.maxWidth < 520;

              return GridView.count(
                crossAxisCount: isSmallScreen ? 1 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),

                // Plus grand = cartes moins hautes
                childAspectRatio: isSmallScreen ? 8.5 : 5.8,

                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                children: [
                  quickQuestion(
                    text: "How many alerts are there?",
                    icon: Icons.notifications,
                  ),
                  quickQuestion(
                    text: "What is the total consumption?",
                    icon: Icons.bar_chart,
                  ),
                  quickQuestion(
                    text: "Which meter consumes the most?",
                    icon: Icons.flash_on,
                    iconColor: const Color(0xFFE30613),
                  ),
                  quickQuestion(
                    text: "How many meters are active?",
                    icon: Icons.groups,
                  ),
                  quickQuestion(
                    text: "What will the consumption be tomorrow?",
                    icon: Icons.trending_up,
                  ),
                  quickQuestion(
                    text: "Give an energy summary",
                    icon: Icons.description,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ================= LIST =================

  Widget buildMessagesList() {
    return Expanded(
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          buildQuickQuestions(),
          const SizedBox(height: 4),
          ...messages.map(buildMessageBubble),
          if (isLoading) buildTypingIndicator(),
        ],
      ),
    );
  }

  // ================= INPUT =================

  Widget buildInputArea() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(
            color: Colors.grey.withOpacity(0.15),
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: messageController,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => sendMessage(),
                decoration: InputDecoration(
                  hintText: "Write your question here",
                  filled: true,
                  fillColor: const Color(0xFFF5F7FB),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(
                      color: Colors.grey.withOpacity(0.2),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide(
                      color: Colors.grey.withOpacity(0.2),
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: const BorderSide(
                      color: Color(0xFF0057A3),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: isLoading ? null : sendMessage,
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isLoading
                      ? Colors.grey
                      : const Color(0xFF0057A3),
                ),
                child: const Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF5F7FB),
      child: Column(
        children: [
          buildHeader(),
          buildMessagesList(),
          buildInputArea(),
        ],
      ),
    );
  }
}

// ================= BOTTOM SHEET =================

class ChatbotBottomSheet extends StatelessWidget {
  const ChatbotBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      minChildSize: 0.95,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
            child: const ChatbotScreen(),
          ),
        );
      },
    );
  }
}