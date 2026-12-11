import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// Role-aware seller assistant. Uses the shared central AI engine through the
/// authenticated seller API; no credentials or role are supplied by the client.
class AssistantScreen extends StatefulWidget {
  const AssistantScreen({super.key});

  static const routeName = '/assistant';

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _Msg {
  _Msg(this.role, this.text, {this.action, this.confirming = false, this.done = false});
  final String role;
  final String text;
  final Map<String, dynamic>? action;
  final bool confirming;
  final bool done;
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _controller = TextEditingController();
  final List<_Msg> _messages = <_Msg>[];
  List<Map<String, String>> _history = <Map<String, String>>[];
  List<Map<String, dynamic>> _alerts = <Map<String, dynamic>>[];
  String? _conversationId;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _loadAlerts();
  }

  Future<void> _loadAlerts() async {
    final r = await app.api.listAlerts(limit: 3);
    if (!mounted || !r.ok) return;
    setState(() => _alerts = r.dataMaps);
  }

  Future<void> _send() async {
    final question = _controller.text.trim();
    if (question.isEmpty || _loading) return;
    _controller.clear();
    setState(() {
      _messages.add(_Msg('user', question));
      _loading = true;
    });

    final result = await app.api.assistantAsk(question,
        history: _history, conversationId: _conversationId);
    if (!mounted) return;
    setState(() => _loading = false);

    if (!result.ok) {
      setState(() => _messages.add(_Msg('assistant', result.failMessage.isNotEmpty
          ? result.failMessage : 'تعذر الاتصال بالمساعد حالياً، حاول لاحقاً.')));
      return;
    }
    final data = result.dataMap;
    final text = (data['message'] ?? '').toString();
    final answer = text.isEmpty ? 'لم أتمكن من الحصول على إجابة.' : text;
    final meta = data['meta'] is Map
        ? Map<String, dynamic>.from(data['meta'] as Map) : <String, dynamic>{};
    final conv = (meta['conversation_id'] ?? '').toString();
    if (conv.isNotEmpty) _conversationId = conv;

    Map<String, dynamic>? action;
    if (data['action'] is Map) {
      action = Map<String, dynamic>.from(data['action'] as Map);
    }
    setState(() {
      _messages.add(_Msg('assistant', answer, action: action));
      _history = <Map<String, String>>[
        ..._history,
        {'role': 'user', 'text': question},
        {'role': 'assistant', 'text': answer},
      ];
      if (_history.length > 30) {
        _history = _history.sublist(_history.length - 30);
      }
    });
  }

  Future<void> _confirm(_Msg message) async {
    final action = message.action;
    if (action == null || message.confirming || message.done) return;
    final rawId = action['payload'] is Map
        ? action['payload']['action_id'] : action['action_id'];
    final actionId = int.tryParse('$rawId') ?? 0;
    if (actionId == 0) return;
    setState(() {
      final i = _messages.indexOf(message);
      if (i >= 0) {
        _messages[i] = _Msg('assistant', message.text,
            action: action, confirming: true);
      }
    });
    final r = await app.api.confirmAction(actionId, conversationId: _conversationId);
    if (!mounted) return;
    final ok = r.ok && (r.dataMap['status'] == 'COMPLETED');
    setState(() {
      final i = _messages.indexOf(message);
      if (i >= 0) {
        _messages[i] = _Msg(
          'assistant',
          ok ? 'تم تنفيذ التغيير بنجاح.' : 'تعذر التنفيذ: ${r.failMessage}',
          action: action,
          done: true,
        );
      }
    });
  }

  Future<void> _reject(_Msg message) async {
    final action = message.action;
    if (action == null) return;
    final rawId = action['payload'] is Map
        ? action['payload']['action_id'] : action['action_id'];
    final actionId = int.tryParse('$rawId') ?? 0;
    if (actionId == 0) return;
    await app.api.rejectAction(actionId);
    if (!mounted) return;
    setState(() {
      final i = _messages.indexOf(message);
      if (i >= 0) {
        _messages[i] = _Msg('assistant', 'تم إلغاء التغيير المقترح.', done: true);
      }
    });
  }

  void _newChat() {
    setState(() {
      _messages.clear();
      _history = <Map<String, String>>[];
      _conversationId = null;
      _controller.clear();
    });
  }

  Widget _actionCard(_Msg m) {
    final action = m.action;
    if (action == null) return const SizedBox.shrink();
    final preview = action['payload'] is Map
        ? Map<String, dynamic>.from(action['payload']['preview'] is Map
            ? action['payload']['preview'] as Map : const {})
        : <String, dynamic>{};
    final expires = (action['payload'] is Map
        ? (action['payload'] as Map)['expires_at']?.toString()
        : null) ?? '';
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.warningBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${preview['field'] ?? 'تغيير'}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('القيمة الحالية: ${preview['old_value'] ?? '—'}'),
          Text('القيمة الجديدة: ${preview['new_value'] ?? '—'}'),
          if (expires.isNotEmpty)
            Text('صالح حتى: $expires', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          if (!m.done)
            Row(
              children: [
                ElevatedButton(
                  onPressed: m.confirming ? null : () => _confirm(m),
                  child: m.confirming
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('تأكيد'),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: m.confirming ? null : () => _reject(m),
                  child: const Text('إلغاء'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('المساعد الذكي للبائع'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'محادثة جديدة',
            onPressed: _newChat,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_alerts.isNotEmpty)
            Container(
              width: double.infinity,
              color: AppColors.warningBg,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Wrap(
                spacing: 12,
                children: _alerts.map((a) => Text(
                  "• ${a['title'] ?? ''}",
                  style: TextStyle(color: AppColors.orangeText, fontSize: 12),
                )).toList(),
              ),
            ),
          Expanded(
            child: _messages.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'اسأل عن مبيعات اليوم، المنتجات منخفضة المخزون، أو الطلبات المعلقة.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: _messages.length + (_loading ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (_loading && i == _messages.length) {
                        return const Padding(
                          padding: EdgeInsets.all(12),
                          child: Center(child: BusySpinner()),
                        );
                      }
                      final m = _messages[i];
                      final mine = m.role == 'user';
                      return Align(
                        alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                              maxWidth: MediaQuery.of(context).size.width * 0.8),
                          decoration: BoxDecoration(
                            color: mine ? AppColors.greyBg : AppColors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [Text(m.text), _actionCard(m)],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        hintText: 'اكتب سؤالك بالعربية...',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    icon: const Icon(Icons.send),
                    tooltip: 'إرسال',
                    onPressed: _loading ? null : _send,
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

/// Bottom-sheet entry point, consistent with the customer app.
void showAssistantSheet(BuildContext context) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => SizedBox(
      height: MediaQuery.of(context).size.height * 0.85,
      child: const AssistantScreen(),
    ),
  );
}
