import 'package:flutter/widgets.dart';

import '../enums/app_enums.dart';
import 'app_language_provider.dart';

class AppLocalizations {
  const AppLocalizations(this.language);

  final AppLanguage language;

  bool get isBurmese => language == AppLanguage.burmese;

  String _t(String english, String burmese) => isBurmese ? burmese : english;

  String get appTitle => _t(
    'MyanNihongo - Learn Burmese to Japanese',
    'MyanNihongo - မြန်မာမှ ဂျပန်စာ လေ့လာရန်',
  );
  String get appTagline =>
      _t('Learn Burmese to Japanese', 'မြန်မာမှ ဂျပန်စာ လေ့လာပါ');
  String get appInitializationFailed =>
      _t('App Initialization Failed', 'အက်ပ် စတင်မှု မအောင်မြင်ပါ');
  String get appInitializationErrorMessage => _t(
    'An error occurred while starting the app.\n\nPlease try restarting the application.',
    'အက်ပ် စတင်စဉ် ပြဿနာတစ်ခု ဖြစ်ပွားခဲ့သည်။\n\nအက်ပ်ကို ပြန်စတင်ကြည့်ပါ။',
  );
  String errorDetails(String error) =>
      _t('Error details: $error', 'အမှား အသေးစိတ်: $error');

  String get switchToBurmese => 'Switch to Burmese';
  String get switchToEnglish =>
      _t('Switch to English', 'အင်္ဂလိပ်သို့ ပြောင်းရန်');
  String get languageToggleLabel => isBurmese ? 'EN' : 'မြန်';
  String get languageToggleTooltip =>
      isBurmese ? switchToEnglish : switchToBurmese;
  String themeToggleTooltip(bool isDark) => isDark
      ? _t('Switch to light theme', 'အလင်း အပြင်အဆင်သို့ ပြောင်းရန်')
      : _t('Switch to dark theme', 'အမှောင် အပြင်အဆင်သို့ ပြောင်းရန်');

  String get back => _t('Back', 'နောက်သို့');
  String get close => _t('Close', 'ပိတ်မည်');
  String get cancel => _t('Cancel', 'မလုပ်တော့ပါ');
  String get clear => _t('Clear', 'ရှင်းမည်');
  String get save => _t('Save', 'သိမ်းမည်');
  String get saved => _t('Saved', 'သိမ်းပြီး');
  String get saving => _t('Saving', 'သိမ်းနေသည်');
  String get copy => _t('Copy', 'ကူးယူရန်');
  String get retry => _t('Retry', 'ပြန်လုပ်ရန်');
  String get finish => _t('Finish', 'ပြီးဆုံးရန်');
  String get done => _t('Done', 'ပြီးပြီ');
  String get next => _t('Next', 'ရှေ့သို့');
  String get previousShort => _t('Prev', 'နောက်');
  String get active => _t('Active', 'လက်ရှိ');
  String get inactive => _t('Inactive', 'မလှုပ်ရှား');
  String get today => _t('Today', 'ယနေ့');
  String get todayUpper => _t('TODAY', 'ယနေ့');
  String get selected => _t('Selected', 'ရွေးထား');
  String get locked => _t('Locked', 'သော့ခတ်ထား');
  String get loadingWords => _t('Loading words', 'စကားလုံးများ တင်နေသည်');
  String get loadingWordsEllipsis =>
      _t('Loading words...', 'စကားလုံးများ တင်နေသည်...');
  String get noWordsYet => _t('No words yet', 'စကားလုံး မရှိသေးပါ');
  String get wordFallback => _t('word', 'စကားလုံး');
  String get all => _t('All', 'အားလုံး');
  String get allLevels => _t('All Levels', 'အဆင့်အားလုံး');
  String get chooseLevel => _t('Choose Level', 'အဆင့် ရွေးရန်');
  String get questions => _t('Questions', 'မေးခွန်း');
  String get available => _t('Available', 'ရနိုင်သည်');
  String get coverage => _t('Coverage', 'ပါဝင်မှု');
  String get mode => _t('Mode', 'နည်းလမ်း');
  String get audio => _t('Audio', 'အသံ');
  String get accuracy => _t('Accuracy', 'မှန်ကန်မှု');
  String get passingScore => _t('Passing score', 'အောင်မှတ်');
  String get status => _t('Status', 'အခြေအနေ');
  String get jlptLevel => _t('JLPT Level', 'JLPT အဆင့်');
  String get accuracyRate => _t('Accuracy Rate', 'မှန်ကန်မှုနှုန်း');
  String get meaningUnavailable =>
      _t('Meaning unavailable', 'အဓိပ္ပါယ် မရရှိနိုင်ပါ');

