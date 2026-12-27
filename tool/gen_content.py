"""Dựng nội dung bài học (assets/content/hsk<N>/*.json) từ file soạn tay
tool/content/hsk<N>.txt.

Vì sao soạn bằng file text riêng: nhìn cả bài trong vài chục dòng, và pinyin được
sinh tự động (kèm biến điệu 一/不) nên không lệch giữa các câu.

Mỗi dòng bắt đầu bằng một ký hiệu, các cột cách nhau bằng "|":
    # tiêu đề | phụ đề                          → mở bài mới
    W chữ | pinyin | Hán Việt | nghĩa | ví dụ | dịch
    G tiêu đề | mẫu câu | giải thích            → mở điểm ngữ pháp
    E ví dụ | dịch                              → ví dụ của điểm ngữ pháp trên
    D người nói | câu | dịch                    → hội thoại
    S câu | dịch                                → bài sắp xếp câu
Câu tiếng Trung tách từ bằng dấu cách. Từ đa âm ghi rõ cách đọc: 长/zhǎng.

Cách dùng (cần: pip install pypinyin):
    python tool/gen_content.py <đường dẫn graphics.txt>
    python tool/gen_strokes.py <đường dẫn graphics.txt>
graphics.txt: xem gen_strokes.py; ở đây chỉ dùng để đếm nét.
Nhớ tăng CONTENT_VERSION khi sửa nội dung đã phát hành, nếu không app sẽ bỏ qua.
"""
import json
import os
import re
import sys

from pypinyin import Style, pinyin as toPinyin

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
CONTENT = os.path.join(ROOT, "assets", "content")
CONTENT_VERSION = 1
LEVELS = [2, 3]
MAX_EXAMPLES = 3
# Từ có tổng số nét vượt ngưỡng này chỉ cần nhận mặt chữ, không bắt viết tay.
MAX_WRITE_STROKES = 11

PUNCTUATION = {"，": ",", "。": ".", "？": "?", "！": "!", "：": ":", "；": ";", "、": ",", '"': '"'}
# Cách đọc trong câu khác với cách đọc khi đứng riêng, hoặc từ ngoài danh sách.
READINGS = {
    "个": "ge", "王": "Wáng", "李": "Lǐ", "小王": "Xiǎo Wáng", "们": "men", "的": "de",
    "了": "le", "地方": "dì fang", "哪儿": "nǎr", "这儿": "zhèr", "那儿": "nàr",
    "这个": "zhè ge", "那个": "nà ge", "哪个": "nǎ ge", "别的": "bié de",
    "这么": "zhè me", "一点": "yì diǎn", "一些": "yì xiē", "一百": "yì bǎi", "没有": "méi yǒu",
    "有点": "yǒu diǎn", "过": "guo", "一会儿": "yí huìr",
}
HANZI = re.compile(r"[一-鿿]")


class ContentError(Exception):
    pass


def toneOf(syllable):
    for tone, marks in enumerate(["āēīōūǖ", "áéíóúǘ", "ǎěǐǒǔǚ", "àèìòùǜ"], start=1):
        if any(c in marks for c in syllable.lower()):
            return tone
    return 5


class Reader:
    """Đổi câu tiếng Trung đã tách từ thành chữ liền + pinyin."""

    def __init__(self, lexicon):
        self.lexicon = lexicon
        self.guessed = {}

    def readToken(self, token):
        if token in READINGS:
            return READINGS[token]
        if token in self.lexicon:
            return self.lexicon[token]
        reading = " ".join(s[0] for s in toPinyin(token, style=Style.TONE))
        self.guessed[token] = reading
        return reading

    def tokens(self, text):
        """→ [(chữ, cách đọc hoặc None nếu là dấu câu)]"""
        result = []
        for raw in re.findall(r'[，。？！：；、"]|[^\s，。？！：；、"]+', text):
            if raw in PUNCTUATION:
                result.append((raw, None))
                continue
            hanzi, _, reading = raw.partition("/")
            result.append((hanzi, reading.replace("_", " ") or self.readToken(hanzi)))
        return result

    def read(self, text):
        tokens = applySandhi(self.tokens(text))
        out, openQuote, glue = "", False, True
        for hanzi, reading in tokens:
            if reading is None:
                mark = PUNCTUATION[hanzi]
                if mark == '"' and not openQuote:
                    out, openQuote, glue = out + ' "', True, True
                else:
                    out += mark
                    openQuote = openQuote and mark != '"'
                continue
            out += ("" if glue else " ") + reading
            glue = False
        return {"hanzi": "".join(h for h, _ in tokens), "pinyin": out.strip()}


