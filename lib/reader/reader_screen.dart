import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:provider/provider.dart';

import '../state/app_state.dart';

/// The PDF reader. Remembers the page you are on, supports bookmarks,
/// pinch-zoom, and a night mode that inverts page colours.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.bookId, this.initialPage = 1});
  final String bookId;
  final int initialPage;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _controller = PdfViewerController();
  int _page = 1;
  int _pageCount = 0;
  bool _night = false;
  bool _chrome = true;
  int _reloadKey = 0;

  @override
  void initState() {
    super.initState();
    _page = widget.initialPage;
  }

  Future<void> _goToPageDialog() async {
    final s = context.read<AppState>().s;
    final ctrl = TextEditingController(text: '$_page');
    final n = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.goToPage),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(suffixText: '/ $_pageCount'),
          onSubmitted: (v) => Navigator.pop(ctx, int.tryParse(v)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, int.tryParse(ctrl.text)), child: const Text('OK')),
        ],
      ),
    );
    if (n != null && n >= 1 && n <= _pageCount) {
      await _controller.goToPage(pageNumber: n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final book = app.bookById(widget.bookId);
    if (book == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(s.noResults)),
      );
    }

    final params = PdfViewerParams(
      backgroundColor: _night ? const Color(0xFF121212) : const Color(0xFFEDE6DA),
      onViewerReady: (doc, ctrl) => setState(() => _pageCount = doc.pages.length),
      onPageChanged: (p) {
        if (p == null) return;
        setState(() => _page = p);
        app.recordProgress(book.id, p);
      },
      errorBannerBuilder: (ctx, error, st, ref) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(s.couldNotOpen, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: () => setState(() => _reloadKey++), child: Text(s.retry)),
            ],
          ),
        ),
      ),
      loadingBannerBuilder: (ctx, done, total) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(value: total == null || total == 0 ? null : done / total),
            if (total != null && total > 0) ...[
              const SizedBox(height: 12),
              Text('${(done / 1048576).toStringAsFixed(1)} / ${(total / 1048576).toStringAsFixed(1)} MB'),
            ],
          ],
        ),
      ),
      onGeneralTap: (ctx, ctrl, details) {
        if (details.type == PdfViewerGeneralTapType.tap) setState(() => _chrome = !_chrome);
        return false;
      },
    );

    final key = ValueKey('${book.id}-$_reloadKey');
    Widget viewer = book.fileUrl.startsWith('asset:')
        ? PdfViewer.asset(
            book.fileUrl.substring(6),
            key: key,
            controller: _controller,
            params: params,
            initialPageNumber: widget.initialPage,
          )
        : PdfViewer.uri(
            Uri.parse(book.fileUrl),
            key: key,
            controller: _controller,
            params: params,
            initialPageNumber: widget.initialPage,
            preferRangeAccess: true,
          );

    if (_night) {
      // Invert colours: white page -> dark page, black text -> light text.
      viewer = ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          -0.9, 0, 0, 0, 240, //
          0, -0.9, 0, 0, 235,
          0, 0, -0.9, 0, 225,
          0, 0, 0, 1, 0,
        ]),
        child: viewer,
      );
    }

    final marked = app.isBookmarked(book.id, _page);
    return Scaffold(
      appBar: _chrome
          ? AppBar(
              title: Text(book.displayTitle(app.hindiUi), maxLines: 1, overflow: TextOverflow.ellipsis),
              actions: [
                IconButton(
                  tooltip: 'Night',
                  icon: Icon(_night ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
                  onPressed: () => setState(() => _night = !_night),
                ),
                IconButton(
                  tooltip: s.addBookmark,
                  icon: Icon(marked ? Icons.bookmark : Icons.bookmark_add_outlined),
                  onPressed: () {
                    app.toggleBookmark(book.id, _page);
                    if (!marked) {
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('${s.bookmarkAdded} · ${s.page} $_page'),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                    }
                  },
                ),
              ],
            )
          : null,
      body: SafeArea(top: !_chrome, child: viewer),
      bottomNavigationBar: _chrome && _pageCount > 0
          ? SafeArea(
              child: Container(
                height: 56,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    TextButton(onPressed: _goToPageDialog, child: Text('${s.page} $_page / $_pageCount')),
                    Expanded(
                      child: Slider(
                        value: _page.clamp(1, _pageCount).toDouble(),
                        min: 1,
                        max: _pageCount.toDouble() < 2 ? 2 : _pageCount.toDouble(),
                        onChanged: (v) => setState(() => _page = v.round()),
                        onChangeEnd: (v) => _controller.goToPage(pageNumber: v.round()),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }
}
