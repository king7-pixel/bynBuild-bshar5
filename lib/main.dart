import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const Color forest = Color(0xFF123D32);
const Color darkForest = Color(0xFF092A23);
const Color gold = Color(0xFFC9A45C);
const Color pageColor = Color(0xFFFFF9EA);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const BsharQuranApp());
}

class BsharQuranApp extends StatelessWidget {
  const BsharQuranApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'قرآن كريم',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: forest),
          scaffoldBackgroundColor: const Color(0xFFF1EBDD),
        ),
        home: const QuranReader(),
      );
}

class QuranReader extends StatefulWidget {
  const QuranReader({super.key});

  @override
  State<QuranReader> createState() => _QuranReaderState();
}

class _QuranReaderState extends State<QuranReader> {
  final PageController _pageController = PageController();
  int _pageNumber = 1;
  int _bookmarkPage = 0;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final lastPage = (prefs.getInt('lastPage') ?? 1).clamp(1, 604).toInt();
    final bookmark = (prefs.getInt('bookmarkPage') ?? 0).clamp(0, 604).toInt();
    if (!mounted) return;
    setState(() {
      _pageNumber = lastPage;
      _bookmarkPage = bookmark;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(lastPage - 1);
      }
    });
  }

  Future<void> _savePage(int page) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('lastPage', page);
  }

  Future<void> _onPageChanged(int index) async {
    final page = index + 1;
    if (mounted) setState(() => _pageNumber = page);
    await _savePage(page);
  }

  Future<void> _goToPage(int value) async {
    final target = value.clamp(1, 604).toInt();
    if (_pageController.hasClients) {
      await _pageController.animateToPage(
        target - 1,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeInOut,
      );
    }
  }

  void _showPages() {
    String query = '';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: pageColor,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Directionality(
          textDirection: TextDirection.rtl,
          child: SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.84,
              child: Column(children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 18, 18, 10),
                  child: Text('الصفحات', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: forest)),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: TextField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'ابحث برقم الصفحة من 1 إلى 604',
                      prefixIcon: const Icon(Icons.search, color: forest),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                    onChanged: (value) => setSheetState(() => query = value.trim()),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  child: Row(children: [
                    Expanded(child: _quickPageAction(
                      icon: Icons.history, label: 'آخر قراءة',
                      onTap: () { Navigator.pop(sheetContext); _goToPage(_pageNumber); },
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: _quickPageAction(
                      icon: Icons.bookmark, label: 'المحفوظة',
                      onTap: () {
                        Navigator.pop(sheetContext);
                        if (_bookmarkPage > 0) { _goToPage(_bookmarkPage); }
                        else { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا توجد صفحة محفوظة بعد'))); }
                      },
                    )),
                  ]),
                ),
                Expanded(
                  child: Builder(builder: (context) {
                    final pageNumbers = List<int>.generate(604, (index) => index + 1)
                        .where((page) => query.isEmpty || page.toString().contains(query))
                        .toList();
                    if (pageNumbers.isEmpty) {
                      return const Center(child: Text('لا توجد صفحة بهذا الرقم'));
                    }
                    return GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4, childAspectRatio: 1.55, crossAxisSpacing: 8, mainAxisSpacing: 8,
                      ),
                      itemCount: pageNumbers.length,
                      itemBuilder: (context, index) {
                        final page = pageNumbers[index];
                        final selected = page == _pageNumber;
                        final bookmarked = page == _bookmarkPage;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () { Navigator.pop(sheetContext); _goToPage(page); },
                          child: Container(
                            decoration: BoxDecoration(
                              color: selected ? forest : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: bookmarked ? gold : const Color(0xFFE2D7C3), width: bookmarked ? 2 : 1),
                            ),
                            child: Stack(alignment: Alignment.center, children: [
                              Text('$page', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: selected ? Colors.white : forest)),
                              if (bookmarked) const Positioned(top: 3, left: 5, child: Icon(Icons.bookmark, size: 14, color: gold)),
                            ]),
                          ),
                        );
                      },
                    );
                  }),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickPageAction({required IconData icon, required String label, required VoidCallback onTap}) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(foregroundColor: forest, side: const BorderSide(color: gold)),
    );
  }

  void _showPageDialog() {
    final controller = TextEditingController(text: '$_pageNumber');
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          title: const Text('الانتقال إلى صفحة'),
          content: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(hintText: 'أدخل رقم الصفحة من 1 إلى 604', border: OutlineInputBorder()),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
            FilledButton(
              onPressed: () {
                final value = int.tryParse(controller.text);
                Navigator.pop(dialogContext);
                if (value != null && value >= 1 && value <= 604) {
                  _goToPage(value);
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('رقم الصفحة يجب أن يكون بين 1 و604')));
                }
              },
              child: const Text('انتقال'),
            ),
          ],
        ),
      ),
    ).then((_) => controller.dispose());
  }

  Future<void> _toggleBookmark() async {
    final next = _bookmarkPage == _pageNumber ? 0 : _pageNumber;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('bookmarkPage', next);
    if (!mounted) return;
    setState(() => _bookmarkPage = next);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(next == 0 ? 'تم حذف العلامة المرجعية' : 'تم حفظ موضع القراءة')),
    );
  }

  @override
  Widget build(BuildContext context) => Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: AppBar(
            backgroundColor: darkForest,
            foregroundColor: Colors.white,
            centerTitle: true,
            title: const Column(children: [
              Text('قرآن كريم', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 19)),
              Text('تطوير وبرمجة BSHAR', style: TextStyle(color: gold, fontSize: 11)),
            ]),
            actions: [IconButton(tooltip: 'الصفحات والبحث', onPressed: _showPages, icon: const Icon(Icons.grid_view_rounded))],
          ),
          body: Column(children: [
            Container(
              color: forest,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                const Icon(Icons.auto_stories, color: gold, size: 20),
                const SizedBox(width: 9),
                const Expanded(child: Text('مصحف المدينة المنورة • صور الصفحات الأصلية', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600))),
                Text('$_pageNumber / 604', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ]),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: 604,
                onPageChanged: _onPageChanged,
                itemBuilder: (context, index) {
                  final page = index + 1;
                  return Container(
                    margin: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: pageColor,
                      border: Border.all(color: gold, width: 1.2),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 8, offset: Offset(0, 2))],
                    ),
                    child: Image.asset(
                      'assets/mushaf/$page.png',
                      fit: BoxFit.contain,
                      filterQuality: FilterQuality.high,
                      errorBuilder: (_, __, ___) => const Center(
                        child: Text('تعذر عرض صورة الصفحة. أعد بناء التطبيق من GitHub Actions.', textAlign: TextAlign.center),
                      ),
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              decoration: const BoxDecoration(color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]),
              child: SafeArea(
                top: false,
                child: Row(children: [
                  IconButton(tooltip: 'الصفحة السابقة', onPressed: _pageNumber > 1 ? () => _goToPage(_pageNumber - 1) : null, icon: const Icon(Icons.chevron_right)),
                  Expanded(child: Slider(value: _pageNumber.toDouble(), min: 1, max: 604, divisions: 603, activeColor: forest, onChanged: (v) => _goToPage(v.round()))),
                  IconButton(tooltip: 'الصفحة التالية', onPressed: _pageNumber < 604 ? () => _goToPage(_pageNumber + 1) : null, icon: const Icon(Icons.chevron_left)),
                  IconButton(tooltip: 'حفظ موضع القراءة', onPressed: _toggleBookmark, icon: Icon(_bookmarkPage == _pageNumber ? Icons.bookmark : Icons.bookmark_border, color: _bookmarkPage == _pageNumber ? gold : forest)),
                  IconButton(tooltip: 'رقم الصفحة', onPressed: _showPageDialog, icon: const Icon(Icons.find_in_page, color: forest)),
                ]),
              ),
            ),
          ]),
        ),
      );
}