def applySandhi(tokens):
    """一 và 不 đứng riêng đổi thanh theo âm tiết ngay sau (không qua dấu câu)."""
    result = []
    for i, (hanzi, reading) in enumerate(tokens):
        following = tokens[i + 1][1] if i + 1 < len(tokens) else None
        if following and hanzi == "不" and reading == "bù" and toneOf(following.split()[0]) == 4:
            reading = "bú"
        if following and hanzi == "一" and reading == "yī":
            falling = following == "ge" or toneOf(following.split()[0]) == 4
            reading = "yí" if falling else "yì"
        result.append((hanzi, reading))
    return result


def parse(level):
    lessons = []
    path = os.path.join(ROOT, "tool", "content", f"hsk{level}.txt")
    arity = {"#": 2, "W": 6, "G": 3, "E": 2, "D": 3, "S": 2}
    for number, line in enumerate(open(path, encoding="utf8"), start=1):
        line = line.strip()
        if not line:
            continue
        kind, cells = line[0], [c.strip() for c in line[2:].split("|")]
        if len(cells) != arity.get(kind) or not all(cells):
            raise ContentError(f"hsk{level}.txt:{number}: sai định dạng: {line}")
        if kind == "#":
            lessons.append({"head": cells, "W": [], "G": [], "D": [], "S": []})
        elif kind == "E":
            lessons[-1]["G"][-1]["examples"].append(cells)
        elif kind == "G":
            lessons[-1]["G"].append({"cells": cells, "examples": []})
        else:
            lessons[-1][kind].append(cells)
    return lessons


def loadExisting(level):
    path = os.path.join(CONTENT, f"hsk{level}", "words.json")
    return json.load(open(path, encoding="utf8"))["items"]


def strokeCounts(graphics):
    with open(graphics, encoding="utf8") as f:
        return {e["character"]: len(e["strokes"]) for e in map(json.loads, f)}


def moreExamples(word, reader, pool):
    """Gom thêm câu trong các bài đã học tới có chứa đúng từ này (cùng cách đọc)."""
    hanzi, reading, own = word[0], word[1], word[4]
    picked = [(own, word[5])]
    for text, vi in sorted(pool, key=lambda s: len(s[0])):
        if len(picked) >= MAX_EXAMPLES:
            break
        plain = text.replace(" ", "")
        if len(HANZI.findall(plain)) < 4 or any(plain == p[0].replace(" ", "") for p in picked):
            continue
        spoken = (reader.lexicon.get(hanzi), READINGS.get(hanzi), reading)
        if any(h == hanzi and r in spoken for h, r in reader.tokens(text)):
            picked.append((text, vi))
    return [{**reader.read(text), "vi": vi} for text, vi in picked]


def build(level, lessons, reader, strokes):
    words, lessonItems, grammar, pool = [], [], [], []
    for order, lesson in enumerate(lessons, start=1):
        lessonId = f"hsk{level}-l{order:02}"
        pool += [(w[4], w[5]) for w in lesson["W"]]
        pool += [(text, vi) for g in lesson["G"] for text, vi in g["examples"]]
        pool += [(text, vi) for _, text, vi in lesson["D"]]
        for w in lesson["W"]:
            total = sum(strokes.get(c, 99) for c in w[0])
            words.append({
                "id": f"hsk{level}-{len(words) + 1:03}",
                "hanzi": w[0], "pinyin": w[1], "hanViet": w[2], "meaningVi": w[3],
                "lessonId": lessonId,
                "mustWrite": total <= MAX_WRITE_STROKES,
                "examples": moreExamples(w, reader, pool),
            })
        for g in lesson["G"]:
            title, pattern, explanation = g["cells"]
            grammar.append({
                "id": f"hsk{level}-g{len(grammar) + 1:02}", "lessonId": lessonId,
                "title": title, "pattern": pattern, "explanationVi": explanation,
                "examples": [{**reader.read(t), "vi": vi} for t, vi in g["examples"]],
            })
        lessonItems.append({
            "id": lessonId, "order": order,
            "title": lesson["head"][0], "subtitle": lesson["head"][1],
            "dialogue": [{"speaker": s, **reader.read(t), "vi": vi} for s, t, vi in lesson["D"]],
            "sentences": [{"tokens": [h for h, _ in reader.tokens(t)], "vi": vi}
                          for t, vi in lesson["S"]],
        })
    return {"words": words, "lessons": lessonItems, "grammar": grammar}