  String get wordOfTheDay => _t('Word of the Day', 'ယနေ့ စကားလုံး');
  String get studyActivity => _t('Study Activity', 'လေ့လာမှု မှတ်တမ်း');
  String get continueJapanese => _t('Continue Japanese', 'ဂျပန်စာ ဆက်လေ့လာပါ');
  String get studyJapanese => _t('Study Japanese', 'ဂျပန်စာ လေ့လာပါ');
  String get continueJapaneseSubtitle => _t(
    'Pick up exactly where your last unit stopped.',
    'နောက်ဆုံးရပ်ထားသော ယူနစ်မှ ဆက်လေ့လာပါ။',
  );
  String get studyJapaneseSubtitle => _t(
    'Build vocabulary with one focused session at a time.',
    'တစ်ကြိမ်လျှင် စကားလုံးအစုတစ်ခုကို အာရုံစိုက်လေ့လာပါ။',
  );
  String get continueLabel => _t('Continue', 'ဆက်လေ့လာမည်');
  String wordsRangeLevel({
    required int start,
    required int end,
    required String level,
  }) => _t('$level · $start-$end', '$level · $start-$end');
  String greetingForHour(int hour) {
    if (hour < 12) return _t('Good morning', 'မင်္ဂလာနံနက်ခင်းပါ');
    if (hour < 17) return _t('Good afternoon', 'မင်္ဂလာနေ့လယ်ခင်းပါ');
    return _t('Good evening', 'မင်္ဂလာညနေခင်းပါ');
  }

  String get startLearning => _t('Start Learning', 'စတင်လေ့လာရန်');
  String get learnVocabulary => _t('Learn vocabulary', 'စကားလုံး လေ့လာမည်');
  String get startNextWordSet =>
      _t('Start the next unit', 'နောက်ယူနစ် စတင်မည်');
  String get practice => _t('Practice', 'လေ့ကျင့်ရန်');
  String get takeQuiz => _t('Take a Quiz', 'ဉာဏ်စမ်းမေးခွန်းဖြေမည်');
  String get takeAQuiz => _t('Take a quiz', 'ဉာဏ်စမ်းမေးခွန်းဖြေမည်');
  String get testMeaningReading =>
      _t('Test meaning and reading', 'အဓိပ္ပါယ်နှင့် ဖတ်ပုံ စစ်မည်');
  String get practiceListening =>
      _t('Practice Listening', 'နားထောင်မှု လေ့ကျင့်မည်');
  String get trainYourEar => _t('Train your ear', 'နားစွမ်းရည် လေ့ကျင့်မည်');
  String get savedWords => _t('Saved Words', 'သိမ်းထားသော စကားလုံးများ');
  String get savedWordsRowTitle => _t('Saved words', 'သိမ်းထားသော စကားလုံး');
  String get openYourVocabulary =>
      _t('Open your vocabulary', 'သင်၏ စကားလုံးစာရင်း ဖွင့်မည်');
  String get loadingTodaysWord =>
      _t('Loading today\'s word', 'ယနေ့စကားလုံး တင်နေသည်');
  String get syncingVocabularyData =>
      _t('Syncing vocabulary data...', 'စကားလုံးဒေတာ ကိုက်ညှိနေသည်...');
  String get unableToLoadTodaysWord =>
      _t('Unable to load today\'s word.', 'ယနေ့စကားလုံး တင်မရပါ။');
  String get vocabularyAfterSync => _t(
    'Vocabulary will appear after sync.',
    'ကိုက်ညှိပြီးပါက စကားလုံး ပေါ်လာပါမည်။',
  );
  String get weeklyStudyMap => _t('Weekly study map', 'အပတ်စဉ် လေ့လာမှုမြေပုံ');
  String get activityPastFourWeeks => _t(
    'Your activity over the past 4 weeks',
    'ပြီးခဲ့သည့် ၄ ပတ်အတွင်း လေ့လာမှု',
  );
  String _convertToBurmeseDigits(int number) {
    const burmese = ['၀', '၁', '၂', '၃', '၄', '၅', '၆', '၇', '၈', '၉'];
    return number
        .toString()
        .split('')
        .map((digit) => burmese[int.parse(digit)])
        .join('');
  }

