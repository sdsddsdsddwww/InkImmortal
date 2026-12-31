# -*- coding: utf-8 -*-
"""Search OpenGameArt for CC0 acoustic/world/oriental/dungeon/boss music, then map to GitHub mirror files."""
import json
import os
import re
import time
import urllib.parse
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

UA = {"User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"}
MI = json.load(open(r"E:\GODOT\temp\oga_music_index.json", encoding="utf-8"))
AUDIO_EXT = (".ogg", ".mp3", ".flac", ".wav")


def fetch(url, retries=3):
    for i in range(retries):
        try:
            req = urllib.request.Request(url, headers=UA)
            with urllib.request.urlopen(req, timeout=25) as r:
                return r.read().decode("utf-8", "ignore")
        except Exception:
            time.sleep(1.5 * (i + 1))
    return ""


def clean_text(s):
    s = re.sub(r"<[^>]+>", " ", s)
    s = s.replace("&nbsp;", " ").replace("&amp;", "&")
    return re.sub(r"\s+", " ", s).strip()


def search_slugs(keyword, pages=1):
    slugs = set()
    for pg in range(pages):
        params = urllib.parse.urlencode({
            "keys": keyword,
            "field_art_type_tid[]": "12",
            "field_art_licenses_tid[]": "4",
            "sort_by": "count",
            "sort_order": "DESC",
            "items_per_page": "48",
            "page": str(pg),
        })
        html = fetch("https://opengameart.org/art-search-advanced?" + params)
        # find result content links inside main view rows (avoid sidebar forum links which use /forumtopic/)
        links = re.findall(r'href="(?:https?://opengameart\.org)?(/content/[a-z0-9\-]+)"', html)
        for l in links:
            slugs.add(l.split("/content/")[1])
    return sorted(slugs)


def parse_detail(slug):
    html = fetch("https://opengameart.org/content/" + slug)
    if not html:
        return slug, None
    lic_m = re.search(r"License\(s\):(.*?)(?:Collections:|Copyright/Attribution|File\(s\):)", html, re.S)
    lic = clean_text(lic_m.group(1)) if lic_m else ""
    auth_m = re.search(r'class="username"[^>]*>(.*?)</a>', html, re.S)
    if not auth_m:
        auth_m = re.search(r"/users/[a-z0-9\-]+\"[^>]*>(.*?)</a>", html, re.S)
    author = clean_text(auth_m.group(1)) if auth_m else ""
    title_m = re.search(r'<h1[^>]*class="title[^"]*"[^>]*>(.*?)</h1>', html, re.S)
    if not title_m:
        title_m = re.search(r"<title>(.*?)\| OpenGameArt", html, re.S)
    title = clean_text(title_m.group(1)) if title_m else slug
    tags = re.findall(r'art-search-advanced\?field_art_tags_tid=[^"]*"[^>]*>([^<]+)</a>', html)
    prev_m = re.search(r"Preview:(.*?)File\(s\):", html, re.S)
    prev = clean_text(prev_m.group(1))[:700] if prev_m else ""
    files = re.findall(r'href="https?://opengameart\.org/sites/default/files/([^"?]+)"', html)
    fav_m = re.search(r"Favorites:\s*</div>\s*<div[^>]*>\s*(\d+)", html)
    if not fav_m:
        fav_m = re.search(r"Favorites:\s*(?:&nbsp;|\s)*(\d+)", html)
    fav = int(fav_m.group(1)) if fav_m else 0
    return slug, {
        "slug": slug, "title": title, "author": author, "license": lic,
        "tags": [clean_text(t) for t in tags], "preview": prev, "fav": fav,
        "files": [urllib.parse.unquote(f) for f in files],
    }


BAD_TAG = ("chiptune", "8-bit", "8bit", "16-bit", "retro", "synthwave", "techno", "dubstep", "edm", "chipmusic", "gameboy", "game boy", "nes", "square wave")


def find_in_mirror(detail):
    """Match detail files by exact filename or fuzzy basename across indexed music repos."""
    fnames = [os.path.basename(f).lower() for f in detail["files"] if f.lower().endswith(AUDIO_EXT)]
    # prefer ogg > mp3 > flac > wav (compressed small for BGM), and '_loop'/'loop' names
    matches = []
    for repo, info in MI.items():
        for p in info.get("files", []):
            lp = p.lower()
            base = lp.split("/")[-1]
            if not lp.endswith(AUDIO_EXT) or "/._" in lp or "macosx" in lp:
                continue
            if base in fnames:
                matches.append((repo, p, "exact_name"))
            elif p.split("/")[0].lower() == detail["slug"] and lp.endswith(AUDIO_EXT) and "/._" not in lp:
                matches.append((repo, p, "slug_folder"))
    # dedupe prefer exact_name & .ogg
    seen = set()
    uniq = []
    for repo, p, why in matches:
        k = (repo, p)
        if k not in seen:
            seen.add(k)
            uniq.append({"repo": repo, "path": p, "match": why})
    # rank: exact_name first, then .ogg, then loop
    uniq.sort(key=lambda m: (0 if m["match"] == "exact_name" else 1, 0 if m["path"].endswith(".ogg") else 1, 0 if "loop" in m["path"].lower() else 1))
    return uniq


def main():
    queries = [
        "chinese", "asian", "oriental", "guzheng", "koto", "shakuhachi", "bamboo flute",
        "pentatonic", "wuxia", "wushu", "kung fu", "taiko", "zen", "japanese flute",
        "dark dungeon", "dungeon ambient", "crypt", "catacombs", "dark fantasy ambient",
        "boss battle orchestral", "epic orchestral battle", "war drums", "dark choir",
        "erhu", "pipa", "gong", "medieval flute", "asian battle",
    ]
    all_slugs = set()
    for q in queries:
        s = search_slugs(q, pages=1)
        all_slugs.update(s)
        print("query '%s': %d slugs (total %d)" % (q, len(s), len(all_slugs)), flush=True)

    details = {}
    slugs_list = sorted(all_slugs)
    with ThreadPoolExecutor(max_workers=12) as ex:
        futs = {ex.submit(parse_detail, s): s for s in slugs_list}
        for i, f in enumerate(as_completed(futs), 1):
            s, d = f.result()
            if d is not None:
                details[s] = d
            if i % 30 == 0:
                print("details %d/%d" % (i, len(slugs_list)), flush=True)

    out = []
    for s, d in details.items():
        # strict CC0 check (allow "CC0" or CC0 1.0, exclude CC-BY / GPL / OGA-BY)
        lic_clean = d["license"].replace(" ", "")
        if "CC0" not in lic_clean and "PublicDomain" not in lic_clean:
            continue
        tag_l = [t.lower() for t in d["tags"]]
        all_text = (" ".join(tag_l) + " " + d["preview"] + " " + d["title"]).lower()
        if any(b in all_text for b in BAD_TAG):
            continue
        m = find_in_mirror(d)
        if not m:
            continue
        d["mirror"] = m[:6]
        out.append(d)

    out.sort(key=lambda d: -d["fav"])
    with open(r"E:\GODOT\temp\oga_cc0_music_candidates.json", "w", encoding="utf-8") as fp:
        json.dump(out, fp, ensure_ascii=False, indent=2)
    print("CC0 non-chiptune matched candidates:", len(out))


if __name__ == "__main__":
    main()
