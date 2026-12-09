/// App menu text in English and Hindi. Tags and categories stay English
/// (as agreed); a few common category names also get a Hindi label.
class S {
  final bool hi;
  const S(this.hi);

  String _t(String en, String hiText) => hi ? hiText : en;

  String get appName => _t('Granthalaya', 'ग्रन्थालय');
  String get home => _t('Home', 'मुख्य');
  String get browse => _t('Browse', 'सूची');
  String get search => _t('Search', 'खोज');
  String get myBooks => _t('My Books', 'मेरी पुस्तकें');
  String get settings => _t('Settings', 'सेटिंग्स');
  String get continueReading => _t('Continue reading', 'पढ़ना जारी रखें');
  String get recentlyAdded => _t('New in the library', 'नई पुस्तकें');
  String get categories => _t('Subjects', 'विषय');
  String get languages => _t('Languages', 'भाषाएँ');
  String get authors => _t('Authors', 'लेखक');
  String get allBooks => _t('All books', 'सभी पुस्तकें');
  String get seeAll => _t('See all', 'सभी देखें');
  String get searchHint => _t('Search books or authors… gita / गीता', 'पुस्तक या लेखक खोजें… गीता / gita');
  String get noResults => _t('No books found', 'कोई पुस्तक नहीं मिली');
  String get read => _t('Read', 'पढ़ें');
  String get resume => _t('Continue', 'जारी रखें');
  String get author => _t('Author', 'लेखक');
  String get language => _t('Language', 'भाषा');
  String get category => _t('Category', 'श्रेणी');
  String get tags => _t('Tags', 'टैग');
  String get pages => _t('pages', 'पृष्ठ');
  String get pagesLabel => _t('Pages', 'पृष्ठ');
  String get year => _t('Year', 'वर्ष');
  String get page => _t('Page', 'पृष्ठ');
  String get bookmarks => _t('Bookmarks', 'बुकमार्क');
  String get addBookmark => _t('Bookmark this page', 'इस पृष्ठ को बुकमार्क करें');
  String get bookmarkAdded => _t('Bookmark added', 'बुकमार्क जोड़ा गया');
  String get noBookmarks => _t(
    'No bookmarks yet. Tap the bookmark icon while reading.',
    'अभी कोई बुकमार्क नहीं। पढ़ते समय बुकमार्क चिह्न दबाएँ।',
  );
  String get noReading => _t('Books you open will appear here.', 'आप जो पुस्तकें खोलेंगे, वे यहाँ दिखेंगी।');
  String get history => _t('Reading history', 'पढ़ने का इतिहास');
  String get appLanguage => _t('App language', 'ऐप की भाषा');
  String get theme => _t('Theme', 'थीम');
  String get themeSystem => _t('Same as phone', 'फ़ोन जैसा');
  String get themeLight => _t('Light', 'हल्का');
  String get themeDark => _t('Dark', 'गहरा');
  String get clearCache => _t('Clear downloaded book cache', 'पुस्तकों का कैश हटाएँ');
  String get cacheCleared => _t('Cache cleared', 'कैश हटाया गया');
  String get about => _t('About', 'परिचय');
  String get aboutText => _t(
    'A free library of books on Indian spiritual traditions and Ayurveda. No ads, no sign-in needed to read.',
    'भारतीय आध्यात्मिक परम्परा और आयुर्वेद की पुस्तकों का निःशुल्क पुस्तकालय। कोई विज्ञापन नहीं, पढ़ने के लिए लॉगिन की आवश्यकता नहीं।',
  );
  String get sampleNotice =>
      _t('Sample library: real books will be added soon.', 'नमूना पुस्तकालय: असली पुस्तकें जल्द जोड़ी जाएँगी।');
  String get couldNotOpen => _t(
    'Could not open this book. Check your internet connection and try again.',
    'पुस्तक नहीं खुल सकी। इंटरनेट कनेक्शन जाँचकर फिर प्रयास करें।',
  );
  String get noBooksYet =>
      _t('Books are being added. Please check back soon.', 'पुस्तकें जोड़ी जा रही हैं। कृपया कुछ समय बाद देखें।');
  String get retry => _t('Try again', 'फिर प्रयास करें');
  String get goToPage => _t('Go to page', 'पृष्ठ पर जाएँ');
  String get filter => _t('Filter', 'फ़िल्टर');
  String get all => _t('All', 'सभी');
  String get translator => _t('Translation / edition', 'अनुवाद / संपादन');
  String get source => _t('Source', 'स्रोत');
  String get otherBooks => _t('Other books', 'अन्य पुस्तकें');
  String get subject => _t('Subject', 'विषय');
  String get welcomeTagline => 'आयुर्वेद, वेदान्त और भारतीय ज्ञान की निःशुल्क पुस्तकें';
  String get welcomeTaglineEn => 'Free books of Ayurveda, Vedanta and Indian wisdom';
  String get chooseLanguage => 'Choose app language · ऐप की भाषा चुनें';
  String get welcomeNote => 'No sign-up needed. You can change this later in Settings.';
  String nBooks(int n) => hi ? '$n पुस्तकें' : (n == 1 ? '1 book' : '$n books');

  String language_(String l) =>
      !hi ? l : const {'Hindi': 'हिंदी', 'Sanskrit': 'संस्कृत', 'English': 'अंग्रेज़ी'}[l] ?? l;

  String category_(String c) => !hi
      ? c
      : const {
              'Vedas & Upanishads': 'वेद एवं उपनिषद्',
              'Bhagavad Gita': 'भगवद्गीता',
              'Yoga': 'योग',
              'Ayurveda': 'आयुर्वेद',
              'Epics & Puranas': 'इतिहास एवं पुराण',
              'Bhakti & Stotras': 'भक्ति एवं स्तोत्र',
              'Vedanta': 'वेदान्त',
            }[c] ??
            c;
}