  String activeDaysLabel(int activeDays) => isBurmese
      ? '${_convertToBurmeseDigits(activeDays)} / ၂၈ ရက်'
      : '$activeDays / 28 days';
  List<String> get weekdayShortLabels => const [
    'MON',
    'TUE',
    'WED',
    'THU',
    'FRI',
    'SAT',
    'SUN',
  ];

  String get studyVocabulary => _t('Study Vocabulary', 'စကားလုံး လေ့လာရန်');
  String get currentStudyLevel =>
      _t('Current study level', 'လက်ရှိ လေ့လာနေသော အဆင့်');
  String get selectedStudyLevel =>
      _t('Selected study level', 'ရွေးထားသော လေ့လာမှုအဆင့်');
  String get studied => _t('Studied', 'လေ့လာပြီး');
  String get remaining => _t('Remaining', 'ကျန်သည်');
  String get complete => _t('Complete', 'ပြီးစီးမှု');
  String studiedOutOfTotalWords({
    required int studiedWords,
    required String totalWords,
  }) => _t(
    '$studiedWords / $totalWords words',
    '$studiedWords / $totalWords စကားလုံး',
  );
  String streakLabel(int streak) => _t(
    '$streak ${streak == 1 ? 'day' : 'days'} streak',
    '$streak ရက် ဆက်တိုက်',
  );
  String get wordSets => _t('Units', 'ယူနစ်များ');
  String wordSetsWithChapters(int chapters) => _t(
    'Units · $chapters ${chapters == 1 ? 'chapter' : 'chapters'}',
    'ယူနစ်များ · အခန်း ${_convertToBurmeseDigits(chapters)} ခု',
  );
  String get completeEachSet => _t(
    'Complete each unit to unlock the next one.',
    'ယူနစ်တစ်ခုစီ ပြီးအောင်လုပ်ပြီး နောက်တစ်ခု ဖွင့်ပါ။',
  );
  String chapterTitle(int chapterNumber) =>
      _t('Chapter $chapterNumber', 'အခန်း $chapterNumber');
  String chapterCompletedSubtitle({
    required int startWord,
    required int endWord,
    required int completedSets,
  }) => _t(
    'Words $startWord-$endWord · $completedSets units done',
    'စကားလုံး ${_convertToBurmeseDigits(startWord)}-${_convertToBurmeseDigits(endWord)} · ယူနစ် ${_convertToBurmeseDigits(completedSets)} ခု ပြီးပြီ',
  );
  String chapterActiveSubtitle({
    required int startWord,
    required int endWord,
    required int completedSets,
    required int totalSets,
  }) => _t(
    'Words $startWord-$endWord',
    'စကားလုံး ${_convertToBurmeseDigits(startWord)}-${_convertToBurmeseDigits(endWord)}',
  );
  String chapterLockedSubtitle() => locked;
  String chapterPendingSubtitle({
    required int startWord,
    required int endWord,
    required int totalSets,
  }) => _t(
    'Words $startWord-$endWord · $totalSets units',
    'စကားလုံး ${_convertToBurmeseDigits(startWord)}-${_convertToBurmeseDigits(endWord)} · ယူနစ် ${_convertToBurmeseDigits(totalSets)} ခု',
  );
  String setTitle({
    required int setNumber,
    required int startWord,
    required int endWord,
  }) => _t(
    'Unit $setNumber · $startWord-$endWord',
    'ယူနစ် ${_convertToBurmeseDigits(setNumber)} · ${_convertToBurmeseDigits(startWord)}-${_convertToBurmeseDigits(endWord)}',
  );
  String get unlockPreviousSet => _t(
    'Complete previous unit to unlock this one',
    'ဤယူနစ်ကိုဖွင့်ရန် ယခင်ယူနစ်ကို ပြီးအောင်လုပ်ပါ',
  );
  String levelSubtitle(String level) => switch (level) {
    'N4' => _t('Elementary', 'အခြေခံ'),
    'N3' => _t('Intermediate', 'အလယ်အလတ်'),
    'N2' => _t('Upper-int', 'အထက်တန်း'),
    'N1' => _t('Advanced', 'အဆင့်မြင့်'),
    _ => _t('Beginner', 'စတင်သူ'),
  };
  String levelTabDescription(String code) => switch (code) {
    'N5' => _t('Start', 'စ'),
    'N4' => _t('Basic', 'အခြေ'),
    'N3' => _t('Middle', 'လယ်'),
    'N2' => _t('Upper', 'မြင့်'),
    'N1' => _t('Expert', 'ကျွမ်း'),
    _ => code,
  };
  String listeningLevelTabDescription(String code) => switch (code) {
    'N5' => _t('Beg', 'စ'),
    'N4' => _t('Elem', 'အခြေ'),
    'N3' => _t('Mid', 'လယ်'),
    'N2' => _t('Adv', 'မြင့်'),
    'N1' => _t('Pro', 'ကျွမ်း'),
    _ => code,
  };
  String quizLevelTabDescription(JlptLevel? level) => switch (level) {
    null => _t('Mix', 'ရော'),
    JlptLevel.n5 => _t('Beg', 'စ'),
    JlptLevel.n4 => _t('Elem', 'အခြေ'),
    JlptLevel.n3 => _t('Mid', 'လယ်'),
    JlptLevel.n2 => _t('Adv', 'မြင့်'),
    JlptLevel.n1 => _t('Pro', 'ကျွမ်း'),
  };

