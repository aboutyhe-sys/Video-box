import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';

void main() => runApp(const VideoBoxApp());

// اسم بديل حتى يتوافق الكود مع قالب الاختبار الافتراضي في Flutter.
typedef MyApp = VideoBoxApp;

const _gold = Color(0xFFD4AF37);
const _goldLight = Color(0xFFF5D76E);
const _bg = Color(0xFF0B0B0F);
const _card = Color(0xFF17171F);

class VideoBoxApp extends StatelessWidget {
  const VideoBoxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'صندوق الفيديو',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: const ColorScheme.dark(
          primary: _gold,
          secondary: _goldLight,
          surface: _card,
        ),
        appBarTheme: const AppBarThemeData(
          backgroundColor: _bg,
          foregroundColor: _goldLight,
          centerTitle: true,
        ),
        cardTheme: const CardThemeData(color: _card),
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: const Color(0xFF101016),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _gold),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: _gold,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 16),
            textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: HomeShell(),
      ),
    );
  }
}

enum VideoSite {
  hailuo('Hailuo', 'https://hailuoai.video/'),
  ltx('LTX Studio', 'https://ltx.studio/');

  const VideoSite(this.label, this.url);
  final String label;
  final String url;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _prompt = TextEditingController();
  VideoSite _site = VideoSite.hailuo;
  String _style = 'سينمائي فاخر';
  String _ratio = '9:16 عمودي';
  final _webKey = GlobalKey<_GeneratorPageState>();

  static const _styles = ['سينمائي فاخر', 'أنمي', 'واقعي', 'كرتوني', 'خيال علمي'];
  static const _ratios = ['9:16 عمودي', '16:9 أفقي', '1:1 مربع'];

  String get _fullPrompt {
    final base = _prompt.text.trim();
    if (base.isEmpty) return '';
    return '$base. Style: $_style. Aspect ratio: $_ratio. '
        'High quality, smooth motion, detailed, no watermark, no text.';
  }

  void _generate() {
    if (_prompt.text.trim().isEmpty) {
      _snack('اكتب وصف الفيديو أولًا');
      return;
    }
    setState(() => _tab = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _webKey.currentState?.openSite(_site, _fullPrompt);
    });
  }

  void _snack(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      _homePage(),
      GeneratorPage(key: _webKey),
      ToolsPage(onUsePrompt: (p) {
        _prompt.text = p;
        setState(() => _tab = 0);
      }),
      const NotesPage(),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('📦 صندوق الفيديو')),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'الرئيسية'),
          NavigationDestination(icon: Icon(Icons.movie_creation), label: 'توليد'),
          NavigationDestination(icon: Icon(Icons.build), label: 'أدوات'),
          NavigationDestination(icon: Icon(Icons.note_alt), label: 'ملاحظات'),
        ],
      ),
    );
  }

  Widget _homePage() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'اكتب فكرتك، وسيفتح التطبيق موقع التوليد داخله وينقل وصفك إليه تلقائيًا.',
          style: TextStyle(fontSize: 16, height: 1.7),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _prompt,
          minLines: 4,
          maxLines: 7,
          decoration: const InputDecoration(
            labelText: 'وصف الفيديو',
            hintText: 'مثال: ملك ذهبي معصوب العينين يجلس على عرش ذهبي، الكاميرا تبتعد ببطء...',
            alignLabelWithHint: true,
          ),
        ),
        const SizedBox(height: 14),
        const Text('الموقع', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        SegmentedButton<VideoSite>(
          segments: const [
            ButtonSegment(value: VideoSite.hailuo, label: Text('Hailuo')),
            ButtonSegment(value: VideoSite.ltx, label: Text('LTX Studio')),
          ],
          selected: {_site},
          onSelectionChanged: (s) => setState(() => _site = s.first),
        ),
        const SizedBox(height: 14),
        const Text('الأسلوب', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _styles
              .map((s) => ChoiceChip(
                    label: Text(s),
                    selected: _style == s,
                    onSelected: (_) => setState(() => _style = s),
                  ))
              .toList(),
        ),
        const SizedBox(height: 14),
        const Text('الأبعاد', style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: _ratios
              .map((r) => ChoiceChip(
                    label: Text(r),
                    selected: _ratio == r,
                    onSelected: (_) => setState(() => _ratio = r),
                  ))
              .toList(),
        ),
        const SizedBox(height: 22),
        FilledButton.icon(
          onPressed: _generate,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('توليد الفيديو'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () async {
            if (_fullPrompt.isEmpty) {
              _snack('اكتب وصف الفيديو أولًا');
              return;
            }
            await Clipboard.setData(ClipboardData(text: _fullPrompt));
            _snack('تم نسخ البرومبت كاملًا');
          },
          icon: const Icon(Icons.copy),
          label: const Text('نسخ البرومبت'),
        ),
        const SizedBox(height: 18),
        const Card(
          child: Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'ملاحظة صادقة: التوليد يتم في موقع Hailuo أو LTX، وقد يطلب الموقع تسجيل الدخول '
              'ويعطي رصيدًا مجانيًا محدودًا. التطبيق لا يطلب منك أي دفع، لكنه لا يستطيع '
              'تجاوز حدود الموقع نفسه.',
              style: TextStyle(height: 1.7),
            ),
          ),
        ),
      ],
    );
  }
}

