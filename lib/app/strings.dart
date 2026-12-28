/// Chuỗi giao diện (không phải nội dung học — nội dung học nằm trong
/// assets/content). Gom một chỗ để dễ sửa / dịch sau này.
abstract final class S {
  static const appName = 'Simple Chinese';

  // Tabs
  static const tabLearn = 'Học';
  static const tabReview = 'Ôn tập';
  static const tabDictionary = 'Tra cứu';
  static const tabMe = 'Tôi';

  // Chung
  static const loadingContent = 'Đang chuẩn bị nội dung…';
  static const errorGeneric = 'Đã có lỗi xảy ra';
  static const retry = 'Thử lại';
  static const dismiss = 'Đóng';
  static const comingSoon = 'Sắp có';

  // Học
  static String learnTitle(int level) => 'Lộ trình ${levelName(level)}';
  static String levelName(int level) => 'HSK $level';
  static String lessonNumber(int n) => 'Bài $n';
  static String wordCount(int n) => '$n từ';

  // Ôn tập — màn chính
  static const reviewTitle = 'Ôn tập';
  static const dueNow = 'Cần ôn';
  static const newToday = 'Thẻ mới';
  static const reviewsToday = 'Đã ôn hôm nay';
  static String newOfLimit(int available, int limit) => '$available / $limit';
  static const startFlashcards = 'Flashcard';
  static const startFlashcardsHint = 'Lật thẻ, tự đánh giá';
  static const startMixed = 'Ôn tập hỗn hợp';
  static const startMixedHint = 'Trắc nghiệm, nghe, ghép cặp, gõ pinyin';
  static const deckEmptyTitle = 'Bộ thẻ đang trống';
  static const deckEmptyBody =
      'Vào tab Học hoặc Tra cứu, mở một từ và bấm "Thêm vào bộ thẻ".';
  static const allDoneTitle = 'Xong hết rồi!';
  static const allDoneBody = 'Không còn thẻ nào cần ôn lúc này. Quay lại sau nhé.';
  static String totalCards(int n) => 'Bộ thẻ: $n thẻ';

  // Bộ thẻ
  static const addToDeck = 'Thêm vào bộ thẻ';
  static const inDeck = 'Đã có trong bộ thẻ';
  static const addLessonToDeck = 'Thêm cả bài vào bộ thẻ';
  static const addedToDeck = 'Đã thêm vào bộ thẻ';

  // Flashcard
  static const tapToFlip = 'Chạm để lật thẻ';
  static const flip = 'Lật thẻ';
  static const listenAndRecall = 'Nghe và nhớ lại từ';
  static const swipeForgot = 'QUÊN';
  static const swipeRemembered = 'NHỚ';
  static const flashcardShortcuts = 'Phím tắt: Space lật thẻ · 1–4 chấm điểm · R nghe lại';
  static const practiceFlashcardShortcuts = 'Phím tắt: Space lật thẻ · 1 chưa nhớ · 2 đã nhớ';
  static const choiceShortcuts = 'Phím tắt: 1–4 chọn đáp án · R nghe lại · Enter tiếp tục';
  static const swipeHint = 'Vuốt trái = quên · Vuốt phải = nhớ';
  static const ratingAgain = 'Lại';
  static const ratingHard = 'Khó';
  static const ratingGood = 'Được';
  static const ratingEasy = 'Dễ';
  static const newBadge = 'MỚI';

  // Bài tập
  static const chooseMeaning = 'Chọn nghĩa đúng';
  static const listenChooseHanzi = 'Nghe và chọn chữ đúng';
  static const typePinyinPrompt = 'Gõ pinyin có số thanh';
  static const typePinyinHint = 'vd: ni3 hao3';
  static const check = 'Kiểm tra';
  static const matchPairs = 'Ghép chữ Hán với nghĩa';
  static String secondsLeft(int s) => '${s}s';
  static const correct = 'Chính xác!';
  static const wrong = 'Chưa đúng';
  static const slowButCorrect = 'Đúng rồi, nhưng hơi chậm';
  static const timeUp = 'Hết giờ!';
  static const continueLabel = 'Tiếp tục';
  static const showPinyinHint = 'Hiện pinyin';
  static const replay = 'Nghe lại';

  // Kết thúc phiên
  static const sessionDone = 'Hoàn thành phiên ôn!';
  static const answered = 'Lượt trả lời';
  static const accuracy = 'Độ chính xác';
  static const xpEarned = 'XP nhận được';
  static const done = 'Xong';
  static const quitSessionTitle = 'Dừng phiên ôn?';
  static const quitSessionBody = 'Các thẻ đã trả lời vẫn được lưu.';
  static const quit = 'Dừng';
  static const stay = 'Học tiếp';

