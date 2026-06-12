import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/gemini_service.dart';
import '../services/nutrition_store.dart';

const Color emerald = Color(0xFF10B981);
const Color emeraldDark = Color(0xFF047857);
const Color slateGrey = Color(0xFF64748B);

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Map<String, String>> _messages = [];
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isLoadingLocation = true;
  bool _isSending = false;
  String _location = 'Inferring...';

  @override
  void initState() {
    super.initState();
    _loadLocationAndWelcome();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // Infer current location through IP and set up the welcome message
  Future<void> _loadLocationAndWelcome() async {
    if (!mounted) return;

    final store = Provider.of<NutritionStore>(context, listen: false);
    final profile = store.userProfile;

    // Infer location via GeminiService (using Vercel backend proxy if configured)
    final locationResult = await GeminiService.getInferredLocation(profile);

    if (mounted) {
      setState(() {
        _location = locationResult;
        _isLoadingLocation = false;

        // Add default welcome message once location is loaded
        _messages.add({
          'role': 'model',
          'message': _getWelcomeMessage(profile.languagePreference, _location),
        });
      });
    }
  }

  // Localized welcome message generator based on user's preferred language
  String _getWelcomeMessage(String language, String location) {
    switch (language) {
      case 'Spanish':
        return "¡Hola! Soy tu Asesor de Nutrición de IA. 🥗\n\nHe cargado tu perfil, tus elecciones alimenticias, determinado tu ubicación como **$location** y analizado tus registros de la última semana.\n\n¿Cómo puedo apoyarte en tu camino de nutrición, sugerirte ideas de comida o darte consejos hoy?";
      case 'French':
        return "Bonjour ! Je suis votre conseiller en nutrition IA. 🥗\n\nJ'ai chargé votre profil, vos choix alimentaires, déduit votre emplacement comme **$location** et analysé vos journaux de la semaine dernière.\n\nComment puis-je vous aider aujourd'hui dans votre parcours nutritionnel, vous proposer des idées de repas ou vous conseiller ?";
      case 'German':
        return "Hallo! Ich bin Ihr KI-Ernährungsberater. 🥗\n\nIch habe Ihr Profil und Ihre Ernährungspräferenzen geladen, Ihren Standort als **$location** ermittelt und Ihre Protokolle der letzten Woche analysiert.\n\nWie kann ich Sie heute auf Ihrem Ernährungsweg unterstützen, Mahlzeiten vorschlagen oder Sie beraten?";
      case 'Portuguese':
        return "Olá! Sou o seu Assessor de Nutrição IA. 🥗\n\nCarreguei o seu perfil, as suas escolhas alimentares, inferi a sua localização como **$location** e analisei os seus registos da última semana.\n\nComo posso apoiar a sua jornada de nutrição, sugerir ideias de refeições ou dar conselhos hoje?";
      case 'Italian':
        return "Ciao! Sono il tuo consulente nutrizionale IA. 🥗\n\nHo caricato il tuo profilo, le tue preferenze alimentari, ho rilevato la tua posizione come **$location** e analizzato i tuoi dati della scorsa settimana.\n\nCome posso aiutarti oggi nel tuo percorso nutrizionale, suggerirti idee per i pasti o consigliarti?";
      case 'Chinese':
        return "您好！我是您的 AI 营养顾问。 🥗\n\n我已经加载了您的个人资料、饮食选择，并推测您的位置为 **$location**，同时分析了您过去一周的记录。\n\n今天我该如何支持您的营养之旅，为您提供膳食建议或咨询？";
      case 'Japanese':
        return "こんにちは！私はあなたのAI栄養アドバイザーです。 🥗\n\nプロフィールや食事の選択を読み込み、位置情報を **$location** と推測し、過去1週間の食事ログを分析しました。\n\n今日の栄養の旅のサポート、食事の提案、またはアドバイスなど、どのようなお手伝いをしましょうか？";
      case 'Korean':
        return "안녕하세요! 당신의 AI 영양 어드바이저입니다. 🥗\n\n귀하의 프로필과 식단 선호도를 불러왔고, 현재 위치를 **$location**으로 추정했으며, 지난 일주일간의 기록을 분석했습니다.\n\n오늘 당신의 영양 여정을 어떻게 지원해 드릴까요? 식단 제안이나 조언이 필요하신가요?";
      case 'Arabic':
        return "مرحباً! أنا مستشار التغذية الخاص بك بالذكاء الاصطناعي. 🥗\n\nلقد قمت بتحميل ملفك الشخصي، وخياراتك الغذائية، واستنتجت موقعك كـ **$location**، وقمت بتحليل سجلاتك للأسبوع الماضي.\n\nكيف يمكنني دعم رحلتك الغذائية، أو اقتراح أفكار للوجبات، أو تقديم المشورة اليوم؟";
      case 'Russian':
        return "Здравствуйте! Я ваш ИИ-консультант по питанию. 🥗\n\nЯ загрузил ваш профиль, диетические предпочтения, определил ваше местоположение как **$location** и проанализировал ваши записи за прошедшую неделю.\n\nЧем я могу помочь вам сегодня в вашем путешествии по правильному питанию, предложить идеи блюд или дать совет?";
      case 'Indonesian':
        return "Halo! Saya adalah Penasihat Nutrisi AI Anda. 🥗\n\nSaya telah memuat profil, pilihan diet, menyimpulkan lokasi Anda sebagai **$location**, dan menganalisis log Anda selama seminggu terakhir.\n\nBagaimana saya dapat mendukung perjalanan nutrisi Anda, menyarankan ide makanan, atau memberikan saran hari ini?";
      default:
        return "Hello! I am your NutriLens AI Advisor. 🥗\n\nI have loaded your profile, dietary choices, inferred your location as **$location**, and analyzed your logs for the past week. \n\nHow can I support your nutrition journey, suggest meal ideas, or provide advice today?";
    }
  }

  // Build the complete context prompt using profile, weekly report, and location
  String _buildContextPrompt(BuildContext context) {
    final store = Provider.of<NutritionStore>(context, listen: false);
    final profile = store.userProfile;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Generate last 7 days summaries (weekly report data)
    final List<DateTime> days = List.generate(7, (index) {
      return today.subtract(Duration(days: 6 - index));
    });

    double totalCalories = 0;
    double totalProtein = 0;
    double totalFat = 0;
    double totalCarbs = 0;
    double totalFiber = 0;
    double totalIron = 0;
    double totalSodium = 0;
    double totalCalcium = 0;
    double totalPotassium = 0;
    int loggedDaysCount = 0;
    List<String> logsList = [];

    for (var day in days) {
      final entries = store.getEntriesForDay(day);
      if (entries.isNotEmpty) {
        double p = store.totalProteinForEntries(entries);
        double f = store.totalFatForEntries(entries);
        double c = store.totalCarbsForEntries(entries);
        double fiber = store.totalFiberForEntries(entries);
        double iron = store.totalIronForEntries(entries);
        double sodium = store.totalSodiumForEntries(entries);
        double calcium = store.totalCalciumForEntries(entries);
        double potassium = store.totalPotassiumForEntries(entries);
        double cal = (p * 4) + (f * 9) + (c * 4);

        totalCalories += cal;
        totalProtein += p;
        totalFat += f;
        totalCarbs += c;
        totalFiber += fiber;
        totalIron += iron;
        totalSodium += sodium;
        totalCalcium += calcium;
        totalPotassium += potassium;
        loggedDaysCount++;

        final dateStr = DateFormat('MMM dd, EEE').format(day);
        final foodsStr = entries
            .map(
              (e) {
                final List<String> details = [
                  '${e.protein.toStringAsFixed(0)}g P',
                  '${e.fat.toStringAsFixed(0)}g F',
                  '${e.carbs.toStringAsFixed(0)}g C',
                ];
                if (e.fiber > 0) details.add('${e.fiber.toStringAsFixed(1)}g Fiber');
                if (e.iron > 0) details.add('${e.iron.toStringAsFixed(1)}mg Iron');
                if (e.sodium > 0) details.add('${e.sodium.toStringAsFixed(0)}mg Sodium');
                if (e.calcium > 0) details.add('${e.calcium.toStringAsFixed(0)}mg Calcium');
                if (e.potassium > 0) details.add('${e.potassium.toStringAsFixed(0)}mg Potassium');
                return '${e.name} (${details.join(", ")})';
              },
            )
            .join(', ');
        logsList.add(
          '- $dateStr: ${cal.toStringAsFixed(0)} kcal. Food eaten: $foodsStr',
        );
      }
    }

    final double avgCal = loggedDaysCount > 0 ? totalCalories / 7 : 0.0;
    final double avgProtein = loggedDaysCount > 0 ? totalProtein / 7 : 0.0;
    final double avgFat = loggedDaysCount > 0 ? totalFat / 7 : 0.0;
    final double avgCarbs = loggedDaysCount > 0 ? totalCarbs / 7 : 0.0;
    final double avgFiber = loggedDaysCount > 0 ? totalFiber / 7 : 0.0;
    final double avgIron = loggedDaysCount > 0 ? totalIron / 7 : 0.0;
    final double avgSodium = loggedDaysCount > 0 ? totalSodium / 7 : 0.0;
    final double avgCalcium = loggedDaysCount > 0 ? totalCalcium / 7 : 0.0;
    final double avgPotassium = loggedDaysCount > 0 ? totalPotassium / 7 : 0.0;

    return '''
User Demographics & Profile:
- Age: ${profile.age} years old
- Gender: ${profile.gender}
- Height: ${profile.height} cm
- Weight: ${profile.weight} kg
- Current BMI: ${profile.currentBmi.toStringAsFixed(1)} (Category: ${profile.bmiCategory})
- Target BMI Goal: ${profile.targetBmi.toStringAsFixed(1)} (Target Weight: ${profile.targetWeight.toStringAsFixed(1)} kg)
- Recommended Daily Target Calories: ${profile.recommendedCalories.toStringAsFixed(0)} kcal
- Target Macronutrient Splits: Protein ${profile.targetProtein.toStringAsFixed(0)}g, Fat ${profile.targetFat.toStringAsFixed(0)}g, Carbs ${profile.targetCarbs.toStringAsFixed(0)}g
- Selected Dietary Preference: ${profile.dietaryChoice}
- Additional Preferences, Allergies & Goals: ${profile.customPreference.trim().isNotEmpty ? profile.customPreference.trim() : 'None specified'}
- Preferred Chat Language: ${profile.languagePreference} (CRITICAL: You MUST write your advice and response in ${profile.languagePreference}!)
- Current Location (IP inferred): $_location

Weekly Nutrition Log & Performance (Last 7 Days):
- Tracking Consistency: $loggedDaysCount / 7 days logged
- Average Daily Calories Consumed: ${avgCal.toStringAsFixed(0)} kcal (vs Goal: ${profile.recommendedCalories.toStringAsFixed(0)} kcal)
- Average Daily Protein Consumed: ${avgProtein.toStringAsFixed(0)}g (vs Goal: ${profile.targetProtein.toStringAsFixed(0)}g)
- Average Daily Fat Consumed: ${avgFat.toStringAsFixed(0)}g (vs Goal: ${profile.targetFat.toStringAsFixed(0)}g)
- Average Daily Carbs Consumed: ${avgCarbs.toStringAsFixed(0)}g (vs Goal: ${profile.targetCarbs.toStringAsFixed(0)}g)
- Average Daily Fiber Consumed: ${avgFiber.toStringAsFixed(1)}g
- Average Daily Iron Consumed: ${avgIron.toStringAsFixed(1)}mg
- Average Daily Sodium Consumed: ${avgSodium.toStringAsFixed(0)}mg
- Average Daily Calcium Consumed: ${avgCalcium.toStringAsFixed(0)}mg
- Average Daily Potassium Consumed: ${avgPotassium.toStringAsFixed(0)}mg
- Logged Daily Meals:
${logsList.isEmpty ? '  (No meals logged in the last 7 days)' : logsList.join('\n')}
''';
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
    final text = _textController.text.trim();
    if (text.isEmpty || _isSending) return;

    _textController.clear();
    setState(() {
      _messages.add({'role': 'user', 'message': text});
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final store = Provider.of<NutritionStore>(context, listen: false);
      final profile = store.userProfile;
      final contextPrompt = _buildContextPrompt(context);

      final reply = await GeminiService.chatWithAdvisor(
        message: text,
        history: _messages.sublist(
          0,
          _messages.length - 1,
        ), // send all messages up to the current one
        profile: profile,
        contextPrompt: contextPrompt,
      );

      if (mounted) {
        setState(() {
          _messages.add({'role': 'model', 'message': reply});
          _isSending = false;
        });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSending = false;
          _messages.add({
            'role': 'model',
            'message':
                '⚠️ Sorry, I encountered an error. Please check your network connection or API settings in the Profile tab.\nDetails: $e',
          });
        });
        _scrollToBottom();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text('AI Nutrition Advisor', style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        foregroundColor: Theme.of(context).textTheme.bodyMedium!.color!,
        actions: [
          // Clear Conversation Button
          IconButton(
            icon: Icon(Icons.delete_sweep_outlined, color: Colors.redAccent),
            tooltip: 'Clear chat',
            onPressed: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  title: Text('Clear Chat?', style: TextStyle(
                      color: Theme.of(context).textTheme.bodyMedium!.color!,
                    ),
                  ),
                  content: Text('Do you want to reset your conversation history with your AI advisor?', style: TextStyle(
                      color: Theme.of(
                        context,
                      ).textTheme.bodyMedium!.color!.withOpacity(0.7),
                    ),
                  ),
                  actions: [
                    TextButton(
                      child: Text('Cancel', style: TextStyle(color: slateGrey)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    TextButton(
                      child: Text('Clear', style: TextStyle(color: Colors.redAccent),
                      ),
                      onPressed: () {
                        setState(() {
                          _messages.clear();
                          _messages.add({
                            'role': 'model',
                            'message':
                                "Chat history cleared. 🥗\n\nHow can I help you with your meals or nutrition goals today?",
                          });
                        });
                        Navigator.pop(context);
                      },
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
          // Context Status Banner
          _buildContextStatusBanner(),

          // Chat Messages list
          Expanded(
            child: _messages.isEmpty
                ? Center(child: CircularProgressIndicator(color: emerald))
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    itemCount: _messages.length + (_isSending ? 1 : 0),
                    physics: const BouncingScrollPhysics(),
                    itemBuilder: (context, index) {
                      if (index == _messages.length) {
                        return _buildTypingIndicator();
                      }
                      final message = _messages[index];
                      return _buildMessageBubble(message);
                    },
                  ),
          ),

          // Message Input Field
          _buildMessageInputField(),
        ],
      ),
    );
  }

  Widget _buildContextStatusBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(
            context,
          ).textTheme.bodyMedium!.color!.withOpacity(0.04),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: emerald, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Active AI Advisor Context', style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium!.color!,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2),
                Consumer<NutritionStore>(
                  builder: (context, store, child) {
                    final profile = store.userProfile;
                    final dietText = profile.dietaryChoice == 'None'
                        ? 'General Diet'
                        : profile.dietaryChoice;
                    return Text(
                      'Diet: $dietText • Location: $_location',
                      style: TextStyle(color: slateGrey, fontSize: 11),
                      overflow: TextOverflow.ellipsis,
                    );
                  },
                ),
              ],
            ),
          ),
          if (_isLoadingLocation)
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(emerald),
              ),
            )
          else
            Icon(Icons.check_circle, color: emerald, size: 16),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, String> message) {
    final isUser = message['role'] == 'user';
    final text = message['message'] ?? '';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isUser ? emerald : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: isUser
                ? const Radius.circular(20)
                : const Radius.circular(4),
            bottomRight: isUser
                ? const Radius.circular(4)
                : const Radius.circular(20),
          ),
          border: Border.all(
            color: isUser
                ? Colors.transparent
                : Theme.of(
                    context,
                  ).textTheme.bodyMedium!.color!.withOpacity(0.05),
          ),
        ),
        child: MarkdownBody(
          data: text,
          selectable: true,
          styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
            p: TextStyle(
              color: isUser
                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.95)
                      : Colors.black87),
              fontSize: 14,
              height: 1.45,
            ),
            listBullet: TextStyle(
              color: isUser
                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.95)
                      : Colors.black87),
              fontSize: 14,
            ),
            h1: TextStyle(
              color: isUser
                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.95)
                      : Colors.black87),
              fontWeight: FontWeight.bold,
            ),
            h2: TextStyle(
              color: isUser
                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.95)
                      : Colors.black87),
              fontWeight: FontWeight.bold,
            ),
            h3: TextStyle(
              color: isUser
                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.white : Colors.black87)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.95)
                      : Colors.black87),
              fontWeight: FontWeight.bold,
            ),
            em: const TextStyle(fontStyle: FontStyle.italic),
            strong: const TextStyle(fontWeight: FontWeight.bold),
            blockquote: TextStyle(
              color: isUser
                  ? (Theme.of(context).brightness == Brightness.dark ? Colors.white.withOpacity(0.8) : Colors.black54)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.white.withOpacity(0.8)
                      : Colors.black54),
            ),
            code: TextStyle(
              color: isUser ? Colors.white : emerald,
              backgroundColor: isUser
                  ? Colors.black.withOpacity(0.15)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.black.withOpacity(0.3)
                      : Colors.black.withOpacity(0.05)),
              fontFamily: 'monospace',
              fontSize: 12.5,
            ),
            codeblockPadding: const EdgeInsets.all(8),
            codeblockDecoration: BoxDecoration(
              color: isUser
                  ? Colors.black.withOpacity(0.2)
                  : (Theme.of(context).brightness == Brightness.dark
                      ? Colors.black.withOpacity(0.35)
                      : Colors.black.withOpacity(0.06)),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
            bottomLeft: Radius.circular(4),
            bottomRight: Radius.circular(20),
          ),
          border: Border.all(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.05),
          ),
        ),
        child: SizedBox(
          width: 24,
          height: 12,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _TypingDot(delay: 0),
              _TypingDot(delay: 150),
              _TypingDot(delay: 300),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageInputField() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: Theme.of(
              context,
            ).textTheme.bodyMedium!.color!.withOpacity(0.06),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Theme.of(
                      context,
                    ).textTheme.bodyMedium!.color!.withOpacity(0.05),
                  ),
                ),
                child: TextField(
                  controller: _textController,
                  maxLines: null,
                  style: TextStyle(
                    color: Theme.of(context).textTheme.bodyMedium!.color!,
                    fontSize: 14,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Ask for advice or suggest meal plan...',
                    hintStyle: TextStyle(color: slateGrey, fontSize: 14),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            SizedBox(width: 8),
            Container(
              decoration: BoxDecoration(color: emerald, shape: BoxShape.circle),
              child: IconButton(
                icon: Icon(
                  Icons.send_rounded,
                  color: Theme.of(context).textTheme.bodyMedium!.color!,
                ),
                onPressed: _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingDot extends StatefulWidget {
  final int delay;

  const _TypingDot({required this.delay});

  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) {
        _controller.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            color: Theme.of(context).textTheme.bodyMedium!.color!.withOpacity(
              0.4 + (0.5 * _animation.value),
            ),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }
}