  String get vocabularyQuizUpper => _t('VOCABULARY QUIZ', 'စကားလုံး မေးခွန်း');
  String get testType => _t('Test Type', 'မေးခွန်း အမျိုးအစား');
  String get checkingVocabulary =>
      _t('Checking vocabulary', 'စကားလုံးများ စစ်နေသည်');
  String get testWordsLoading => _t(
    'Test words are loading in the background.',
    'မေးခွန်းစကားလုံးများ နောက်ခံတွင် တင်နေသည်။',
  );
  String get couldNotLoadTestWords =>
      _t('Could not load test words', 'မေးခွန်းစကားလုံးများ တင်မရပါ');
  String get tryAnotherLevel => _t(
    'Try another level or come back in a moment.',
    'အခြားအဆင့်ကို စမ်းပါ သို့မဟုတ် ခဏနေ ပြန်လာပါ။',
  );
  String questionOfWords({
    required int questionCount,
    required int totalWords,
  }) => _t(
    '$questionCount of $totalWords words',
    '$totalWords စကားလုံးထဲမှ $questionCount',
  );
  String get kanji => _t('Kanji', 'ခန်းဂျိ');
  String get hiragana => _t('Hiragana', 'ဟိရဂန');
  String quizTypeShortLabel(QuizType type) =>
      type == QuizType.kanjiToHiragana ? kanji : hiragana;
  String quizTypeDisplayName(QuizType type) => type == QuizType.kanjiToHiragana
      ? _t('Kanji to Hiragana', 'ခန်းဂျိမှ ဟိရဂန')
      : _t('Hiragana to Kanji', 'ဟိရဂနမှ ခန်းဂျိ');
  String quizTypeDescription(QuizType type) => type == QuizType.kanjiToHiragana
      ? _t(
          'Choose the correct hiragana reading for the given kanji',
          'ပေးထားသော ခန်းဂျိအတွက် မှန်ကန်သော ဟိရဂနဖတ်ပုံကို ရွေးပါ',
        )
      : _t(
          'Choose the correct kanji for the given hiragana',
          'ပေးထားသော ဟိရဂနအတွက် မှန်ကန်သော ခန်းဂျိကို ရွေးပါ',
        );
  String get startTest => _t('Start Test', 'မေးခွန်း စတင်ရန်');
  String get loadingTest => _t('Loading test...', 'မေးခွန်း တင်နေသည်...');
  String get noVocabularyAvailable =>
      _t('No vocabulary available', 'စကားလုံး မရရှိနိုင်ပါ');
  String get questionCount => _t('Question Count', 'မေးခွန်း အရေအတွက်');
  String wordsAvailable(int count) =>
      _t('$count words available', '$count စကားလုံး ရနိုင်သည်');
  String noVocabularyAvailableFor(String levelText) => _t(
    'No vocabulary available for $levelText.',
    '$levelText အတွက် စကားလုံး မရှိပါ။',
  );

