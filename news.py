import base64
import collections
import datetime as dt
import email.utils
import gzip
import hashlib
import html
import html.parser
import http.client
import ipaddress
import json
import math
import os
import re
import socket
import sys
import tempfile
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ElementTree
import zlib
from concurrent.futures import ThreadPoolExecutor, wait

AGENT = "Mozilla/5.0 (compatible; RSS reader)"
MAX_FEED = 8 * 1024 * 1024
MAX_PAGE = 6 * 1024 * 1024
MAX_LOGO = 512 * 1024
MAX_ITEMS = 60
MAX_TEXT = 20000
TIMEOUT = 12
FIRST_ANSWER = 4
HOUR = 3600
KEEP_TOP = 3 * 24 * HOUR
KEEP_TOPIC = 14 * 24 * HOUR
MAIN = ("top", "world")
PROXIED = ipaddress.ip_network("198.18.0.0/15")
REGIONS = ("europe", "middle_east", "africa", "asia", "north_america", "latin_america", "oceania")

own_dir = os.path.dirname(os.path.realpath(__file__))
cache_dir = sys.argv[1] if len(sys.argv) > 1 else ""


class Problem(Exception):
    def __init__(self, code):
        super().__init__(code)
        self.code = code


def answer(value):
    sys.stdout.write(json.dumps(value, ensure_ascii=False) + "\n")
    sys.stdout.flush()


def read_json(path, fallback):
    try:
        with open(path, encoding="utf-8") as file:
            value = json.load(file)
        return value if isinstance(value, type(fallback)) else fallback
    except (OSError, ValueError):
        return fallback


def write_file(path, data):
    folder = os.path.dirname(path)
    os.makedirs(folder, exist_ok=True)
    handle, draft = tempfile.mkstemp(dir=folder)
    with os.fdopen(handle, "wb") as file:
        file.write(data)
    os.replace(draft, path)


def digest(text):
    return hashlib.sha1(text.encode("utf-8", "replace")).hexdigest()[:16]


# --- requests ---


def join(base, link):
    try:
        return urllib.parse.urljoin(base, link)
    except ValueError:
        return ""


def clean_url(url):
    try:
        parts = urllib.parse.urlsplit(url.strip())
    except ValueError:
        raise Problem("bad_address") from None
    if parts.scheme not in ("http", "https") or not parts.hostname:
        raise Problem("bad_address")
    try:
        host = parts.hostname.encode("idna").decode("ascii")
        port = f":{parts.port}" if parts.port else ""
    except (UnicodeError, ValueError):
        raise Problem("bad_address") from None
    if ":" in host:
        host = f"[{host}]"
    path = urllib.parse.quote(parts.path, safe="/%:@!$&'()*+,;=~-._")
    query = urllib.parse.quote(parts.query, safe="/%:@!$&'()*+,;=~-._?")
    return urllib.parse.urlunsplit((parts.scheme, host + port, path, query, ""))


def is_public(url):
    try:
        found = socket.getaddrinfo(urllib.parse.urlsplit(url).hostname, None, type=socket.SOCK_STREAM)
        addresses = [ipaddress.ip_address(entry[4][0].split("%")[0]) for entry in found]
        return all(address.is_global or address in PROXIED for address in addresses)
    except (OSError, ValueError, UnicodeError):
        return True


class Redirects(urllib.request.HTTPRedirectHandler):
    def __init__(self, guarded):
        self.guarded = guarded

    def redirect_request(self, request, file, code, message, headers, address):
        address = clean_url(address)
        if self.guarded and not is_public(address):
            raise Problem("bad_address")
        return super().redirect_request(request, file, code, message, headers, address)


def unpack(raw, coding, limit):
    if coding not in ("gzip", "deflate"):
        return raw
    unzip = zlib.decompressobj(47 if coding == "gzip" else 15)
    return unzip.decompress(raw, limit)


def fetch(url, limit, accept, headers=None, guarded=False):
    url = clean_url(url)
    if guarded and not is_public(url):
        raise Problem("bad_address")
    ask = urllib.request.Request(url, headers={
        "User-Agent": AGENT, "Accept": accept, "Accept-Encoding": "gzip", **(headers or {})
    })
    opener = urllib.request.build_opener(Redirects(guarded), urllib.request.HTTPCookieProcessor())
    try:
        with opener.open(ask, timeout=TIMEOUT) as reply:
            until = time.monotonic() + TIMEOUT
            parts, size = [], 0
            while size < limit:
                part = reply.read1(65536)
                if not part:
                    break
                parts.append(part)
                size += len(part)
                if time.monotonic() > until:
                    raise Problem("offline")
            raw = unpack(b"".join(parts), reply.headers.get("Content-Encoding", ""), limit)
            return raw, reply.headers, reply.geturl()
    except urllib.error.HTTPError as error:
        with error:
            if error.code == 304:
                return None, error.headers, url
        raise Problem("gone" if error.code in (404, 410) else "refused") from None
    except (OSError, ValueError, EOFError, zlib.error, http.client.HTTPException):
        raise Problem("offline") from None


