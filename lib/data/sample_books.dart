import '../models/book.dart';
import '../models/subject.dart';

/// Placeholder catalogue used until real storage (Supabase + R2) is connected.
/// Every book opens the same bundled sample PDF.
const sampleFile = 'asset:assets/sample/sample_book.pdf';

const defaultCategories = [
  'Vedas & Upanishads',
  'Bhagavad Gita',
  'Yoga',
  'Ayurveda',
  'Epics & Puranas',
  'Bhakti & Stotras',
  'Vedanta',
];

/// Hindi names for the starting subjects.
const defaultCategoryHi = {
  'Vedas & Upanishads': 'वेद एवं उपनिषद्',
  'Bhagavad Gita': 'भगवद्गीता',
  'Yoga': 'योग',
  'Ayurveda': 'आयुर्वेद',
  'Epics & Puranas': 'इतिहास एवं पुराण',
  'Bhakti & Stotras': 'भक्ति एवं स्तोत्र',
  'Vedanta': 'वेदान्त',
};

/// The starting subject tree for the sample library, with a few branches
/// to show how the tree works.
List<Subject> get defaultSubjects => [
  for (var i = 0; i < defaultCategories.length; i++)
    Subject(
      id: 's${i + 1}',
      nameEn: defaultCategories[i],
      nameHi: defaultCategoryHi[defaultCategories[i]] ?? '',
      tags: [defaultCategories[i]],
      sort: i + 1,
    ),
  const Subject(
    id: 's4a',
    parentId: 's4',
    nameEn: 'Classical texts',
    nameHi: 'शास्त्रीय ग्रन्थ',
    tags: ['Classical'],
    sort: 1,
  ),
  const Subject(id: 's4b', parentId: 's4', nameEn: 'Herbs', nameHi: 'जड़ी-बूटी', tags: ['Herbs'], sort: 2),
  const Subject(id: 's5a', parentId: 's5', nameEn: 'Ramayana', nameHi: 'रामायण', tags: ['Ramayana'], sort: 1),
];

const defaultLanguages = ['Hindi', 'Sanskrit', 'English'];

final List<Book> sampleBooks = [
  _b(
    '1',
    'Bhagavad Gita (with Hindi translation)',
    'श्रीमद्भगवद्गीता',
    'Ved Vyasa',
    'वेदव्यास',
    'Sanskrit',
    'Bhagavad Gita',
    ['Scripture', 'Translation'],
    1,
  ),
  _b('2', 'Charaka Samhita', 'चरक संहिता', 'Acharya Charaka', 'आचार्य चरक', 'Sanskrit', 'Ayurveda', [
    'Classical',
    'Medicine',
  ], 2),
  _b('3', 'Sushruta Samhita', 'सुश्रुत संहिता', 'Acharya Sushruta', 'आचार्य सुश्रुत', 'Sanskrit', 'Ayurveda', [
    'Classical',
    'Surgery',
  ], 3),
  _b('4', 'Ashtanga Hridayam', 'अष्टाङ्गहृदयम्', 'Vagbhata', 'वाग्भट', 'Sanskrit', 'Ayurveda', ['Classical'], 4),
  _b('5', 'Bhavaprakasha', 'भावप्रकाश', 'Bhavamishra', 'भावमिश्र', 'Hindi', 'Ayurveda', ['Herbs', 'Commentary'], 5),
  _b('6', 'Yoga Sutras of Patanjali', 'पातञ्जल योगसूत्र', 'Maharshi Patanjali', 'महर्षि पतञ्जलि', 'Sanskrit', 'Yoga', [
    'Sutra',
    'Philosophy',
  ], 6),
  _b('7', 'Hatha Yoga Pradipika', 'हठयोग प्रदीपिका', 'Swami Swatmarama', 'स्वामी स्वात्माराम', 'Hindi', 'Yoga', [
    'Practice',
  ], 7),
  _b('8', 'Raja Yoga', 'राज योग', 'Swami Vivekananda', 'स्वामी विवेकानन्द', 'English', 'Yoga', ['Lectures'], 8),
  _b('9', 'Isha Upanishad', 'ईशावास्योपनिषद्', 'Traditional', 'पारम्परिक', 'Sanskrit', 'Vedas & Upanishads', [
    'Upanishad',
  ], 9),
  _b('10', 'Katha Upanishad', 'कठोपनिषद्', 'Traditional', 'पारम्परिक', 'Hindi', 'Vedas & Upanishads', [
    'Upanishad',
    'Commentary',
  ], 10),
  _b('11', 'Ramcharitmanas', 'श्रीरामचरितमानस', 'Goswami Tulsidas', 'गोस्वामी तुलसीदास', 'Hindi', 'Epics & Puranas', [
    'Ramayana',
    'Poetry',
  ], 11),
  _b('12', 'Sundar Kand', 'सुन्दरकाण्ड', 'Goswami Tulsidas', 'गोस्वामी तुलसीदास', 'Hindi', 'Epics & Puranas', [
    'Ramayana',
    'Path',
  ], 12),
  _b('13', 'Hanuman Chalisa', 'हनुमान चालीसा', 'Goswami Tulsidas', 'गोस्वामी तुलसीदास', 'Hindi', 'Bhakti & Stotras', [
    'Stotra',
    'Path',
  ], 13),
  _b('14', 'Vishnu Sahasranama', 'विष्णु सहस्रनाम', 'Ved Vyasa', 'वेदव्यास', 'Sanskrit', 'Bhakti & Stotras', [
    'Stotra',
  ], 14),
  _b(
    '15',
    'Narada Bhakti Sutra',
    'नारद भक्ति सूत्र',
    'Devarshi Narada',
    'देवर्षि नारद',
    'Sanskrit',
    'Bhakti & Stotras',
    ['Sutra'],
    15,
  ),
  _b('16', 'Vivekachudamani', 'विवेकचूडामणि', 'Adi Shankaracharya', 'आदि शंकराचार्य', 'Sanskrit', 'Vedanta', [
    'Advaita',
  ], 16),
  _b('17', 'Atma Bodha', 'आत्मबोध', 'Adi Shankaracharya', 'आदि शंकराचार्य', 'English', 'Vedanta', [
    'Advaita',
    'Translation',
  ], 17),
  _b('18', 'Practical Vedanta', 'व्यावहारिक वेदान्त', 'Swami Vivekananda', 'स्वामी विवेकानन्द', 'English', 'Vedanta', [
    'Lectures',
  ], 18),
];

Book _b(String id, String en, String hi, String aEn, String aHi, String lang, String cat, List<String> tags, int day) =>
    Book(
      id: id,
      titleEn: en,
      titleHi: hi,
      authorEn: aEn,
      authorHi: aHi,
      language: lang,
      category: cat,
      tags: [cat, ...tags],
      description: 'Placeholder entry. The real scanned book will be added from the admin panel.',
      fileUrl: sampleFile,
      pages: 12,
      addedAt: DateTime(2026, 11, day),
    );
