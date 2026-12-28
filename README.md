# Simple Chinese

App học tiếng Trung HSK cho người Việt. **Offline-first**: mọi dữ liệu nằm trong SQLite
(drift) trên máy; nội dung có thể cập nhật từ **Firebase Firestore** và quản lý bằng trang
web `admin/index.html` (xem [Firebase & trang quản lý](#firebase--trang-quản-lý)).
Chưa cấu hình Firebase thì app vẫn chạy với nội dung có sẵn trong assets.

## Chạy

```bash
flutter pub get
dart run build_runner build      # chỉ cần khi sửa model/provider/bảng DB
flutter run
flutter test
```

Code sinh tự động (`*.g.dart`, `*.freezed.dart`) được commit sẵn để clone về là chạy được.

## Bản web

Cùng code Flutter với app, chạy ở `https://<project-id>.web.app` (trang quản lý ở `/admin/`).

```bash
flutter run -d chrome --dart-define-from-file=firebase.env.json   # chạy thử
dart run tool/build_web.dart                                      # build vào build/web
firebase deploy --only hosting                                    # tự build rồi đưa lên
```

- DB vẫn là SQLite (drift), lưu trong trình duyệt. `web/sqlite3.wasm` và
  `web/drift_worker.js` phải **khớp phiên bản** gói `sqlite3` / `drift` trong `pubspec.lock`;
  nâng cấp gói thì tải lại từ trang Releases của `simolus3/sqlite3.dart` và `simolus3/drift`.
- Phần khác nhau giữa điện thoại và web nằm ở các cặp file `*_io.dart` / `*_web.dart`:
  đăng nhập Google, nơi lưu phiên, giọng đọc, file ghi âm.
- Web không có nhắc học (trình duyệt không hẹn được thông báo khi đã đóng trang).
- Màn rộng: menu nằm bên trái, bài tập có phím tắt (1–4, Space, Enter, R).

## Đồng bộ giữa điện thoại và web

Đăng nhập cùng tài khoản Google trên cả hai. App tự đồng bộ khi mở và khi rời app; web đẩy
thêm mỗi phút trong lúc học vì đóng tab có thể cắt ngang lần đẩy cuối.

Trên mây chỉ có một bản. Máy nào thấy bản đó mới hơn lần đồng bộ trước của mình thì **gộp**
về rồi mới đẩy lên (`lib/data/repositories/progress_merge.dart`): thẻ giữ bản ôn gần nhất,
lịch sử ôn lấy hợp, bài học lấy điểm cao nhất, thống kê ngày lấy số lớn hơn, lịch ôn câu và
thống kê phản xạ giữ bản mới nhất.
Bản app cũ (1.2.0 trở về trước) chưa biết gộp và sẽ ghi đè → cần cập nhật app trên điện thoại.

## Kiến trúc

```
lib/
  app/            theme, router (go_router, 4 tab), chuỗi UI
  core/           widget dùng chung, pinyin utils, audio, haptics
  data/
    db/           Drift schema + migration
    content/      model nội dung + importer JSON → DB (nguồn: assets hoặc Firestore)
    remote/       client Firestore REST (chỉ đọc) + đồng bộ
    models/       domain model cho UI
    repositories/ lớp duy nhất UI được dùng để đọc/ghi dữ liệu
  features/       mỗi tính năng một thư mục (path, dictionary, review, profile, ...)
assets/
  content/hsk1/   words.json, lessons.json, grammar.json
  fonts/          Be Vietnam Pro, Noto Sans SC, Noto Serif SC (đã subset)
tool/             script tiện ích (subset font)
admin/            trang quản lý dữ liệu (HTML thuần + Firebase JS SDK)
firestore.rules   quyền Firestore: ai cũng đọc, chỉ admin ghi
```

### Nội dung vs tiến độ

- **Nội dung** (words, lessons, grammar_points) là chỉ đọc, được import từ JSON lần đầu mở app.
- Mỗi file có `contentVersion`. Tăng số này → lần mở app sau sẽ import lại file đó.
- **Tiến độ** (cards, review_logs, lesson_progress, daily_stats, settings,
  sentence_cards, word_reflexes) không bao giờ bị
  importer đụng tới, và chỉ tham chiếu nội dung qua id chuỗi ổn định (`hsk1-001`), nên
  cập nhật nội dung không làm mất tiến độ.

### Soạn nội dung HSK2, HSK3

Hai cấp này soạn ở `tool/content/hsk<N>.txt` (quy ước ghi trong `tool/gen_content.py`).
Đừng sửa thẳng file JSON vì lần dựng sau sẽ ghi đè. Sửa xong chạy:

```bash
pip install pypinyin
python tool/gen_content.py graphics.txt   # dựng JSON, sinh pinyin, báo lỗi nội dung
python tool/gen_strokes.py graphics.txt   # bổ sung nét cho chữ mới
```

Sửa nội dung đã phát hành thì nhớ tăng `CONTENT_VERSION` trong script.

### Thêm cấp độ mới (vd HSK4)

1. Tạo `assets/content/hsk4/` với `words.json` (+ `lessons.json`, `grammar.json`), `"level": 4`.
2. Thêm dòng `- assets/content/hsk4/` vào mục `assets` trong `pubspec.yaml`
   (Flutter bắt buộc khai báo từng thư mục asset). Không cần sửa code Dart.

### Quy ước pinyin trong nội dung

Pinyin có dấu, **tách từng âm tiết bằng dấu cách**: `"lǎo shī"`, `"nǐ shì lǎo shī ma?"`.
Nhờ vậy UI tô màu được theo thanh điệu từng âm tiết. Thanh điệu viết theo cách đọc
trong sách giáo khoa (`bú shì`, `yí ge`).

## Ôn tập (SRS)

- Lịch ôn theo FSRS (package `fsrs`), bọc trong `lib/data/srs/srs_scheduler.dart`.
- Mỗi từ thêm vào bộ thẻ tạo 3 thẻ: **đọc**, **nghe**, **thanh điệu**. Thẻ nghe/thanh
  chỉ mở từ ngày hôm sau khi đã học thẻ đọc, để không dồn nhiều thẻ của cùng một từ vào một ngày.
- Giới hạn thẻ mới mỗi ngày chỉnh trong tab Tôi (mặc định 10).
- Dạng bài chọn theo stability (`exercise_selector.dart`): thẻ mới → flashcard,
  yếu → trắc nghiệm nghĩa, trung bình → ghép cặp, mạnh → gõ pinyin; thẻ nghe →
  nghe chọn chữ; thẻ thanh → chọn pinyin đúng thanh. Chấm tự động: sai = Again, đúng nhưng > 8 giây = Hard, đúng nhanh = Good.
- Bản debug có mục **Công cụ dev** trong tab Tôi để tua thời gian, dùng để thử lịch ôn.

## Luyện câu, phản xạ, đóng vai

- **Kho câu** gom từ ví dụ, ngữ pháp, hội thoại và câu sắp xếp, dựng lúc chạy nên nội dung mới
  tự có mặt (`lib/data/sentences/sentence_bank.dart`). Câu chỉ mở khi đã học tới bài chứa nó và
  mọi từ trong câu đều đã gặp.
- **Dịch câu** và **Nghe câu** có 3 độ khó; "Tự động" chọn theo stability, cùng ngưỡng với thẻ từ.
  Bài gõ nhận chữ Hán hoặc pinyin không dấu. Đáp án mẫu chỉ có một, nên có nút "Câu mình cũng đúng".
- Lịch ôn câu theo FSRS nằm ở bảng `sentence_cards`, khoá là câu đã bỏ dấu câu; sửa chữ trong câu
  thì câu đó được tính là câu mới.
- **Phản xạ 60 giây**: từ hay sai hoặc trả lời chậm được hỏi nhiều hơn (`word_reflexes`). Kết quả
  không tính vào lịch FSRS vì bấm vội không có nghĩa là đã quên.
- **Đóng vai hội thoại**: app đọc một vai, người học ghi âm vai còn lại. Chưa chấm phát âm.
- **Học 10 phút**: ôn từ → dịch câu → nghe câu → phản xạ. Phần nào làm rồi trong ngày thì tự đánh dấu.

## Bài học & viết chữ

- HSK1 có 15 bài / 153 từ, HSK2 có 15 bài / 150 từ, HSK3 có 20 bài / 303 từ. Đổi cấp ở
  đầu tab Học; cấp nào cũng mở sẵn bài 1. Mỗi bài 5 bước: Từ mới → Ngữ pháp → Hội thoại → Luyện tập
  → Kiểm tra (10 câu). Đạt từ 80% thì mở khoá bài sau và từ của bài tự vào bộ thẻ ôn
  tập (từ cần viết có thêm thẻ **viết**).
- `lessons.json` chứa hội thoại và câu đã tách từ (`sentences.tokens`) cho bài sắp xếp câu.
- Viết chữ: dữ liệu nét từ Make Me a Hanzi (`assets/strokes/<mã hex>.json`, giấy phép
  Arphic — xem `assets/strokes/COPYING`). Sinh lại khi thêm nội dung:
  `python tool/gen_strokes.py <graphics.txt>`.
- Ba chế độ trên ô 米字格: Xem (animation thứ tự nét), Tập tô, Viết từ trí nhớ (chấm điểm).

## Phát âm

- `assets/pronunciation/syllables.json`: bảng pinyin (392 âm tiết, ~1090 tổ hợp âm
  tiết + thanh), mỗi tổ hợp có một chữ Hán đại diện để TTS đọc đúng âm. Sinh bằng
  `tool/gen_pinyin_chart.py` từ Unicode Unihan (`kHanyuPinlu`, `kMandarin`, `kGB0`):
  chỉ lấy chữ giản thể thông dụng mà cách đọc đó chiếm ≥ 90% (tránh chữ đa âm).
- `assets/pronunciation/drills.json`: từ luyện cặp thanh và các nhóm âm dễ nhầm
  (z/zh, c/ch, s/sh, j/q/x, -n/-ng, ü/u).
- Audio ghi âm sẵn (nếu bổ sung sau) đặt theo quy ước `assets/audio/pinyin/zhi4.mp3`
  (`v` thay cho `ü`); app tự dùng file nếu có, không có thì đọc bằng TTS.
- Ghi âm & so sánh: ghi giọng người học (tối đa 5 giây), hiện dạng sóng, nghe xen kẽ
  với mẫu. Chưa chấm điểm thanh điệu tự động.

## Firebase & trang quản lý

```
Trang admin (HTML, Firebase JS SDK, đăng nhập Google)  ──ghi──▶  Firestore
App (REST API, chỉ đọc, không cần đăng nhập)           ◀──đọc──  Firestore ──▶ SQLite trên máy
```

- App đọc Firestore qua REST (`lib/data/remote/firestore_rest.dart`), không dùng
  `firebase_core` / google-services.json. Đồng bộ chạy nền mỗi lần mở app và khi kéo
  xuống ở màn **Bộ từ của tôi**. Mất mạng thì app dùng dữ liệu đã đồng bộ lần trước.
- Đồng bộ chỉ ghi vào bảng nội dung; **tiến độ học không bao giờ bị ghi đè**.

### Cấu trúc dữ liệu Firestore

| Đường dẫn | Nội dung |
|---|---|
| `packs/{hsk1}` | `{ title, level, order, versions: { words, lessons, grammar } }` |
| `packs/{hsk1}/files/{words\|lessons\|grammar}` | `{ contentVersion, level, items: [...] }`, giống hệt file trong `assets/content/` |
| `decks/{deckId}` | `{ title, description, order, version, words: [{ id, hanzi, pinyin, meaningVi, hanViet, note }] }` |
| `users/{uid}` | Tiến độ học để đồng bộ: `{ savedAt, cards, size, format, data }`, `data` là JSON sao lưu nén gzip. Chỉ chính chủ đọc/ghi |

App so `versions.<kind>` với bản đã import và chỉ tải file có phiên bản **lớn hơn**.
Trang admin tự tăng phiên bản mỗi lần lưu. Mỗi document giới hạn 1MB (~vài nghìn từ).

### Cài đặt lần đầu

1. Tạo project trên [Firebase Console](https://console.firebase.google.com), bật
   **Firestore Database** và **Authentication → Sign-in method → Google**.
2. Rules (`firestore.rules`) cho mọi người đọc, chỉ **UID** trong danh sách admin được
   ghi (dùng UID thay vì email để không lộ email trong repo public). Đăng nhập trang
   admin một lần, lấy UID ở Console → Authentication → Users, thêm vào `isAdmin()`.
3. Deploy rules (+ trang admin lên Firebase Hosting, tuỳ chọn):
   ```bash
   firebase login
   firebase use --add            # chọn project vừa tạo
   firebase deploy --only firestore:rules,hosting
   ```
   Trang admin khi đó ở `https://<project-id>.web.app/admin/`.
4. Điền `admin/config.js` (Project settings → Your apps → Web app → Config).
   Muốn mở trang admin trên máy: `firebase serve --only hosting` (sau khi build web) rồi vào
   `http://localhost:5000/admin/` (đăng nhập Google cần chạy qua http, không mở file trực tiếp được).
5. Nạp nội dung HSK1 lên Firestore: tab **Nội dung HSK** → **+ Cấp độ** `hsk1` → với
   từng mục Từ vựng / Bài học / Ngữ pháp bấm **Nhập từ file** (chọn file trong
   `assets/content/hsk1/`) → **Lưu & tăng phiên bản**.
6. Đăng nhập Google trong app (để sao lưu tiến độ lên mây): đăng ký app Android trong
   Firebase và thêm SHA-1 của khoá ký APK, rồi lấy **Web client ID**:
   ```bash
   firebase apps:create android "Simple Chinese Android" --package-name com.simplechinese.simple_chinese
   keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
   firebase apps:android:sha:create <android-app-id> <SHA1 bỏ dấu :>
   firebase apps:sdkconfig ANDROID <android-app-id>   # oauth_client có client_type 3
   ```
   Đổi khoá ký (vd khoá release riêng) thì phải thêm SHA-1 của khoá mới, nếu không
   nút đăng nhập Google sẽ báo lỗi cấu hình.
7. Chạy app có đồng bộ: copy `firebase.env.example.json` thành `firebase.env.json`
   (đã gitignore), điền project id, Web API key và `GOOGLE_WEB_CLIENT_ID`, rồi:
   ```bash
   flutter run --dart-define-from-file=firebase.env.json
   flutter build apk --release --dart-define-from-file=firebase.env.json
   ```

### Thử trên máy với Firebase emulator (không cần project thật)

```bash
firebase emulators:start --project demo-simple-chinese   # Firestore :8080, Auth :9099, admin :5000
```

- Trang admin: `http://127.0.0.1:5000/?emulator=1` (đăng nhập bằng tài khoản giả của
  Auth emulator; emulator sinh UID ngẫu nhiên nên muốn ghi được thì tạm thêm UID đó vào
  `firestore.rules`, hoặc chạy `firebase emulators:start` với rules nới lỏng khi thử).
- App trên máy ảo Android:
  ```bash
  adb reverse tcp:8080 tcp:8080
  flutter run --dart-define=FIREBASE_PROJECT_ID=demo-simple-chinese \
              --dart-define=FIRESTORE_EMULATOR_HOST=127.0.0.1:8080
  ```
  (chỉ bản debug cho phép HTTP thường để gọi emulator).

## Bộ từ của tôi

Nhánh luyện tập riêng, ngoài lộ trình chính (tab **Ôn tập** → **Bộ từ của tôi**). Tự tạo
bộ từ trên trang admin: nhập từng dòng hoặc dán hàng loạt từ Excel/Sheets
(`汉字 | pinyin | nghĩa | hán việt | ghi chú`). Bỏ trống pinyin thì trang tự điền bằng
[pinyin-pro](https://github.com/zh-lx/pinyin-pro), và nhận cả pinyin số (`ni3 hao3`).

12 cách luyện, không dùng lịch FSRS của lộ trình chính:

| Nhớ… | Dạng bài |
|---|---|
| Nghĩa | Lật thẻ, Hán → Nghĩa, Nối Hán – Nghĩa |
| Chữ Hán | Nghĩa → Hán, Pinyin → Hán, Nghe → Hán, Ghép chữ Hán (chọn các chữ theo thứ tự) |
| Pinyin & thanh điệu | Hán → Pinyin (có phương án chỉ khác thanh), Gõ pinyin, Nghe & gõ, Nối Hán – Pinyin |
| Tổng hợp | Tự chọn dạng theo mức nhớ: từ mới → lật thẻ; đang sai → nhận diện; đã thuộc → nhớ lại chủ động |

- Mức nhớ từng từ: chưa học / đang sai (lần gần nhất sai) / đang học / đã thuộc (đúng 3 lần liên tiếp).
- Mỗi lượt ưu tiên từ đang sai, rồi từ mới; từ trả lời sai được hỏi lại một lần cuối lượt.
  Có lựa chọn **Chỉ từ đang sai**.
- Đáp án nhiễu lấy từ cùng bộ trước, thiếu thì lấy từ bộ khác và HSK, nên bộ 2 từ vẫn đủ 4 lựa chọn.
  Hỏi bằng pinyin hoặc âm thanh thì không đưa từ đồng âm (他/她) vào lựa chọn.
- Kết quả luyện tập nằm trong bảng `custom_word_stats` và có trong file sao lưu.

## Sao lưu tiến độ lên mây

Tab **Tôi** → **Tài khoản & sao lưu mây** → **Đăng nhập với Google** (không bắt buộc,
không đăng nhập thì app vẫn chạy offline). Đăng nhập dùng Google ID token đổi sang
phiên Firebase qua REST (`lib/data/remote/firebase_auth_rest.dart`), không cần
firebase_core.

- Mỗi khi app chuyển xuống nền, nếu tiến độ đã đổi (so dấu vân tay dữ liệu) thì tự đẩy
  lên `users/{uid}`, tối đa 1 lần/phút. Có nút **Sao lưu ngay** / **Khôi phục từ mây**.
- Chỉ giữ **một** bản mới nhất, không gộp giữa nhiều máy: máy nào sao lưu sau thì ghi đè.
- Đăng nhập trên máy mới mà trên mây đã có bản sao lưu → app hỏi *Khôi phục* hay *Giữ dữ
  liệu máy này*. Chưa chọn thì không tự sao lưu, để máy trống không ghi đè bản trên mây.
- Phiên đăng nhập lưu trong file riêng của app (`account.json`), không nằm trong DB nên
  không lọt vào file sao lưu.

## Font

Font CJK gốc 18–25MB nên được subset về ASCII + Latin (pinyin) + 6763 chữ GB2312 bằng
`tool/subset_fonts.py`. Giấy phép OFL nằm trong `assets/fonts/`.