  // Phát âm
  static const pronunciationTitle = 'Luyện phát âm';
  static const pronunciationSubtitle = 'Bảng pinyin, thanh điệu, âm dễ nhầm, ghi âm';
  static const pinyinChart = 'Bảng pinyin';
  static const pinyinChartHint = 'Chạm vào ô để nghe 4 thanh';
  static const toneDrill = 'Nghe chọn thanh';
  static const toneDrillHint = 'Nghe một âm tiết, chọn thanh 1–4';
  static const tonePairDrill = 'Luyện cặp thanh';
  static const tonePairDrillHint = 'Nghe từ hai âm tiết, chọn đúng cặp thanh';
  static const confusables = 'Âm dễ nhầm';
  static const recordCompare = 'Ghi âm & so sánh';
  static const recordCompareHint = 'Đọc theo mẫu rồi nghe lại giọng mình';
  static const whichDidYouHear = 'Bạn nghe thấy âm nào?';
  static const whichTone = 'Thanh mấy?';
  static const whichTonePair = 'Cặp thanh nào?';
  static const showHanziHint = 'Không phát được âm — gợi ý chữ Hán:';
  static String questionOf(int i, int n) => 'Câu $i/$n';
  static String scoreOf(int c, int n) => 'Đúng $c/$n câu';
  static const practiceAgain = 'Luyện lại';
  static const sampleAudio = 'Nghe mẫu';
  static const myVoice = 'Giọng tôi';
  static const tapToRecord = 'Chạm để ghi âm';
  static const recording = 'Đang ghi… chạm để dừng';
  static const recordFailed =
      'Không thu được âm thanh. Hãy kiểm tra micro của máy rồi thử lại.';
  static const micButtonLabel = 'Nút ghi âm';
  static const micDenied = 'Cần quyền micro để ghi âm. Hãy cấp quyền trong Cài đặt.';
  static const recordTip =
      'Nghe mẫu, ghi âm giọng bạn, rồi nghe xen kẽ để so sánh thanh điệu.';
  static const record = 'Ghi âm';
  static const tone = 'Thanh';
  static const chooseToneOf = 'Chọn pinyin đúng cho từ';
  static const sandhiNote =
      'Lưu ý: hai thanh 3 đứng liền nhau, thanh 3 đầu đọc thành thanh 2 (nǐ hǎo → ní hǎo).';

  // Viết chữ
  static const writingTitle = 'Luyện viết';
  static const practiceWriting = 'Luyện viết';
  static const modeWatch = 'Xem';
  static const modeTrace = 'Tập tô';
  static const modeRecall = 'Viết';
  static const noStrokeData = 'Chưa có dữ liệu nét cho chữ này';
  static const writeFromMemory = 'Viết chữ Hán cho từ';
  static const traceHint = 'Tô theo chữ mờ, đúng thứ tự nét';
  static const recallHint = 'Viết từ trí nhớ — sai 3 lần sẽ có gợi ý';
  static const watchHint = 'Xem thứ tự nét, bấm ↻ để xem lại';
  static String writingScore(int s) => 'Điểm: $s/100';
  static const hint = 'Gợi ý';
  static const writeAgain = 'Viết lại';
  static String writingPadLabel(String c) => 'Khung viết chữ $c';
  static String charOf(int i, int n) => 'Chữ $i/$n';

  // Sắp xếp câu
  static const orderSentence = 'Sắp xếp thành câu đúng';
  static const clear = 'Xoá';

  // Bài học
  static const lessonLocked = 'Hoàn thành bài trước (≥ 80%) để mở khoá';
  static const startLesson = 'Bắt đầu học';
  static const reviewLesson = 'Học lại';
  static String bestScore(int s) => 'Điểm cao nhất: $s%';
  static const stepVocab = 'Từ mới';
  static const stepGrammar = 'Ngữ pháp';
  static const stepDialogue = 'Hội thoại';
  static const stepPractice = 'Luyện tập';
  static const stepQuiz = 'Kiểm tra';
  static const next = 'Tiếp';
  static const startQuiz = 'Làm bài kiểm tra';
  static const noGrammar = 'Bài này không có điểm ngữ pháp mới. Ôn lại mẫu câu trong hội thoại nhé!';
  static const quitLessonTitle = 'Thoát bài học?';
  static const quitLessonBody = 'Tiến độ của lần học này sẽ không được lưu.';
  static const lessonPassed = 'Qua bài!';
  static const lessonFailed = 'Chưa đạt';
  static String lessonScore(int s) => '$s%';
  static String needScore(int s) => 'Cần đạt từ $s% để qua bài';
  static const wordsAddedToDeck = 'Từ của bài đã được thêm vào bộ thẻ ôn tập';
  static const nextLessonUnlocked = 'Đã mở khoá bài tiếp theo!';
  static const retryQuiz = 'Làm lại bài kiểm tra';
  static const backToPath = 'Về lộ trình';
  static String xpGained(int xp) => '+$xp XP';