  String get listeningPracticeUpper =>
      _t('LISTENING PRACTICE', 'နားထောင်မှု လေ့ကျင့်ခြင်း');
  String get listenAndChoose => _t('Listen and choose', 'နားထောင်ပြီး ရွေးပါ');
  String get listeningWordsLoading => _t(
    'Listening words are loading in the background.',
    'နားထောင်မှုစကားလုံးများ နောက်ခံတွင် တင်နေသည်။',
  );
  String get couldNotLoadListeningWords =>
      _t('Could not load listening words', 'နားထောင်မှုစကားလုံးများ တင်မရပါ');
  String get noListeningWordsYet =>
      _t('No listening words yet', 'နားထောင်ရန် စကားလုံး မရှိသေးပါ');
  String noListeningWordsForLevel(String level) => _t(
    '$level does not have words with meanings ready for listening practice.',
    '$level တွင် နားထောင်မှုလေ့ကျင့်ရန် အဓိပ္ပါယ်ပါသော စကားလုံး မရှိသေးပါ။',
  );
  String listeningDrill(int count) =>
      _t('$count-question drill', '$count မေးခွန်း လေ့ကျင့်မှု');
  String get listenToEachJapaneseWord => _t(
    'Listen to each Japanese word and choose the correct meaning.',
    'ဂျပန်စကားလုံးတစ်လုံးစီကို နားထောင်ပြီး မှန်ကန်သော အဓိပ္ပါယ်ကို ရွေးပါ။',
  );
  String get startListening => _t('Start Listening', 'နားထောင်မှု စတင်ရန်');
  String get noListeningWordsAvailable =>
      _t('No listening words available', 'နားထောင်ရန် စကားလုံး မရှိပါ');
  String get listenAndChooseUpper =>
      _t('LISTEN AND CHOOSE', 'နားထောင်ပြီး ရွေးပါ');
  String questionProgress(int current, int total) =>
      _t('Question $current of $total', '$total မေးခွန်းထဲမှ $current');
  String get listeningResultUpper => _t('LISTENING RESULT', 'နားထောင်မှု ရလဒ်');
  String noListeningVocabularyFor(String level) => _t(
    'No listening vocabulary available for $level yet.',
    '$level အတွက် နားထောင်ရန် စကားလုံး မရှိသေးပါ။',
  );
  String errorLoadingListeningPractice(Object error) => _t(
    'Error loading listening practice: $error',
    'နားထောင်မှုလေ့ကျင့်ခြင်း တင်စဉ် အမှား: $error',
  );
  String get japaneseAudioUnavailable => _t(
    'Japanese audio is unavailable on this device. Please install or enable a Japanese Text-to-Speech voice in Android settings.',
    'ဤစက်တွင် ဂျပန်အသံ မရနိုင်ပါ။ Android settings တွင် Japanese Text-to-Speech အသံကို ထည့်သွင်း သို့မဟုတ် ဖွင့်ပါ။',
  );
  String get couldNotPlayJapaneseAudio => _t(
    'Could not play Japanese audio. Check the device volume and Android Text-to-Speech settings.',
    'ဂျပန်အသံ ဖွင့်မရပါ။ စက်အသံအတိုးအကျယ်နှင့် Android Text-to-Speech settings ကို စစ်ပါ။',
  );