def decode(raw, headers):
    if raw.startswith((b"\xff\xfe", b"\xfe\xff")):
        return raw.decode("utf-16", "replace")
    named = re.search(rb"""(?:encoding|charset)\s*=\s*["']?\s*([\w-]+)""", raw[:4096])
    for name in (named.group(1).decode("ascii") if named else None, headers.get_content_charset(), "utf-8"):
        try:
            if name:
                return raw.decode({"gb2312": "gb18030", "gbk": "gb18030"}.get(name.lower(), name)).lstrip("\ufeff")
        except (LookupError, UnicodeError):
            continue
    return raw.decode("utf-8", "replace").lstrip("\ufeff")


# --- feeds ---


TAG = re.compile(r"<[^>]*>")
MORE = re.compile(r"<a\b[^>]*>[^<]*(?:\.\.\.|…|\[&#8230;\]|»|→)\s*</a>", re.I)
TRACKING = re.compile(r"^(utm_\w+|at_\w+|xtor|maca|cmp|traffic_source|fbclid|gclid|ito|smid|partner|cmpid|srnd)$", re.I)


def plain(text, limit=0):
    text = MORE.sub(" ", text or "")
    text = html.unescape(TAG.sub(" ", html.unescape(re.sub(r"(?is)<(script|style)\b.*?</\1>", " ", text))))
    text = re.sub(r"[\s\u200b\u200e\u200f\ufeff]+", " ", TAG.sub(" ", text)).strip()
    text = re.sub(r" ([.,;:!?…])(?=\s|$)", r"\1", text)
    if limit and len(text) > limit:
        text = text[:limit].rsplit(" ", 1)[0].rstrip(" ,;:.-–—") + "…"
    return text


def name_of(node):
    return node.tag.rsplit("}", 1)[-1].lower() if isinstance(node.tag, str) else ""


def parse_xml(text):
    text = re.sub(r"^\s*<\?xml.*?\?>", "", text, count=1, flags=re.S)
    text = re.sub(r"[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]", "", text).strip()
    if not text.startswith("<"):
        text = text[text.find("<"):]
    result = ([], "")
    repaired = re.sub(r"&(?!(?:amp|lt|gt|quot|apos|#\d+|#x[0-9a-fA-F]+);)", "&amp;", text)
    for candidate in (text, repaired):
        items, title, depth = [], "", []
        parser = ElementTree.XMLPullParser(["start", "end"])
        try:
            parser.feed(candidate)
            parser.close()
        except ElementTree.ParseError:
            pass
        try:
            for event, node in parser.read_events():
                name = name_of(node)
                if event == "start":
                    depth.append(name)
                    continue
                depth.pop()
                if name in ("item", "entry"):
                    items.append(node)
                elif name == "title" and not title and not {"item", "entry", "image"} & set(depth):
                    title = plain(node.text)
        except ElementTree.ParseError:
            pass
        if len(items) > len(result[0]) or not result[1]:
            result = (items, title or result[1])
        if items and candidate is text and candidate.rstrip().endswith((">", "-->")) and is_whole(candidate):
            break
    return result


def is_whole(text):
    try:
        ElementTree.fromstring(text)
        return True
    except ElementTree.ParseError:
        return False


def moment(text, zone):
    text = plain(text)
    if not text:
        return 0
    found = None
    if "," in text:
        text = re.sub(r"\s*([+-]\d{2}):(\d{2})$", r" \1\2", text)
    shift = re.search(r"\b(?:GMT|UTC)([+-]\d{1,2})(?::?(\d{2}))?$", text)
    if shift:
        text = text[:shift.start()] + f"{int(shift[1]):+03d}{shift[2] or '00'}"
    match = re.search(r"(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})[T ,]+(\d{1,2}):(\d{2})", text)
    for way in (
        lambda: email.utils.parsedate_to_datetime(text),
        lambda: dt.datetime.fromisoformat(re.sub(r"\s+([+-]\d{2}:?\d{2})$", r"\1", text)),
        lambda: dt.datetime.strptime(text, "%m/%d/%Y %I:%M:%S %p"),
        lambda: dt.datetime(*map(int, match.groups()))
    ):
        try:
            found = way()
            break
        except (ValueError, TypeError, IndexError, AttributeError, OverflowError):
            continue
    if not found:
        return 0
    if zone and (not found.tzinfo or re.search(r"(?:GMT|UTC|Z|[+-]00:?00)$", text)):
        found = found.replace(tzinfo=dt.timezone(dt.timedelta(hours=zone)))
    elif not found.tzinfo:
        found = found.replace(tzinfo=dt.timezone.utc)
    try:
        value = found.timestamp()
    except (OverflowError, ValueError, OSError):
        return 0
    return value if value > 946684800 else 0


def number(text):
    try:
        return float(str(text).strip().rstrip("px%"))
    except ValueError:
        return 0