  // Nhắc học
  static const reminderChannelName = 'Nhắc học hằng ngày';
  static const reminderChannelDescription = 'Thông báo nhắc bạn ôn tập mỗi ngày';
  static const reminderTitle = 'Đến giờ học tiếng Trung rồi! 📚';
  static const reminderBody = 'Ôn vài thẻ để giữ chuỗi ngày học nhé.';
  static const reminder = 'Nhắc học hằng ngày';
  static String reminderAt(String t) => 'Lúc $t';
  static const notificationDenied =
      'Chưa được phép hiện thông báo. Hãy bật trong Cài đặt của máy.';

  // Hồ sơ
  static const streak = 'Chuỗi ngày';
  static String days(int n) => '$n ngày';
  static String bestStreak(int n) => 'Kỷ lục: $n ngày';
  static const totalXp = 'Tổng XP';
  static const wordsStudied = 'Từ đã học';
  static const activity = 'Hoạt động';
  static const last7Days = 'XP 7 ngày qua';
  static const accuracyBySkill = 'Độ chính xác theo kỹ năng';
  static const noReviewsYet = 'Chưa có lượt ôn nào';
  static const skillNames = {'read': 'Đọc', 'listen': 'Nghe', 'tone': 'Thanh điệu', 'write': 'Viết'};
  static String heatmapTooltip(String date, int xp, int reviews) => '$date · $xp XP · $reviews lượt ôn';
  static const less = 'Ít';
  static const more = 'Nhiều';
  static const weekdayShort = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  // Backup
  static const backup = 'Sao lưu';
  static const backupHint = 'Lưu tiến độ ra file JSON để chuyển máy hoặc phòng mất dữ liệu.';
  static const exportBackup = 'Xuất file';
  static const importBackup = 'Nhập file';
  static String exported(String name) => 'Đã lưu $name';
  static String imported(int n) => 'Đã khôi phục $n thẻ';
  static const importConfirmTitle = 'Khôi phục từ backup?';
  static const importConfirmBody =
      'Toàn bộ tiến độ hiện tại sẽ được thay bằng dữ liệu trong file. Không thể hoàn tác.';
  static const restore = 'Khôi phục';
  static const cancel = 'Huỷ';

  // Onboarding
  static const welcomeTitle = 'Chào mừng đến Simple Chinese';
  static const welcomeBody =
      'Học tiếng Trung từ con số 0 tới HSK 3: phát âm, chữ Hán, từ vựng và hội thoại. '
      'Học được cả khi không có mạng.';
  static const goalTitle = 'Mục tiêu mỗi ngày';
  static const goalBody = 'Bạn muốn học bao nhiêu thẻ mới mỗi ngày? Có thể đổi sau trong tab Tôi.';
  static const goalOptions = {5: 'Nhẹ nhàng', 10: 'Vừa phải', 20: 'Chăm chỉ'};
  static String cardsPerDay(int n) => '$n thẻ mới / ngày';
  static const reminderTitleOnboarding = 'Nhắc học';
  static const reminderBodyOnboarding = 'Học đều mỗi ngày quan trọng hơn học nhiều một lúc.';
  static const pickTime = 'Chọn giờ';
  static const skip = 'Bỏ qua';
  static const getStarted = 'Bắt đầu học';

  // Cài đặt học
  static const studySettings = 'Học tập';
  static const dailyNewLimit = 'Thẻ mới mỗi ngày';

  // Công cụ debug (không có trong bản release)
  static const devTools = 'Công cụ dev (debug)';
  static String clockOffset(String v) => 'Lệch giờ: $v';
  static const plus1Hour = '+1 giờ';
  static const plus1Day = '+1 ngày';
  static const plus10Days = '+10 ngày';
  static const resetClock = 'Về giờ thật';