  String wordsTitleRange({required int startWord, required int endWord}) =>
      _t('Words $startWord-$endWord', 'စကားလုံး $startWord-$endWord');
  String learningSetSubtitle({
    required int chapterNumber,
    required String level,
  }) => _t(
    'Unit $chapterNumber · $level · Vocabulary',
    'ယူနစ် $chapterNumber · $level · စကားလုံး',
  );
  String get hideMeaningsByDefault =>
      _t('Hide meanings by default', 'အဓိပ္ပါယ်ကို ပုံမှန်အနေဖြင့် ဖျောက်ရန်');
  String get revealMeaningsByDefault => _t(
    'Reveal meanings by default',
    'အဓိပ္ပါယ်ကို ပုံမှန်အနေဖြင့် ဖော်ပြရန်',
  );
  String errorLabel(Object error) => _t('Error: $error', 'အမှား: $error');
  String get noVocabularyItemsAvailable =>
      _t('No vocabulary items available', 'စကားလုံးများ မရရှိနိုင်ပါ');
  String get noVocabularyItemsInBatch =>
      _t('No vocabulary items in this batch', 'ဤအစုတွင် စကားလုံး မရှိပါ');
  String get listen => _t('Listen', 'နားထောင်');
  String get trace => _t('Trace', 'ရေးလေ့ကျင့်');
  String get example => _t('Example', 'ဥပမာ');
  String get examples => _t('Examples', 'ဥပမာများ');
  String get writingPractice =>
      _t('Writing Practice', 'ရေးသားမှု လေ့ကျင့်ခြင်း');
  String get writingPracticeInstruction => _t(
    'Trace the faint guide inside the paper, then save your practice.',
    'စာရွက်အတွင်းရှိ မှိန်သော လမ်းညွှန်အတိုင်းရေးပြီး သင်၏လေ့ကျင့်မှုကို သိမ်းပါ။',
  );
  String get writingPracticeSaved =>
      _t('Writing practice saved', 'ရေးသားမှု လေ့ကျင့်ချက် သိမ်းပြီး');
  String get tapToRevealMeaning =>
      _t('Tap to reveal meaning', 'အဓိပ္ပါယ်ဖော်ရန် နှိပ်ပါ');
  String get noExampleSentencesAvailable =>
      _t('No example sentences available', 'ဥပမာဝါကျများ မရှိပါ');
  String get exampleSentences => _t('Example sentences', 'ဥပမာဝါကျများ');
  String exampleNumber(int number) => _t('Example $number', 'ဥပမာ $number');
  String exampleNumberUpper(int number) =>
      _t('EXAMPLE $number', 'ဥပမာ $number');
  String get exampleCopied => _t('Example copied', 'ဥပမာ ကူးယူပြီး');
  String get japaneseSentenceCopied =>
      _t('Japanese sentence copied!', 'ဂျပန်ဝါကျ ကူးယူပြီး!');
  String get takeTest => _t('Take Test', 'စစ်ဆေးမှုဖြေပါ');
  String get greatJob => _t('Great Job!', 'အရမ်းကောင်းပါတယ်!');
  String completedSet(int blockNumber) => _t(
    'You\'ve completed Unit $blockNumber!',
    'ယူနစ် $blockNumber ကို ပြီးဆုံးပါပြီ!',
  );
  String get completedAllWords =>
      _t('You\'ve completed all words!', 'စကားလုံးအားလုံး ပြီးဆုံးပါပြီ!');
  String vocabularyCardsLearned(int totalCards) => _t(
    '$totalCards vocabulary cards learned.',
    '$totalCards ကတ် လေ့လာပြီးပါပြီ။',
  );
  String get keepUpExcellentWork =>
      _t('Keep up the excellent work!', 'ဒီအတိုင်း ဆက်ကြိုးစားပါ!');
  String progressWords(int totalCount) => _t(
    '$totalCount words',
    'စကားလုံး ${_convertToBurmeseDigits(totalCount)}',
  );

  String get savedWordsActions =>
      _t('Saved words actions', 'သိမ်းထားသော စကားလုံး လုပ်ဆောင်ချက်များ');
  String get copyList => _t('Copy list', 'စာရင်း ကူးရန်');
  String get clearSavedWords =>
      _t('Clear saved words', 'သိမ်းထားသော စကားလုံးများ ရှင်းရန်');
  String get edit => _t('Edit', 'ပြင်ရန်');
  String get clearSavedWordsQuestion =>
      _t('Clear saved words?', 'သိမ်းထားသော စကားလုံးများ ရှင်းမလား?');
  String get clearSavedWordsContent => _t(
    'This removes every word from your saved list.',
    'သင်သိမ်းထားသော စာရင်းမှ စကားလုံးအားလုံးကို ဖယ်ရှားပါမည်။',
  );
  String get savedWordsCleared =>
      _t('Saved words cleared', 'သိမ်းထားသော စကားလုံးများ ရှင်းပြီး');
  String get copySavedWords =>
      _t('Copy saved words', 'သိမ်းထားသော စကားလုံးများ ကူးရန်');
  String get savedWordsCopied =>
      _t('Saved words copied', 'သိမ်းထားသော စကားလုံးများ ကူးယူပြီး');
  String savedWordsSortLabel(Object sort) {
    final name = sort.toString().split('.').last;
    return switch (name) {
      'reading' => _t('A-Z by reading', 'ဖတ်ပုံ A-Z'),
      'level' => _t('By level', 'အဆင့်အလိုက်'),
      _ => _t('Recently added', 'မကြာသေးမီက ထည့်ထား'),
    };
  }