def picture_of(node, base, swaps):
    found = []
    for child in node.iter():
        name = name_of(child)
        kind = (child.get("type") or child.get("medium") or "").lower()
        link = child.get("url") or child.get("href") or ""
        looks = re.search(r"\.(jpe?g|png|webp)(\?|$)", link, re.I)
        width = number(child.get("width") or 0)
        if name == "thumbnail" and link:
            found.append((width or 200, link))
        elif name in ("content", "enclosure", "link") and link and ("image" in kind or looks and "video" not in kind and "audio" not in kind):
            if name != "link" or child.get("rel") == "enclosure":
                found.append((width or 700, link))
        elif name in ("image", "img", "picture", "fullimage", "pic", "photo") and child is not node:
            inner = (child.text or "").strip()
            if inner.startswith("http"):
                found.append((width or 500, inner))
            elif link:
                found.append((width or 500, link))
            else:
                found += [(500, (one.text or "").strip()) for one in child if name_of(one) in ("url", "link")]
        elif name in ("description", "encoded", "summary", "content") and child.text:
            words = child.text[:MAX_TEXT]
            for tag in re.findall(r"<img\b[^>]*>", html.unescape(words) if "&lt;img" in words else words, re.I):
                source = re.search(r"""\ssrc\s*=\s*["']?([^"'\s>]+)""", tag, re.I)
                size = re.search(r"""\swidth\s*=\s*["']?(\d+)""", tag, re.I)
                if source and not (size and int(size[1]) < 100):
                    found.append((number(size[1]) if size else 300, source[1]))
                    break
    best = ""
    for _, link in sorted(found, key=lambda pair: (pair[0] > 1400, -pair[0])):
        link = join(base, html.unescape(link.strip()))
        if link.startswith("http://"):
            link = "https://" + link[7:]
        if not link.startswith("https://") or len(link) > 1500 or re.search(r"\.svg|/pixel|feedburner|spacer|blank\.|doubleclick", link, re.I):
            continue
        best = link
        break
    for old, new in swaps:
        best = re.sub(old, new, best)
    return best


def tidy_link(link):
    parts = urllib.parse.urlsplit(link)
    query = [pair for pair in parts.query.split("&") if pair and not TRACKING.match(pair.split("=", 1)[0])]
    fragment = "" if re.search(r"rss|xtor|utm|ref=", parts.fragment, re.I) else parts.fragment
    return urllib.parse.urlunsplit((parts.scheme, parts.netloc, parts.path, "&".join(query), fragment))


def read_items(text, address, source):
    nodes, title = parse_xml(text)
    items, seen = [], set()
    for node in nodes[:MAX_ITEMS * 3]:
        fields = {}
        for child in node:
            fields.setdefault(name_of(child), child)

        def text_of(*names):
            for name in names:
                if name in fields and (fields[name].text or len(fields[name])):
                    return "".join(fields[name].itertext())[:MAX_TEXT]
            return ""

        links = [child for child in node if name_of(child) == "link"]
        link = next((one.get("href") for one in links if one.get("href") and one.get("rel", "alternate") == "alternate"), None)
        link = link or next((one.text for one in links if one.text and one.text.strip()), None) or text_of("guid", "id")
        link = join(address, link.strip())
        heading = plain(text_of("title"), 260)
        if not heading or not link.startswith(("http://", "https://")) or len(link) > 2000:
            continue
        link = tidy_link(link)
        if link in seen:
            continue
        seen.add(link)
        summary = plain(text_of("description", "summary", "encoded", "content"), 420)
        if summary.lower().startswith(heading.lower()[:80]) and len(summary) < len(heading) + 20:
            summary = ""
        items.append({
            "id": digest(link), "title": heading, "text": summary, "link": link,
            "picture": picture_of(node, address, source.get("swap", [])),
            "time": moment(text_of("pubdate", "date", "published", "updated", "modified"), source.get("zone", 0))
        })
        if len(items) == MAX_ITEMS:
            break
    return items, title


ACCEPT_FEED = "application/rss+xml, application/atom+xml, application/rdf+xml, application/xml;q=0.9, text/xml;q=0.9, */*;q=0.5"


def load_feed(url, source, max_age, offline):
    path = os.path.join(cache_dir, "feeds", digest(url) + ".json")
    kept = read_json(path, {})
    now = time.time()
    if not isinstance(kept.get("items"), list) or kept.get("url") != url:
        kept = {}
    if offline or kept and 0 <= now - kept.get("time", 0) < max_age:
        return kept.get("items", []), kept.get("error", ""), kept.get("time", 0)
    headers = {}
    if kept.get("tag"):
        headers["If-None-Match"] = kept["tag"]
    if kept.get("modified"):
        headers["If-Modified-Since"] = kept["modified"]
    error = ""
    try:
        raw, given, address = fetch(url, MAX_FEED, ACCEPT_FEED, headers)
        if raw is not None:
            items, _ = read_items(decode(raw, given), address, source)
            if not items:
                raise Problem("empty")
            before = {item["id"]: item["time"] for item in kept.get("items", [])}
            for item in items:
                if item["time"] > now:
                    item["time"] = min(now, before.get(item["id"]) or now)
            kept = {"url": url, "items": items, "tag": given.get("ETag", ""), "modified": given.get("Last-Modified", "")}
    except Problem as problem:
        error = problem.code
    if not error:
        kept["time"] = now
    kept["error"] = error
    if kept.get("items"):
        try:
            write_file(path, json.dumps(kept, ensure_ascii=False).encode())
        except OSError as problem:
            print(f"cache: {problem.strerror}", file=sys.stderr)
    return kept.get("items", []), error, kept.get("time", 0)


# --- places ---


SPACELESS = ("ja", "zh", "zh_TW")
ENDINGS = {
    "en": "s?", "vi": "", "hi": "[\u0900-\u097f]{0,2}", "bn": "[\u0980-\u09ff]{0,4}", "ko": r"\w{0,6}",
    "de": r"\w{0,3}", "nl": r"\w{0,2}", "fr": r"\w{0,3}", "es": r"\w{0,3}", "it": r"\w{0,3}", "pt": r"\w{0,3}",
    "id": r"(?:nya)?", "ar": r"\w{0,3}", "fa": r"\w{0,3}", "he": r"\w{0,3}",
}
OPENINGS = {"ar": "(?:[وفبلك]?(?:ال)?|لل)", "he": "[והבלמשכ]{0,2}", "fa": ""}
PEOPLE = {"Jordan", "Chad", "Georgia", "Israel", "Paris", "London", "Sydney", "Santiago", "Victoria"}