class GeneratorPage extends StatefulWidget {
  const GeneratorPage({super.key});

  @override
  State<GeneratorPage> createState() => _GeneratorPageState();
}

class _GeneratorPageState extends State<GeneratorPage> {
  late final WebViewController _controller;
  final _manualUrl = TextEditingController();
  int _progress = 0;
  bool _started = false;
  bool _downloading = false;
  String _pendingPrompt = '';
  String? _videoUrl;
  String _status = 'اختر موقعًا من الرئيسية ثم اضغط «توليد الفيديو».';

  static const _desktopUa =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_bg)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageFinished: (_) async {
            await _injectPrompt();
            await _scanForVideo(silent: true);
          },
          onWebResourceError: (e) {
            if (mounted && e.isForMainFrame == true) {
              setState(() => _status = 'تعذر تحميل الصفحة: ${e.description}');
            }
          },
        ),
      );
  }

  Future<void> openSite(VideoSite site, String prompt) async {
    _pendingPrompt = prompt;
    await Clipboard.setData(ClipboardData(text: prompt));
    // LTX مصمم لسطح المكتب، فنطلب نسخة سطح المكتب منه.
    await _controller.setUserAgent(site == VideoSite.ltx ? _desktopUa : null);
    if (mounted) {
      setState(() {
        _started = true;
        _videoUrl = null;
        _status = 'يفتح ${site.label}... سجّل دخولك إن طلب الموقع ذلك، '
            'وسينتقل وصفك تلقائيًا إلى خانة الوصف. وهو منسوخ أيضًا، الصقه إن لم يظهر.';
      });
    }
    await _controller.loadRequest(Uri.parse(site.url));
  }

  Future<void> _injectPrompt() async {
    if (_pendingPrompt.isEmpty) return;
    final js = '''
(function(){
  var text = ${jsonEncode(_pendingPrompt)};
  var els = document.querySelectorAll('textarea, [contenteditable="true"], input[type="text"]');
  var best = null, bestScore = -1;
  els.forEach(function(el){
    var r = el.getBoundingClientRect();
    if (r.width < 80 || r.height < 20) return;
    var hint = ((el.placeholder||'') + ' ' + (el.getAttribute('aria-label')||'')).toLowerCase();
    var score = r.width * r.height / 1000;
    if (/prompt|describe|description|وصف|اكتب/.test(hint)) score += 5000;
    if (el.tagName === 'TEXTAREA') score += 2000;
    if (score > bestScore) { bestScore = score; best = el; }
  });
  if (!best) return 'not-found';
  best.focus();
  if (best.isContentEditable) {
    document.execCommand('selectAll', false, null);
    document.execCommand('insertText', false, text);
  } else {
    var proto = best.tagName === 'TEXTAREA'
      ? window.HTMLTextAreaElement.prototype
      : window.HTMLInputElement.prototype;
    var setter = Object.getOwnPropertyDescriptor(proto, 'value').set;
    setter.call(best, text);
  }
  best.dispatchEvent(new Event('input', {bubbles:true}));
  best.dispatchEvent(new Event('change', {bubbles:true}));
  return 'ok';
})()
''';
    try {
      final result = await _controller.runJavaScriptReturningResult(js);
      if (mounted && result.toString().contains('ok')) {
        setState(() => _status =
            'تم نقل وصفك إلى خانة الوصف. اضغط زر التوليد في الموقع، '
            'ثم اضغط «البحث عن الفيديو» هنا بعد ظهوره.');
      }
    } catch (_) {
      // بعض الصفحات تمنع الحقن؛ البرومبت منسوخ في الحافظة كبديل.
    }
  }

  Future<void> _scanForVideo({bool silent = false}) async {
    const js = '''
(function(){
  var urls = [];
  document.querySelectorAll('video').forEach(function(v){
    if (v.currentSrc) urls.push(v.currentSrc);
    if (v.src) urls.push(v.src);
    v.querySelectorAll('source').forEach(function(s){ if (s.src) urls.push(s.src); });
  });
  document.querySelectorAll('a[href]').forEach(function(a){
    if (/\\.(mp4|webm|mov)(\\?|#|\$)/i.test(a.href)) urls.push(a.href);
  });
  urls = urls.filter(function(u,i){ return u && u.indexOf('blob:') !== 0 && urls.indexOf(u) === i; });
  return JSON.stringify(urls);
})()
''';
    try {
      final raw = await _controller.runJavaScriptReturningResult(js);
      var text = raw.toString();
      if (text.startsWith('"') && text.endsWith('"')) {
        text = jsonDecode(text) as String;
      }
      final list = (jsonDecode(text) as List).cast<String>();
      if (!mounted) return;
      setState(() {
        _videoUrl = list.isEmpty ? null : list.first;
        if (list.isNotEmpty) {
          _status = 'وجدت فيديو في الصفحة. اضغط «تحميل الفيديو».';
        } else if (!silent) {
          _status = 'لم أجد رابط فيديو بعد. انتظر انتهاء التوليد وظهور الفيديو، ثم أعد البحث. '
              'إن كان الفيديو داخل الموقع فقط، استعمل زر التحميل في الموقع نفسه.';
        }
      });
    } catch (_) {
      if (!silent && mounted) {
        setState(() => _status = 'تعذر فحص الصفحة الآن. أعد المحاولة بعد تحميلها كاملة.');
      }
    }
  }

  Future<void> _download(String url) async {
    setState(() {
      _downloading = true;
      _status = 'جارٍ تحميل الفيديو...';
    });
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(url));
      final response = await client.send(request);
      if (response.statusCode != 200) {
        throw Exception('رمز الخادم ${response.statusCode}');
      }
      Directory? dir = await getExternalStorageDirectory();
      dir ??= await getApplicationDocumentsDirectory();
      final folder = Directory('${dir.path}/VideoBox');
      await folder.create(recursive: true);
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final ext = url.toLowerCase().contains('.webm') ? 'webm' : 'mp4';
      final file = File('${folder.path}/video_$stamp.$ext');
      // تحميل متدفق حتى لا يمتلئ رام الهاتف بفيديو كبير.
      var bytes = 0;
      final sink = file.openWrite();
      await for (final chunk in response.stream) {
        bytes += chunk.length;
        sink.add(chunk);
      }
      await sink.close();
      if (mounted) {
        setState(() => _status =
            'تم التحميل بنجاح ✅\nالمكان: ${file.path}\n'
            'الحجم: ${(bytes / 1024 / 1024).toStringAsFixed(1)} MB');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _status =
            'فشل التحميل المباشر ($e). جرّب زر التحميل داخل الموقع نفسه.');
      }
    } finally {
      client.close();
      if (mounted) setState(() => _downloading = false);
    }
  }

  @override
  void dispose() {
    _manualUrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (_progress > 0 && _progress < 100)
          LinearProgressIndicator(value: _progress / 100, color: _gold),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: Text(_status, style: const TextStyle(height: 1.6)),
        ),
        Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: _started ? () => _injectPrompt() : null,
              icon: const Icon(Icons.paste),
              label: const Text('نقل الوصف'),
            ),
            OutlinedButton.icon(
              onPressed: _started ? () => _scanForVideo() : null,
              icon: const Icon(Icons.search),
              label: const Text('البحث عن الفيديو'),
            ),
            FilledButton.icon(
              onPressed: (_videoUrl != null && !_downloading)
                  ? () => _download(_videoUrl!)
                  : null,
              icon: _downloading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.download),
              label: const Text('تحميل الفيديو'),
            ),
            IconButton(
              tooltip: 'رجوع',
              onPressed: () async {
                if (await _controller.canGoBack()) await _controller.goBack();
              },
              icon: const Icon(Icons.arrow_back),
            ),
            IconButton(
              tooltip: 'تحديث',
              onPressed: _started ? () => _controller.reload() : null,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualUrl,
                  decoration: const InputDecoration(
                    labelText: 'أو الصق رابط فيديو مباشر هنا',
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _downloading
                    ? null
                    : () {
                        final url = _manualUrl.text.trim();
                        if (url.startsWith('http')) {
                          _download(url);
                        } else {
                          setState(() => _status = 'الصق رابطًا صحيحًا يبدأ بـ http');
                        }
                      },
                child: const Text('تحميل'),
              ),
            ],
          ),
        ),
        Expanded(
          child: _started
              ? WebViewWidget(controller: _controller)
              : const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'هنا سيظهر موقع التوليد داخل التطبيق.\nارجع إلى الرئيسية، اكتب وصفك، واضغط «توليد الفيديو».',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 17, height: 1.8),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key, required this.onUsePrompt});
  final ValueChanged<String> onUsePrompt;

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  final _topic = TextEditingController();
  final _subject = TextEditingController();
  final _action = TextEditingController();
  final _place = TextEditingController();
  String _caption = '';
  String _builtPrompt = '';
  String _password = '';

  @override
  void dispose() {
    _topic.dispose();
    _subject.dispose();
    _action.dispose();
    _place.dispose();
    super.dispose();
  }

  void _makeCaption() {
    final topic = _topic.text.trim();
    if (topic.isEmpty) return;
    final words = topic
        .replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), '')
        .split(RegExp(r'\s+'))
        .where((w) => w.length > 2)
        .take(6)
        .map((w) => '#$w')
        .join(' ');
    setState(() {
      _caption = '$topic ✨\n\n'
          'ما رأيكم؟ اكتبوا لي في التعليقات 👇\n\n'
          '$words #فيديو #ريلز #اكسبلور #viral #fyp #shorts';
    });
  }

  void _buildPrompt() {
    final parts = <String>[
      if (_subject.text.trim().isNotEmpty) _subject.text.trim(),
      if (_action.text.trim().isNotEmpty) _action.text.trim(),
      if (_place.text.trim().isNotEmpty) 'in ${_place.text.trim()}',
      'cinematic lighting, smooth camera movement, ultra detailed, '
          'vertical 9:16, no watermark, no text, no logo',
    ];
    setState(() => _builtPrompt = parts.join(', '));
  }

  void _makePassword() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789!@#%*+-_';
    final random = Random.secure();
    setState(() {
      _password =
          List.generate(16, (_) => chars[random.nextInt(chars.length)]).join();
    });
  }

  Future<void> _copy(String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  Widget _resultBox(String text) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF101016),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF2C2A33)),
        ),
        child: SelectableText(text, style: const TextStyle(height: 1.7)),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('أدوات محلية تعمل بدون إنترنت',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: _goldLight)),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('✍️ كاتب الوصف والهاشتاغات',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: _topic,
                  decoration: const InputDecoration(labelText: 'موضوع الفيديو'),
                ),
                const SizedBox(height: 10),
                FilledButton(onPressed: _makeCaption, child: const Text('اصنع الوصف')),
                if (_caption.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _resultBox(_caption),
                  TextButton.icon(
                    onPressed: () => _copy(_caption, 'تم نسخ الوصف'),
                    icon: const Icon(Icons.copy),
                    label: const Text('نسخ'),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('🎬 باني البرومبتات',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                TextField(
                  controller: _subject,
                  decoration: const InputDecoration(
                      labelText: 'الشخصية / الشيء', hintText: 'a golden king with white hair'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _action,
                  decoration: const InputDecoration(
                      labelText: 'الحركة', hintText: 'walking slowly toward the camera'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _place,
                  decoration: const InputDecoration(
                      labelText: 'المكان', hintText: 'a grand golden palace'),
                ),
                const SizedBox(height: 10),
                FilledButton(onPressed: _buildPrompt, child: const Text('ابنِ البرومبت')),
                if (_builtPrompt.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _resultBox(_builtPrompt),
                  Wrap(
                    children: [
                      TextButton.icon(
                        onPressed: () => _copy(_builtPrompt, 'تم نسخ البرومبت'),
                        icon: const Icon(Icons.copy),
                        label: const Text('نسخ'),
                      ),
                      TextButton.icon(
                        onPressed: () => widget.onUsePrompt(_builtPrompt),
                        icon: const Icon(Icons.movie_creation),
                        label: const Text('استعمله في التوليد'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('🔐 مولّد كلمات السر',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                FilledButton(
                    onPressed: _makePassword, child: const Text('ولّد كلمة سر قوية')),
                if (_password.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _resultBox(_password),
                  TextButton.icon(
                    onPressed: () => _copy(_password, 'تم نسخ كلمة السر'),
                    icon: const Icon(Icons.copy),
                    label: const Text('نسخ'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _input = TextEditingController();
  List<String> _notes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() => _notes = prefs.getStringList('notes') ?? []);
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('notes', _notes);
  }

  Future<void> _add() async {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _notes = [text, ..._notes];
      _input.clear();
    });
    await _save();
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  decoration: const InputDecoration(labelText: 'فكرة فيديو أو ملاحظة جديدة'),
                  onSubmitted: (_) => _add(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(onPressed: _add, child: const Text('أضف')),
            ],
          ),
        ),
        Expanded(
          child: _notes.isEmpty
              ? const Center(child: Text('لا ملاحظات بعد. اكتب أول فكرة فيديو هنا.'))
              : ListView.builder(
                  itemCount: _notes.length,
                  itemBuilder: (context, i) => Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                    child: ListTile(
                      title: Text(_notes[i], style: const TextStyle(height: 1.6)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.redAccent),
                        onPressed: () async {
                          setState(() => _notes.removeAt(i));
                          await _save();
                        },
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