  // Tra cứu
  static const dictionaryTitle = 'Tra cứu';
  static const searchHint = 'Chữ Hán, pinyin hoặc tiếng Việt';
  static String resultCount(int n) => '$n kết quả';
  static String noResults(String q) => 'Không tìm thấy "$q"';

  // Chi tiết từ
  static const hanViet = 'Hán Việt';
  static const meaning = 'Nghĩa';
  static const examples = 'Ví dụ';
  static const play = 'Phát âm';
  static const ttsUnavailable =
      'Máy chưa có giọng đọc tiếng Trung. Hãy cài Google Text-to-Speech '
      'và tải giọng "Tiếng Trung (Trung Quốc)".';
  static const mustWrite = 'Cần biết viết';
  static const wordNotFound = 'Không tìm thấy từ này';
  static const showPinyin = 'Pinyin';
  static const showTranslation = 'Dịch';

  // Tôi
  static const meTitle = 'Tôi';
  static const appearance = 'Giao diện';
  static const themeSystem = 'Tự động';
  static const themeLight = 'Sáng';
  static const themeDark = 'Tối';
  static const toneLegend = 'Màu thanh điệu';
  static const contentInfo = 'Nội dung';
  static String wordsInDb(int n) => '$n từ đã nạp';
  static const toneNames = ['Thanh 1', 'Thanh 2', 'Thanh 3', 'Thanh 4', 'Thanh nhẹ'];

  // Bộ từ của tôi (bộ từ tự tạo, đồng bộ Firestore)
  static const myDecks = 'Bộ từ của tôi';
  static const myDecksHint = 'Tự tạo bộ từ trên trang quản lý, luyện bằng nhiều dạng bài';
  static const decksEmptyTitle = 'Chưa có bộ từ nào';
  static const decksEmptyBody =
      'Tạo bộ từ trên trang quản lý (admin/index.html), rồi kéo xuống để đồng bộ.';
  static const syncNotConfigured =
      'Chưa cấu hình Firebase nên chưa đồng bộ được. Chạy app với '
      '--dart-define-from-file=firebase.env.json (xem README).';
  static String syncFailed(Object e) => 'Đồng bộ thất bại, đang dùng dữ liệu cũ. $e';
  static String syncedAt(String time) => 'Đồng bộ lúc $time';
  static const syncing = 'Đang đồng bộ…';
  static const syncNow = 'Đồng bộ';
  static String deckSummary(int total, int known, int weak) =>
      '$total từ · $known đã thuộc${weak > 0 ? ' · $weak đang sai' : ''}';
  static const deckNotFound = 'Không tìm thấy bộ từ này';
  static const deckNoWords = 'Bộ từ này chưa có từ nào';
  static const practiceModes = 'Chọn cách luyện';
  static const sessionSize = 'Số từ mỗi lượt';
  static const sizeAll = 'Tất cả';
  static const weakOnly = 'Chỉ từ đang sai';
  static const wordList = 'Danh sách từ';
  static const resetDeckStats = 'Xoá kết quả luyện tập';
  static const resetDeckStatsBody =
      'Mọi từ trong bộ sẽ về trạng thái chưa học. Không thể hoàn tác.';
  static const reset = 'Xoá';
  static const needTwoWords = 'Cần ít nhất 2 từ';
  static const masteryFresh = 'Chưa học';
  static const masteryWeak = 'Đang sai';
  static const masteryLearning = 'Đang học';
  static const masteryKnown = 'Đã thuộc';

  // Dạng luyện tập
  static const modeFlashcard = 'Lật thẻ';
  static const modeFlashcardHint = 'Nhìn chữ Hán, tự nhớ pinyin và nghĩa';
  static const modeHanziToMeaning = 'Hán → Nghĩa';
  static const modeHanziToMeaningHint = 'Nhìn chữ Hán, chọn nghĩa';
  static const modeMeaningToHanzi = 'Nghĩa → Hán';
  static const modeMeaningToHanziHint = 'Nhìn nghĩa, chọn chữ Hán';
  static const modeHanziToPinyin = 'Hán → Pinyin';
  static const modeHanziToPinyinHint = 'Nhìn chữ Hán, chọn pinyin đúng thanh';
  static const modePinyinToHanzi = 'Pinyin → Hán';
  static const modePinyinToHanziHint = 'Nhìn pinyin, chọn chữ Hán';
  static const modeListenToHanzi = 'Nghe → Hán';
  static const modeListenToHanziHint = 'Nghe phát âm, chọn chữ Hán';
  static const modeTypePinyin = 'Gõ pinyin';
  static const modeTypePinyinHint = 'Nhìn chữ Hán, gõ pinyin có số thanh';
  static const modeDictation = 'Nghe & gõ';
  static const modeDictationHint = 'Nghe phát âm, gõ lại pinyin';
  static const modeBuildHanzi = 'Ghép chữ Hán';
  static const modeBuildHanziHint = 'Nhìn nghĩa, chọn đúng các chữ theo thứ tự';
  static const modeMatchMeaning = 'Nối Hán – Nghĩa';
  static const modeMatchMeaningHint = 'Nối từng cặp chữ Hán với nghĩa';
  static const modeMatchPinyin = 'Nối Hán – Pinyin';
  static const modeMatchPinyinHint = 'Nối từng cặp chữ Hán với pinyin';
  static const modeMixed = 'Tổng hợp';
  static const modeMixedHint = 'Trộn mọi dạng, chọn theo mức nhớ của từng từ';