def fold(word):
    return word.lower().replace("\u0307", "")


class Places:
    def __init__(self):
        self.regions = read_json(os.path.join(own_dir, "places", "regions.json"), {})
        self.languages = {}

    def language(self, name):
        if name not in self.languages:
            words = read_json(os.path.join(own_dir, "places", f"{name}.json"), {}).get("words", {})
            lookup = {fold(word): (code, word) for word, code in words.items()}
            options = "|".join(re.escape(word) for word in sorted(lookup, key=len, reverse=True))
            if not options:
                self.languages[name] = None
            elif name in SPACELESS:
                self.languages[name] = (re.compile(f"({options})", re.I), lookup)
            else:
                opening, ending = OPENINGS.get(name, ""), ENDINGS.get(name, r"\w{0,4}")
                self.languages[name] = (re.compile(rf"(?<!\w){opening}({options}){ending}(?!\w)", re.I), lookup)
        return self.languages[name]

    def find(self, title, text, language, home):
        known = self.language(language)
        codes, regions = [], []
        if not known:
            return codes, regions
        pattern, lookup = known
        for part in (title, text):
            for match in pattern.finditer(part):
                code, word = lookup.get(fold(match[1]), ("", ""))
                if not code:
                    continue
                if word[0].isupper() and not match[1][0].isupper():
                    continue
                if word.isupper() and not match[1].isupper():
                    continue
                if word in PEOPLE and re.match(r"['’]?\s+[A-Z]", part[match.end():]) and language == "en" and re.search(r"[A-Z]\w+\s$", part[:match.start()]) is None:
                    if word in ("Jordan", "Chad"):
                        continue
                if word in ("Jordan", "Chad", "Paris") and re.search(r"[A-Z]\w+\s$", part[:match.start()]):
                    continue
                if code == "GE" and word == "Georgia" and home == "US":
                    continue
                if code in REGIONS:
                    if code not in regions:
                        regions.append(code)
                elif code not in codes:
                    codes.append(code)
        codes = codes[:5]
        for code in codes:
            for region in self.regions.get(code, []):
                if region not in regions:
                    regions.append(region)
        return codes, regions


# --- grouping ---


WORD = re.compile(r"\w+")
CJK = re.compile(r"[\u3040-\u30ff\u3400-\u9fff\uac00-\ud7af]")


def terms(text, language):
    if language in SPACELESS:
        joined = "".join(CJK.findall(text))
        latin = [word.lower() for word in re.findall(r"[A-Za-z0-9]{2,}", text)]
        return [joined[i:i + 2] for i in range(len(joined) - 1)] + latin
    cut = 3 if language == "ko" else 6
    return [word[:cut] for word in WORD.findall(text.lower()) if len(word) > 2 or word.isdigit() and len(word) > 1]


def group(items):
    counts, vectors = collections.Counter(), []
    for item in items:
        weights = collections.Counter()
        for term in terms(item["title"], item["lang"]):
            weights[term] += 2
        for term in terms(item["text"][:220], item["lang"]):
            weights[term] += 0.7
        vectors.append(weights)
        counts.update(weights.keys())
    total = len(items)
    for index, weights in enumerate(vectors):
        scaled = {term: min(weight, 3) * math.log(1 + total / counts[term]) for term, weight in weights.items() if counts[term] <= max(3, total * 0.2)}
        length = math.sqrt(sum(value * value for value in scaled.values())) or 1
        vectors[index] = {term: value / length for term, value in scaled.items()}
    groups, where = [], collections.defaultdict(set)
    order = sorted(range(total), key=lambda index: items[index]["time"])
    for index in order:
        item, vector = items[index], vectors[index]
        near = collections.Counter()
        for term in vector:
            near.update(where[term])
        best, score = None, 0
        for number_, shared in near.most_common(40):
            if shared < 2:
                break
            entry = groups[number_]
            if item["time"] and entry["time"] and item["time"] - entry["time"] > 40 * HOUR:
                continue
            likeness = [sum(value * vectors[member].get(term, 0) for term, value in vector.items()) for member in entry["members"]]
            value = 0.5 * max(likeness) + 0.5 * sum(likeness) / len(likeness)
            if value > score:
                best, score = number_, value
        if best is not None and score > 0.28:
            groups[best]["members"].append(index)
            groups[best]["time"] = max(groups[best]["time"], item["time"])
        else:
            best = len(groups)
            groups.append({"members": [index], "time": item["time"]})
        for term in vector:
            where[term].add(best)
    return [entry["members"] for entry in groups]


