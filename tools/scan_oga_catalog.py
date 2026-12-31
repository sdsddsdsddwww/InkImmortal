# -*- coding: utf-8 -*-
"""Scan GitHub repo trees of zuujis-cc0 CC0 OpenGameArt music & SFX mirrors via Git Trees API."""
import json
import os
import sys
import time
import urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

OUT_DIR = r"E:\GODOT\temp"
os.makedirs(OUT_DIR, exist_ok=True)
TOKEN = os.environ.get("GH_TOKEN", "")


def gh_json(url, retries=4):
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={
                "User-Agent": "InkImmortal-Tool",
                "Accept": "application/vnd.github+json",
                "Authorization": ("Bearer " + TOKEN) if TOKEN else "",
            })
            with urllib.request.urlopen(req, timeout=45) as resp:
                return json.loads(resp.read().decode("utf-8"))
        except Exception as e:
            if attempt == retries - 1:
                return {"error": str(e)}
            time.sleep(2.0 * (attempt + 1))


def list_repos():
    repos = []
    for page in range(1, 6):
        d = gh_json("https://api.github.com/users/zuujis-cc0/repos?per_page=100&page=%d" % page)
        if not isinstance(d, list) or not d:
            break
        repos.extend(d)
    return [r["name"] for r in repos if r.get("size", 0) > 20000]


def fetch_tree(repo):
    url = "https://api.github.com/repos/zuujis-cc0/%s/git/trees/HEAD?recursive=1" % repo
    d = gh_json(url)
    if "error" in d or "tree" not in d:
        return repo, {"error": d.get("error", "no tree"), "truncated": d.get("truncated", False)}
    blobs = [it["path"] for it in d["tree"] if it.get("type") == "blob"]
    return repo, {"files": blobs, "truncated": d.get("truncated", False)}


def main():
    names = list_repos()
    music_repos = sorted([n for n in names if n == "opengameart-music" or (n.startswith("opengameart-music-") and n.split("-")[-1].isdigit())])
    sfx_repos = sorted([n for n in names if (n.startswith("opengameart-sound-effect") or n == "opengameart-kenney-sound-effect")])
    print("music repos:", len(music_repos), "sfx repos:", len(sfx_repos), flush=True)

    for group, label in ((music_repos, "music"), (sfx_repos, "sfx")):
        result = {}
        t0 = time.time()
        with ThreadPoolExecutor(max_workers=8) as ex:
            futs = {ex.submit(fetch_tree, r): r for r in group}
            done = 0
            for f in as_completed(futs):
                r, info = f.result()
                result[r] = info
                done += 1
                if done % 10 == 0 or done == len(group):
                    print("%s %d/%d (%.1fs)" % (label, done, len(group), time.time() - t0), flush=True)
        out_path = os.path.join(OUT_DIR, "oga_%s_index.json" % label)
        with open(out_path, "w", encoding="utf-8") as fp:
            json.dump(result, fp, ensure_ascii=False)
        total_files = sum(len(v.get("files", [])) for v in result.values())
        errs = [r for r, v in result.items() if "error" in v]
        print("%s saved: files=%d errors=%s" % (label, total_files, errs), flush=True)


if __name__ == "__main__":
    main()