  String savedWordsSummary(int count) => _t(
    '$count ${count == 1 ? 'word' : 'words'} saved · tap any word to review',
    'စကားလုံး သိမ်းထားသည် · ပြန်လေ့လာရန် စကားလုံးကို နှိပ်ပါ',
  );
  String get searchSavedWords =>
      _t('Search saved words', 'သိမ်းထားသော စကားလုံး ရှာရန်');
  String get allWordsUpper => _t('ALL WORDS', 'စကားလုံးအားလုံး');
  String wordCount(int count) => _t(
    '$count ${count == 1 ? 'word' : 'words'}',
    'စကားလုံး ${_convertToBurmeseDigits(count)} လုံး',
  );
  String visibleWordCount({
    required int visibleCount,
    required int totalCount,
  }) => _t(
    '$visibleCount of $totalCount words',
    '$totalCount စကားလုံးထဲမှ $visibleCount',
  );
  String get filterSavedWords =>
      _t('Filter saved words', 'သိမ်းထားသော စကားလုံး စစ်ရန်');
  String get filter => _t('Filter', 'စစ်ရန်');
  String get noSavedWordsFound =>
      _t('No saved words found.', 'သိမ်းထားသော စကားလုံး မတွေ့ပါ။');
  String noSavedWordsMatch(String query) => _t(
    'No saved words match "$query".',
    '"$query" နှင့် ကိုက်ညီသော စကားလုံး မတွေ့ပါ။',
  );
  String get savedWord => _t('Saved Word', 'သိမ်းထားသော စကားလုံး');
  String get loadingSavedWords =>
      _t('Loading saved words...', 'သိမ်းထားသော စကားလုံးများ တင်နေသည်...');
  String get noSavedWordsYet =>
      _t('No saved words yet', 'သိမ်းထားသော စကားလုံး မရှိသေးပါ');
  String get savedVocabularyAppearHere => _t(
    'Saved vocabulary will appear here.',
    'သိမ်းထားသော စကားလုံးများ ဤနေရာတွင် ပေါ်လာပါမည်။',
  );
  String get couldNotLoadSavedWords =>
      _t('Could not load saved words', 'သိမ်းထားသော စကားလုံးများ တင်မရပါ');
  String get hideMeaningsTooltip => hideMeaningsByDefault;
  String get revealMeaningsTooltip => revealMeaningsByDefault;

  String get readingTest => _t('Reading Test', 'ဖတ်ပုံ စစ်ဆေးမှု');
  String get chooseCorrectAnswerUpper =>
      _t('CHOOSE THE CORRECT ANSWER', 'မှန်ကန်သော အဖြေကို ရွေးပါ');
  String get testResult => _t('Test result', 'စစ်ဆေးမှု ရလဒ်');
  String get quizResultUpper => _t('QUIZ RESULT', 'မေးခွန်း ရလဒ်');
  String get passed => _t('Passed', 'အောင်မြင်');
  String get practiceStatus => _t('Practice', 'လေ့ကျင့်ရန်');
  String get excellentWork => _t('Excellent work', 'အလွန်ကောင်းပါတယ်');
  String get keepPracticing => _t('Keep practicing', 'ဆက်လေ့ကျင့်ပါ');
  String get passedKeepReviewing => _t(
    'Passed. Keep reviewing to stay sharp.',
    'အောင်မြင်ပါပြီ။ ပိုမိုမှတ်မိစေရန် ပြန်လေ့လာပါ။',
  );
  String get reviewMissedWords => _t(
    'Review missed words and try again.',
    'မှားခဲ့သော စကားလုံးများကို ပြန်ကြည့်ပြီး ထပ်စမ်းပါ။',
  );
  String correctAnswersSummary({
    required int correctAnswers,
    required int totalQuestions,
  }) => _t(
    '$correctAnswers / $totalQuestions correct answers',
    '$totalQuestions ခုထဲမှ $correctAnswers ခု မှန်သည်',
  );
  String get performanceInsights =>
      _t('Performance insights', 'လုပ်ဆောင်မှု သုံးသပ်ချက်');
  String get keepPracticingValue => _t('Keep Practicing', 'ဆက်လေ့ကျင့်ပါ');
}

class AppLocalizationsScope extends InheritedWidget {
  const AppLocalizationsScope({
    super.key,
    required this.localizations,
    required super.child,
  });

  final AppLocalizations localizations;

  static AppLocalizations of(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<AppLocalizationsScope>()
            ?.localizations ??
        const AppLocalizations(AppLanguage.english);
  }

  @override
  bool updateShouldNotify(covariant AppLocalizationsScope oldWidget) {
    return oldWidget.localizations.language != localizations.language;
  }
}

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizationsScope.of(this);
}