def build(entries, now):
    by_language = collections.defaultdict(list)
    for item in entries:
        by_language[item["lang"]].append(item)
    stories = []
    for items in by_language.values():
        for members in group(items):
            members = [items[index] for index in members]
            sources = {}
            for item in members:
                sources[item["source"]] = max(sources.get(item["source"], 0), item["weight"])
            newest = max(item["time"] for item in members)
            age = (now - newest) / HOUR if newest else 24
            lead = max(members, key=lambda item: (item["weight"] + (0.35 if item["picture"] else 0) + (0.15 if item["text"] else 0) - (now - item["time"]) / HOUR / 40, item["time"]))
            others, seen = [], {lead["source"]}
            for item in sorted(members, key=lambda item: -item["time"]):
                if item["source"] not in seen:
                    seen.add(item["source"])
                    others.append(brief(item))
            codes = [code for code, _ in collections.Counter(code for item in members for code in item["places"]).most_common(6)]
            story = dict(brief(lead), sections=sorted({one for item in members for one in item["sections"]}), places=codes,
                         regions=sorted({region for item in members for region in item["regions"]}),
                         others=others, count=len(sources), score=sum(sources.values()) * math.exp(-age / 16),
                         newest=int(newest * 1000), ids=[item["id"] for item in members])
            stories.append(story)
    stories.sort(key=lambda story: -story["score"])
    result, recent = [], collections.deque(maxlen=5)
    while stories:
        pick = max(range(min(12, len(stories))), key=lambda index: stories[index]["score"] * (1 if stories[index]["count"] > 1 else 0.72 ** recent.count(stories[index]["source"])))
        story = stories.pop(pick)
        recent.append(story["source"])
        result.append(story)
    return result


def brief(item):
    return {key: item[key] for key in ("id", "source", "title", "text", "link", "picture", "lang")} | {"time": int(item["time"] * 1000)}


def load(ask):
    catalogue = {one["id"]: one for one in read_json(os.path.join(own_dir, "sources.json"), [])}
    chosen = [catalogue[name] for name in ask.get("sources", []) if name in catalogue]
    for one in ask.get("own", []):
        chosen.append({"id": one["id"], "lang": one.get("lang", "en"), "country": "", "feeds": {one.get("section", "top"): one["url"]}})
    wanted = [name for name in ask.get("sections", []) if name not in MAIN]
    jobs = []
    for source in chosen:
        for name, url in source["feeds"].items():
            if name in MAIN or name in wanted or len(source["feeds"]) == 1 and not wanted:
                jobs.append((source, name, url))
    places, results, lock = Places(), {}, threading.Lock()

    def run(job):
        source, name, url = job
        try:
            result = load_feed(url, source, ask.get("age", 1800), ask.get("offline", False))
        except Exception as error:
            print(f"{source['id']} {name}: {type(error).__name__} {error}", file=sys.stderr)
            result = ([], "unreadable", 0)
        with lock:
            results[(source["id"], name)] = result

    def show(done):
        now = time.time()
        entries, state = {}, {}
        with lock:
            ready = dict(results)
        for source, name, _ in jobs:
            if (source["id"], name) not in ready:
                continue
            items, error, updated = ready[(source["id"], name)]
            mine = state.setdefault(source["id"], {"count": 0, "error": "", "time": 0})
            mine["time"] = max(mine["time"], int(updated * 1000))
            if error and (name in MAIN or len(source["feeds"]) == 1):
                mine["error"] = error
            for position, item in enumerate(items):
                limit = KEEP_TOP if name in MAIN else KEEP_TOPIC
                if item["time"] and now - item["time"] > limit:
                    continue
                key = (source["id"], item["id"])
                entry = entries.get(key)
                if not entry:
                    codes, regions = places.find(item["title"], item["text"], source["lang"], source["country"])
                    entry = entries[key] = dict(item, source=source["id"], lang=source["lang"], places=codes, regions=regions, sections=[], weight=0)
                    mine["count"] += 1
                entry["sections"].append(name)
                if name in REGIONS and name not in entry["regions"]:
                    entry["regions"].append(name)
                share = {"top": 1, "world": 0.7}.get(name, 0.5)
                entry["weight"] = max(entry["weight"], share / (1 + position / 10))
            if source.get("wide") or "world" not in source["feeds"]:
                for item in items if name == "top" else []:
                    entry = entries.get((source["id"], item["id"]))
                    abroad = entry and any(code != source["country"] for code in entry["places"])
                    if entry and "world" not in entry["sections"] and (source.get("wide") or abroad):
                        entry["sections"].append("world")
        for mine in state.values():
            if mine["count"] > 0 and mine["error"] in ("empty", "gone"):
                mine["error"] = ""
        heads = [item for item in entries.values() if set(item["sections"]) & set(MAIN)]
        rest = [item for item in entries.values() if not set(item["sections"]) & set(MAIN)]
        rest.sort(key=lambda item: -item["time"])
        answer({"stories": build(heads[:900] + rest[:900], now), "sources": state, "done": done})

    if not jobs:
        answer({"stories": [], "sources": {}, "done": True})
        return
    with ThreadPoolExecutor(min(24, len(jobs))) as pool:
        running = [pool.submit(run, job) for job in jobs]
        if wait(running, FIRST_ANSWER).not_done:
            show(False)
            wait(running)
        show(True)
    prune(os.path.join(cache_dir, "feeds"), 14 * 24 * HOUR)


def prune(folder, age):
    try:
        for entry in os.scandir(folder):
            if entry.is_file(follow_symlinks=False) and time.time() - entry.stat().st_mtime > age:
                os.remove(entry.path)
    except OSError:
        pass


# --- articles ---


