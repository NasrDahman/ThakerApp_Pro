import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/app_config.dart';
import '../../data/services/ai_service.dart';

class AIView extends ConsumerStatefulWidget {
  const AIView({super.key});

  @override
  ConsumerState<AIView> createState() => _AIViewState();
}

class _AIViewState extends ConsumerState<AIView> {
  final input = TextEditingController();
  final scroll = ScrollController();
  bool sending = false;

  Future<void> send() async {
    if (sending || input.text.trim().isEmpty) return;
    final text = input.text.trim();
    input.clear();
    setState(() => sending = true);
    try {
      await ref.read(aiServiceProvider).ask(text);
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (scroll.hasClients) {
        await scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(error.toString()),
        ),
      );
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatMessagesProvider);
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('ذاكر AI', style: TextStyle(fontWeight: FontWeight.w800)),
            Text('مساعدك الدراسي', style: TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'مسح المحادثة',
            onPressed: () async {
              await ref.read(aiServiceProvider).clearHistory();
            },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!AppConfig.aiConfigured)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(13),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'بوابة AI لم تُضبط في نسخة البناء الحالية. التطبيق يعمل محليًا، ويمكن تفعيل المساعد عبر رابط البوابة.',
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: chat.when(
              data: (items) => items.isEmpty
                  ? _Welcome(scheme: scheme, onPrompt: (value) {
                      input.text = value;
                      send();
                    })
                  : ListView.builder(
                      controller: scroll,
                      padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return Align(
                          alignment: item.isUser
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          child: Container(
                            constraints: const BoxConstraints(maxWidth: 360),
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            decoration: BoxDecoration(
                              color: item.isUser
                                  ? scheme.primary
                                  : scheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.only(
                                topLeft: const Radius.circular(20),
                                topRight: const Radius.circular(20),
                                bottomLeft: Radius.circular(item.isUser ? 20 : 5),
                                bottomRight: Radius.circular(item.isUser ? 5 : 20),
                              ),
                            ),
                            child: SelectableText(
                              item.text,
                              style: TextStyle(
                                color: item.isUser ? scheme.onPrimary : null,
                                height: 1.5,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
            ),
          ),
          if (sending) const LinearProgressIndicator(minHeight: 2),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: input,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => send(),
                      decoration: const InputDecoration(
                        hintText: 'اسأل عن درس، مفهوم، أو خطة مذاكرة...',
                        prefixIcon: Icon(Icons.auto_awesome_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: sending ? null : send,
                    icon: const Icon(Icons.arrow_upward_rounded),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  final ColorScheme scheme;
  final void Function(String) onPrompt;
  const _Welcome({required this.scheme, required this.onPrompt});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.auto_awesome_rounded, size: 40, color: scheme.primary),
              ),
              const SizedBox(height: 18),
              Text(
                'كيف أساعدك اليوم؟',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'اطلب شرحًا مبسطًا، أسئلة تدريبية، أو خطة لمراجعة موضوع محدد.',
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.outline, height: 1.5),
              ),
              const SizedBox(height: 22),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  'اشرح لي مفهوم الشبكات ببساطة',
                  'اختبرني في البرمجة',
                  'ضع لي خطة مراجعة',
                ].map((prompt) => ActionChip(
                      label: Text(prompt),
                      onPressed: () => onPrompt(prompt),
                    )).toList(),
              ),
            ],
          ),
        ),
      );
}