  // Câu hỏi luyện tập
  static const chooseHanzi = 'Chọn chữ Hán đúng';
  static const choosePinyin = 'Chọn pinyin đúng';
  static const listenTypePinyin = 'Nghe và gõ pinyin (số thanh)';
  static const buildHanziPrompt = 'Chọn các chữ theo đúng thứ tự';
  static const matchPrompt = 'Nối các cặp tương ứng';
  static const notRemembered = 'Chưa nhớ';
  static const remembered = 'Đã nhớ';
  static const matchDone = 'Đã nối xong!';
  static String matchMistakes(int n) => n == 0 ? 'Không sai cặp nào' : 'Sai $n lần';
  static const practiceDone = 'Xong lượt luyện!';
  static const wrongWords = 'Từ cần ôn thêm';
  static const practiceWeak = 'Luyện lại từ sai';
  static const practiceNewRound = 'Luyện lượt mới';

  // Tài khoản & sao lưu lên mây
  static const cloudBackup = 'Tài khoản & đồng bộ';
  static const cloudHint =
      'Đăng nhập Google để học chung một tiến độ trên điện thoại và web, '
      'và không mất dữ liệu khi đổi máy hoặc cài lại app.';
  static const haveProgress = 'Đã học trên máy khác? Đăng nhập Google';
  static const signInGoogle = 'Đăng nhập với Google';
  static const signOut = 'Đăng xuất';
  static const signOutConfirm =
      'Đăng xuất sẽ dừng đồng bộ tự động. Tiến độ trên máy và bản trên mây vẫn giữ nguyên.';
  static const syncProgressNow = 'Đồng bộ ngay';
  static const restoreFromCloud = 'Khôi phục từ mây';
  static const neverBackedUp = 'Chưa đồng bộ lần nào';
  static const autoSyncOn = 'Tự động đồng bộ khi mở và rời app';
  static String lastBackupAt(String when, int cards) => 'Đồng bộ lần cuối: $when · $cards thẻ';
  static String synced(int cards) => 'Đã đồng bộ $cards thẻ';
  static String autoSyncError(String e) => 'Lần đồng bộ tự động gần nhất bị lỗi: $e';
  static const noCloudBackup = 'Trên mây chưa có bản sao lưu nào';
  static const restoreCloudConfirm =
      'Tiến độ hiện tại trên máy sẽ được thay bằng bản trên mây. Tiếp tục?';

  // Học 10 phút
  static const dailyTitle = 'Học 10 phút';
  static const dailyHint = 'Ôn từ, dịch câu, nghe câu, phản xạ — cứ bấm là học';
  static const dailyIntro = 'Mỗi ngày một buổi ngắn. Làm lần lượt, nghỉ giữa chừng cũng được.';
  static const dailyStart = 'Bắt đầu';
  static String dailyNext(String step) => 'Tiếp: $step';
  static const dailyDone = 'Xong buổi hôm nay rồi!';
  static const dailyDoneBody = 'Mai quay lại nhé. Còn sức thì luyện thêm phần nào bên dưới cũng được.';
  static String dailyProgress(int done, int total) => 'Hôm nay: $done/$total phần';
  static const dailyWords = 'Ôn từ';
  static const dailyWordsHint = 'Tối đa 15 thẻ đến hạn và thẻ mới';
  static const dailyWordsNone = 'Hôm nay không còn thẻ nào cần ôn';
  static const dailyTranslateHint = '6 câu Việt → Trung';
  static const dailyListenHint = '4 câu nghe hiểu';
  static const dailyReflexHint = 'Một ván 60 giây';