VOID = {"area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "source", "track", "wbr"}
SKIPPED = {"script", "style", "noscript", "template", "svg", "iframe", "form", "button", "select", "nav", "footer", "aside", "figure", "figcaption", "dialog", "video", "audio", "object", "canvas", "menu", "textarea", "time"}
STRICT = {"script", "style", "noscript", "template", "svg", "iframe", "button", "select", "nav", "footer", "figcaption", "dialog", "textarea"}
BLOCKS = {"p", "h2", "h3", "h4", "blockquote", "li"}
JUNK = re.compile(
    r"(^|[\s_-])(related|recommend\w*|promo\w*|newsletter|share|sharing|social|comments?|cookie\w*|advert\w*|ads?|caption|credits?|byline|author\w*|"
    r"tags?|topics?|subscribe\w*|subscription|paywall|breadcrumbs?|sidebar|most[-_]read|read[-_]?more|readmore|more[-_]on|footer|copyright|consent|modal|popup|"
    r"teaser\w*|banner|sponsor\w*|outbrain|taboola|livechat|metadata|toolbar|audio|player|gallery|hidden|sr-only|visually-hidden|onward|signup|sign-up)($|[\s_-])", re.I)


class Node:
    __slots__ = ("tag", "attrs", "children", "parent", "depth", "score", "weight")

    def __init__(self, tag, attrs, parent):
        self.tag, self.attrs, self.parent = tag, attrs, parent
        self.children, self.score, self.weight = [], 0, 0
        self.depth = parent.depth + 1 if parent else 0

    def text(self, tidy=True):
        parts, stack = [], [self]
        while stack:
            node = stack.pop()
            if isinstance(node, str):
                parts.append(node)
            elif node.tag == "br":
                parts.append(" ")
            elif node.tag not in SKIPPED:
                stack.extend(reversed(node.children))
        text = re.sub(r"\s+", " ", "".join(parts))
        return text.strip() if tidy else text

    def lines(self):
        lines, line, breaks = [], "", 0
        for child in self.children:
            if isinstance(child, str):
                line += child
                breaks = 0 if child.strip() else breaks
            elif child.tag == "br":
                breaks += 1
                line += " "
                if breaks > 1:
                    lines.append(line)
                    line = ""
            elif child.tag not in SKIPPED and child.tag not in BLOCKS and child.tag not in ("div", "h1", "ul", "ol", "table"):
                line += child.text(False)
                breaks = 0
        return [line for line in (re.sub(r"\s+", " ", line).strip() for line in lines + [line]) if line]

    def walk(self):
        stack = [self]
        while stack:
            node = stack.pop()
            yield node
            stack.extend(child for child in reversed(node.children) if not isinstance(child, str))


class Page(html.parser.HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.root = Node("root", {}, None)
        self.here = self.root

    def handle_starttag(self, tag, attrs):
        if tag == "p" and self.here.tag == "p" or tag == "li" and self.here.tag == "li":
            self.here = self.here.parent
        node = Node(tag, {name: value or "" for name, value in attrs}, self.here)
        self.here.children.append(node)
        if tag not in VOID and node.depth < 400:
            self.here = node

    def handle_startendtag(self, tag, attrs):
        self.here.children.append(Node(tag, {name: value or "" for name, value in attrs}, self.here))

    def handle_endtag(self, tag):
        node = self.here
        for _ in range(60):
            if node is self.root:
                return
            if node.tag == tag:
                self.here = node.parent
                return
            if node.tag in ("article", "main", "body") and tag in ("p", "span", "a", "div"):
                return
            node = node.parent

    def handle_data(self, data):
        self.here.children.append(data)


def label(node):
    return " ".join(node.attrs.get(name, "") for name in ("class", "id", "data-component"))


def is_paragraph(node):
    if node.tag == "p" or node.tag == "div" and "paragraph" in label(node).lower() and not any(child.tag == "p" for child in node.walk()):
        return True
    return node.tag in ("div", "section", "td") and sum(len(child.strip()) for child in node.children if isinstance(child, str)) > 120


def weigh(page):
    for node in page.root.walk():
        if is_paragraph(node):
            size = len(node.text()) if node.tag == "p" else sum(len(child) for child in node.children if isinstance(child, str))
            while size >= 40 and node:
                node.weight += size
                node = node.parent


def is_junk(node, page):
    whole = page.root.weight
    while node:
        if node.tag in STRICT:
            return True
        if node.weight < whole * 0.5 and node.tag not in ("article", "main", "body", "html"):
            if node.tag in SKIPPED or "hidden" in node.attrs or node.attrs.get("aria-hidden") == "true" or JUNK.search(label(node)):
                return True
        node = node.parent
    return False


def behind_wall(page):
    walled = sum(len(node.text()) for node in page.root.walk() if is_paragraph(node) and in_wall(node))
    return walled > page.root.weight * 0.25


def in_wall(node):
    while node and node.tag not in STRICT:
        if node.tag not in ("body", "html", "main") and re.search(r"(^|[\s_-])paywall(ed)?([\s_-]|$)", label(node), re.I):
            return True
        node = node.parent
    return False


def link_share(node, length):
    linked = sum(len(child.text()) for child in node.walk() if child.tag == "a")
    return linked / max(1, length)


def linked_data(page):
    found, stack = [], []
    for node in page.root.walk():
        if node.tag == "script" and "ld+json" in node.attrs.get("type", ""):
            try:
                stack.append(json.loads("".join(child for child in node.children if isinstance(child, str)), strict=False))
            except (ValueError, RecursionError):
                continue
    while stack and len(found) < 400:
        value = stack.pop()
        if isinstance(value, list):
            stack.extend(value)
        elif isinstance(value, dict):
            found.append(value)
            stack.extend(inner for key, inner in value.items() if key in ("@graph", "mainEntity", "mainEntityOfPage") and isinstance(inner, (dict, list)))
    return found


def meta(page, *names):
    for wanted in names:
        for node in page.root.walk():
            if node.tag == "meta" and (node.attrs.get("property") == wanted or node.attrs.get("name") == wanted) and node.attrs.get("content"):
                return node.attrs["content"].strip()
    return ""


def is_scrap(text):
    return len(text) < 45 and not re.search(r"[.!?…。！？।؟։\"”»]$", text)


def widest(node):
    above = node.parent
    while above and above.tag not in ("body", "html", "root"):
        if above.tag == "article":
            return above
        above = above.parent
    return node


def article_blocks(page, title):
    weigh(page)
    candidates = []
    for node in page.root.walk():
        if not is_paragraph(node):
            continue
        text = node.text()
        if len(text) < 40 or is_junk(node, page) or link_share(node, len(text)) > 0.5:
            continue
        value = 1 + min(len(text) / 100, 4) + text.count(",") * 0.2
        parent, share = node.parent, 1
        for _ in range(4):
            if not parent or parent.tag in ("body", "html", "root"):
                break
            if not parent.score:
                candidates.append(parent)
            parent.score += value * share
            share *= 0.72
            parent = parent.parent
    if not candidates:
        return []
    best = max(candidates, key=lambda node: node.score * (1.3 if node.tag in ("article", "main") else 1))
    best = widest(best)
    blocks, seen = [], set()
    for node in best.walk():
        custom = node.tag not in BLOCKS and is_paragraph(node)
        if node.tag not in BLOCKS and not custom:
            continue
        inner = [child for child in node.walk() if child is not node and child.tag in BLOCKS]
        if inner and not custom and node.tag not in ("li", "blockquote") or node.tag != "blockquote" and any_parent(node, "blockquote", best):
            continue
        if node.tag == "p" and any_parent(node, "li", best) or is_junk(node, page):
            continue
        lines = node.lines()
        if len(lines) > 1:
            blocks += [{"kind": "text", "text": line} for line in lines]
            continue
        text = node.text()
        if not text or text in seen or text == title:
            continue
        share = link_share(node, len(text))
        if node.tag == "li" and (len(text) < 30 or share > 0.4) or share > 0.75 and len(text) < 160 or node.tag.startswith("h") and share > 0.5:
            continue
        seen.add(text)
        kind = "head" if node.tag.startswith("h") else ("quote" if node.tag == "blockquote" else ("point" if node.tag == "li" else "text"))
        blocks.append({"kind": kind, "text": text[:6000]})
    while blocks and (blocks[0]["kind"] == "head" or is_scrap(blocks[0]["text"])):
        blocks.pop(0)
    while blocks and (blocks[-1]["kind"] == "head" or is_scrap(blocks[-1]["text"])):
        blocks.pop()
    return blocks[:400]


def read(ask):
    raw, headers, address = fetch(ask["url"], MAX_PAGE, "text/html,application/xhtml+xml;q=0.9,*/*;q=0.5", {"Accept-Language": ask.get("lang", "en").replace("_", "-") + ",en;q=0.5"}, True)
    if "html" not in headers.get("Content-Type", "html"):
        raise Problem("unreadable")
    text = decode(raw, headers)
    if urllib.parse.urlsplit(address).hostname.endswith("dw.com"):
        text = re.sub(r"</a>(?=\w)", "</a> ", text)
    page = Page()
    page.feed(text)
    data = linked_data(page)
    articles = [one for one in data if re.search(r"Article|Posting|Report", str(one.get("@type", "")))]
    closed = any(str(one.get("isAccessibleForFree", "")).lower() in ("false", "http://schema.org/false") for one in articles)
    title = plain(meta(page, "og:title", "twitter:title"))
    blocks = article_blocks(page, title)
    closed = closed or behind_wall(page)
    size = sum(len(block["text"]) for block in blocks)
    body = max((one["articleBody"] for one in articles if isinstance(one.get("articleBody"), str)), key=len, default="")
    body = re.sub(r"(?i)<br\s*/?>|</p>", "\n", html.unescape(body))
    if len(body) > size * 1.6 and len(body) > 300:
        lines = [plain(line) for line in re.split(r"\n+", body)]
        blocks = [{"kind": "text", "text": text} for line in lines if line for text in in_parts(line)][:400]
        size = len(body)
    picture = join(address, meta(page, "og:image", "twitter:image"))
    writer = next((one.get("author") for one in articles if one.get("author")), "")
    writers = [str(one.get("name") or "") if isinstance(one, dict) else str(one) for one in (writer if isinstance(writer, list) else [writer]) if one]
    answer({
        "blocks": [] if closed or size < 250 else blocks, "closed": closed,
        "picture": picture if picture.startswith("https://") else "",
        "author": ", ".join(plain(name) for name in writers[:3] if name and "http" not in name)[:120]
    })


def in_parts(line):
    if len(line) < 700:
        return [line]
    parts, current = [], ""
    for sentence in re.split(r"(?<=[.!?。！？।؟…])\s*(?=\S)", line):
        current += (" " if current and sentence[:1].isascii() else "") + sentence
        if len(current) > 380:
            parts.append(current)
            current = ""
    return parts + ([current] if current else [])


def any_parent(node, tag, top):
    node = node.parent
    while node and node is not top:
        if node.tag == tag:
            return True
        node = node.parent
    return False


# --- finding feeds ---


def find(ask):
    text = ask["text"].strip()
    if not re.match(r"https?://", text, re.I):
        text = "https://" + re.sub(r"^\w+:/*", "", text)
    raw, headers, address = fetch(text, MAX_PAGE, ACCEPT_FEED + ", text/html;q=0.8")
    text = decode(raw, headers)
    items, title = read_items(text, address, {})
    if items:
        answer({"feeds": [describe(address, title, items, text)]})
        return
    page = Page()
    page.feed(text)
    links = []
    for node in page.root.walk():
        if node.tag == "link" and re.search(r"(rss|atom)\+xml", node.attrs.get("type", ""), re.I) and node.attrs.get("href"):
            links.append(join(address, node.attrs["href"]))
    links = [link for link in dict.fromkeys(links) if "comments" not in link][:6]
    links = links or [urllib.parse.urljoin(address, path) for path in ("/feed", "/rss", "/rss.xml", "/feed.xml", "/atom.xml", "/index.xml")]

    def look(link):
        try:
            raw, headers, address = fetch(link, MAX_FEED, ACCEPT_FEED)
            text = decode(raw, headers)
            items, title = read_items(text, address, {})
            return describe(address, title, items, text) if items else None
        except Problem:
            return None

    with ThreadPoolExecutor(6) as pool:
        feeds = [feed for feed in pool.map(look, links) if feed]
    feeds = list({feed["url"]: feed for feed in feeds}.values())
    if not feeds:
        raise Problem("no_feed")
    answer({"feeds": feeds})


def describe(address, title, items, text):
    host = urllib.parse.urlsplit(address).hostname or ""
    said = re.search(r"""(?:<(?:dc:)?language>\s*(?:<!\[CDATA\[)?|xml:lang=["'])([a-z]{2})(-\w+)?""", text, re.I)
    language = said[1].lower() if said else "en"
    if language == "zh" and (said[2] or "").lower() in ("-tw", "-hk", "-hant"):
        language = "zh_TW"
    return {"url": address, "name": (title or re.sub(r"^(www|feeds?|rss)\.", "", host))[:80], "lang": language, "count": len(items), "sample": items[0]["title"]}


# --- logos ---


KINDS = {b"\x89PNG": "png", b"\xff\xd8\xff": "jpg", b"\x00\x00\x01\x00": "ico", b"GIF8": "gif", b"RIFF": "webp"}


def logo(entry):
    folder = os.path.join(cache_dir, "logos")
    name = digest(entry["id"])
    for ending in KINDS.values():
        path = os.path.join(folder, f"{name}.{ending}")
        if os.path.exists(path) and time.time() - os.path.getmtime(path) < 60 * 24 * HOUR:
            return path
    miss = os.path.join(folder, name + ".none")
    if os.path.exists(miss) and time.time() - os.path.getmtime(miss) < 7 * 24 * HOUR:
        return ""
    links, reached = [], True
    try:
        raw, headers, address = fetch(entry["site"], MAX_PAGE, "text/html,*/*;q=0.5", None, True)
        page = Page()
        page.feed(decode(raw, headers))
        for node in page.root.walk():
            kind = node.attrs.get("rel", "").lower()
            if node.tag == "link" and "icon" in kind and "mask" not in kind and node.attrs.get("href"):
                size = number(node.attrs.get("sizes", "").split("x")[0]) or (170 if "apple" in kind else 32)
                if not node.attrs["href"].split("?")[0].endswith(".svg"):
                    links.append((abs(size - 160) + (400 if size < 48 else 0), join(address, node.attrs["href"])))
    except Problem as problem:
        address, reached = entry["site"], problem.code != "offline"
    links = [link for _, link in sorted(links)][:3] + [urllib.parse.urljoin(address, "/apple-touch-icon.png"), urllib.parse.urljoin(address, "/favicon.ico")]
    for link in dict.fromkeys(links):
        try:
            if link.startswith("data:image/png;base64,"):
                raw = base64.b64decode(link.split(",", 1)[1])
            else:
                raw, _, _ = fetch(link, MAX_LOGO, "image/png,image/*;q=0.8", None, True)
            ending = next((value for start, value in KINDS.items() if raw.startswith(start)), "")
            if ending and len(raw) > 100:
                path = os.path.join(folder, f"{name}.{ending}")
                write_file(path, raw)
                return path
        except (Problem, ValueError):
            continue
    if reached:
        write_file(miss, b"")
    return ""


def logos(ask):
    def run(entry):
        try:
            path = logo(entry)
        except Exception as error:
            print(f"{entry['id']}: {type(error).__name__} {error}", file=sys.stderr)
            path = ""
        if path:
            answer({"id": entry["id"], "path": path})

    with ThreadPoolExecutor(6) as pool:
        list(pool.map(run, ask["sites"]))


if __name__ == "__main__":
    request = json.load(sys.stdin)
    try:
        {"load": load, "read": read, "find": find, "logos": logos}[request["do"]](request)
    except Problem as problem:
        answer({"error": problem.code})
    except RecursionError:
        answer({"error": "unreadable"})