def syllableCount(hanzi):
    """Số âm tiết trong câu: 儿 dính vào từ trước (哪儿, 一会儿) không tính riêng."""
    plain = re.sub(r"(?<=[哪这那])儿|(?<=会)儿", "", hanzi)
    return len(HANZI.findall(plain))


def problems(level, content, known):
    """Các lỗi khiến bài học sai hoặc bài tập bị hỏng."""
    found, seen = [], dict(known)
    for w in content["words"]:
        if w["hanzi"] in seen:
            found.append(f"{w['id']} {w['hanzi']} trùng với {seen[w['hanzi']]}")
        seen[w["hanzi"]] = w["id"]
        if w["hanzi"] not in w["examples"][0]["hanzi"]:
            found.append(f"{w['id']} ví dụ không chứa từ {w['hanzi']}")
        if len(w["hanViet"].split()) != len(HANZI.findall(w["hanzi"])):
            found.append(f"{w['id']} {w['hanzi']}: Hán Việt lệch số chữ: {w['hanViet']}")
        # Chỉ nhắc xem lại, vì từ đa âm có thể lệch với phỏng đoán của pypinyin.
        auto = " ".join(s[0] for s in toPinyin(w["hanzi"], style=Style.TONE))
        if stripTones(auto) != stripTones(w["pinyin"]):
            print(f"  xem lại {w['hanzi']}: {w['pinyin']} ≠ {auto}")
        # App tách pinyin của từ theo từng chữ nên phải khớp đúng số chữ.
        if len(w["pinyin"].split()) != len(w["hanzi"]):
            found.append(f"số âm tiết lệch: {w['hanzi']} / {w['pinyin']}")
    spoken = [*(e for w in content["words"] for e in w["examples"]),
              *(e for g in content["grammar"] for e in g["examples"]),
              *(d for l in content["lessons"] for d in l["dialogue"])]
    for s in spoken:
        if syllableCount(s["hanzi"]) != len(s["pinyin"].split()):
            found.append(f"số âm tiết lệch: {s['hanzi']} / {s['pinyin']}")
    for l in content["lessons"]:
        if len(l["sentences"]) < 2 or not l["dialogue"]:
            found.append(f"{l['id']} thiếu câu sắp xếp hoặc hội thoại")
        if not any(g["lessonId"] == l["id"] for g in content["grammar"]):
            found.append(f"{l['id']} thiếu ngữ pháp")
    return found


def stripTones(text):
    table = str.maketrans("āáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜ", "aaaaeeeeiiiioooouuuuüüüü")
    return text.lower().translate(table)


def main(graphics):
    parsed = {level: parse(level) for level in LEVELS}
    known = {w["hanzi"]: w["id"] for w in loadExisting(1)}
    lexicon = {w["hanzi"]: w["pinyin"] for w in loadExisting(1)}
    for lessons in parsed.values():
        lexicon.update({w[0]: w[1] for l in lessons for w in l["W"] if w[0] not in lexicon})
    reader, strokes, failed = Reader(lexicon), strokeCounts(graphics), False
    for level, lessons in parsed.items():
        content = build(level, lessons, reader, strokes)
        errors = problems(level, content, known)
        known.update({w["hanzi"]: w["id"] for w in content["words"]})
        for error in errors:
            print("LỖI", error)
        failed = failed or bool(errors)
        if errors:
            continue
        folder = os.path.join(CONTENT, f"hsk{level}")
        os.makedirs(folder, exist_ok=True)
        for name, items in content.items():
            with open(os.path.join(folder, f"{name}.json"), "w", encoding="utf8", newline="\n") as f:
                json.dump({"contentVersion": CONTENT_VERSION, "level": level, "items": items},
                          f, ensure_ascii=False, indent=2)
                f.write("\n")
        written = sum(w["mustWrite"] for w in content["words"])
        print(f"HSK{level}: {len(content['lessons'])} bài, {len(content['words'])} từ "
              f"({written} từ tập viết), {len(content['grammar'])} điểm ngữ pháp")
    print("Từ ngoài danh sách, pinyin tự đoán:",
          ", ".join(f"{k}={v}" for k, v in sorted(reader.guessed.items())))
    sys.exit(failed)


if __name__ == "__main__":
    main(sys.argv[1])