  // Luyện câu
  static const sentenceSection = 'Luyện câu & phản xạ';
  static const translateSentences = 'Dịch câu';
  static const translateSentencesHint = 'Đọc tiếng Việt, tự ra câu tiếng Trung';
  static const listenSentences = 'Nghe câu';
  static const listenSentencesHint = 'Nghe cả câu, chọn nghĩa hoặc chép lại';
  static const levelAuto = 'Tự động';
  static const levelEasy = 'Dễ';
  static const levelMedium = 'Vừa';
  static const levelHard = 'Khó';
  static const translateLevelHints = [
    'Câu mới thì ghép ô, câu đã quen thì điền từ, câu thuộc rồi thì tự gõ.',
    'Ghép các ô từ thành câu, có vài ô thừa.',
    'Gõ từ còn thiếu trong câu.',
    'Tự gõ cả câu, bằng chữ Hán hoặc pinyin.',
  ];
  static const listenLevelHints = [
    'Câu mới thì chọn nghĩa, câu đã quen thì ghép lại, câu thuộc rồi thì gõ lại.',
    'Nghe rồi chọn nghĩa đúng.',
    'Nghe rồi ghép lại câu bằng ô từ.',
    'Nghe rồi gõ lại cả câu, bằng chữ Hán hoặc pinyin.',
  ];
  static String sentenceCounts(int unlocked, int due, int fresh) =>
      '$unlocked câu đã mở · $due câu cần ôn · $fresh câu mới';
  static const noSentencesYet = 'Chưa có câu nào. Học xong một bài ở tab Học là có câu để luyện.';
  static const startPractice = 'Bắt đầu luyện';
  static const sentenceBuildPrompt = 'Ghép thành câu tiếng Trung';
  static const sentenceFillPrompt = 'Gõ từ còn thiếu';
  static const sentenceTypePrompt = 'Dịch cả câu sang tiếng Trung';
  static const sentenceListenChoosePrompt = 'Nghe và chọn nghĩa đúng';
  static const sentenceListenBuildPrompt = 'Nghe và ghép lại câu';
  static const sentenceListenTypePrompt = 'Nghe và gõ lại câu';
  static const sentenceTypeHint = 'Chữ Hán, hoặc pinyin không cần dấu';
  static const showSentenceHint = 'Không phát được âm — gợi ý:';
  static const mineIsCorrectToo = 'Câu mình cũng đúng';
  static const missedSentences = 'Câu cần ôn thêm';
  static const quitPracticeTitle = 'Dừng luyện tập?';
  static const quitPracticeBody = 'Phần đang làm dở sẽ không được tính là xong.';
  static const speedSlow = 'Chậm';
  static const speedNormal = 'Vừa';
  static const speedFast = 'Nhanh';

  // Game phản xạ
  static const reflexGame = 'Phản xạ 60 giây';
  static const reflexGameHint = 'Chọn nghĩa thật nhanh, từ yếu gặp lại nhiều hơn';
  static const reflexRules =
      'Trả lời càng nhiều càng tốt trong 60 giây.\n'
      'Đúng liên tiếp được thưởng điểm, nhưng thời gian mỗi câu ngắn dần.';
  static const reflexRead = 'Nhìn chữ → nghĩa';
  static const reflexListen = 'Nghe → nghĩa';
  static String reflexBest(int score) => 'Kỷ lục: $score điểm';
  static const reflexNewRecord = 'Kỷ lục mới!';
  static const reflexScore = 'Điểm';
  static const reflexCombo = 'Chuỗi đúng';
  static const reflexNeedWords = 'Cần ít nhất 8 từ đã học để chơi. Học xong một bài ở tab Học rồi quay lại nhé.';

  // Nhại hội thoại
  static const shadowing = 'Đóng vai hội thoại';
  static const shadowingHint = 'App nói một vai, bạn nói vai còn lại rồi nghe lại';
  static const shadowingEmpty = 'Chưa có hội thoại nào đã mở.';
  static const chooseRole = 'Bạn muốn đóng vai nào?';
  static String playRole(String speaker) => 'Vai $speaker';
  static const yourTurn = 'Tới lượt bạn, nói câu này:';
  static const theirTurn = 'Nghe bạn diễn nói:';
  static const showLine = 'Xem chữ';
  static const hideLine = 'Giấu chữ';
  static const shadowingDone = 'Xong hội thoại!';
  static const linesSpoken = 'Câu đã nói';
  static const swapRole = 'Đổi vai';
}
