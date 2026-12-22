#!/usr/bin/env python3
"""Writes the permission rules for one Gemini pass. Called by leg.sh.

Usage: gemini-rules.py <rules file> <run folder> <dir> [<extra readable path> ...]

agy enforces deny rules only for exact paths and whole folders: a wildcard is
accepted and ignored (tested on 1.6.2). So every env and key file in reach is
listed one by one, at any depth. agy checks a link against its real target, so
links that leave the readable folders are listed too. If a folder cannot be
read, or the list would be absurd, nothing is written and the pass must not
start.
"""
import json
import os
import re
import sys

STORES = (".claude.json .claude/.credentials.json .claude/projects .pgpass .my.cnf .vault-token .azure .codex .gemini .aws .ssh .gnupg .netrc .npmrc "
          ".pypirc .git-credentials .docker .kube .config/gh .config/gcloud Library/Keychains").split()
SECRET = re.compile(r"^(\.env.*|\.netrc|\.npmrc|\.pypirc|\.git-credentials|\.pgpass|credentials(\.json)?|secrets?\.(json|ya?ml|toml|env)|id_(rsa|dsa|ecdsa|ed25519).*"
                    r"|.*\.(pem|key|p12|pfx|jks|keystore|kdbx))$", re.I)
LIMIT = 5000


def stop(msg):
    sys.exit("rules: " + msg)


def rule(path):
    if re.search(r"[()*?\[\]\x00-\x1f]", path):
        stop("this path needs a rule but holds a character the rules cannot carry; move it or leave it out: %r" % path)
    return "read_file(%s)" % path


def main():
    out, run, *roots = sys.argv[1:]
    run = os.path.realpath(run)
    roots = [os.path.realpath(r) for r in roots]
    deny = [os.path.join(run, "out"), os.path.join(run, "private")]
    for home in {os.path.expanduser("~"), os.path.realpath(os.path.expanduser("~"))}:
        deny += [os.path.join(home, s) for s in STORES]

    for root in roots:
        for d in deny:
            if root == d or root.startswith(d + os.sep):
                stop("%s is inside a blocked folder" % root)
    links = []

    def fail(err):
        stop("cannot list %s" % err.filename)

    for root in roots:
        if os.path.isfile(root):
            continue  # named on purpose, and already scanned by leg.sh
        for here, dirs, files in os.walk(root, onerror=fail):
            if ".git" in dirs:
                deny.append(os.path.join(here, ".git"))
                dirs.remove(".git")
            for name in files + dirs:
                path = os.path.join(here, name)
                if SECRET.match(name):
                    deny.append(path)
                if os.path.islink(path):
                    real = os.path.realpath(path)
                    if SECRET.match(os.path.basename(real)) or not any(
                            real == r or real.startswith(r + os.sep) for r in roots):
                        links += [path, real]
            if len(deny) + len(links) > LIMIT:
                stop("more than %d files to block under %s; point --dir at a smaller folder or a clean checkout" % (LIMIT, root))
    # A link to a parent of a readable folder must not block the folder itself.
    links = [d for d in links if not any(r == d or r.startswith(d.rstrip(os.sep) + os.sep) for r in roots)]
    deny = list(dict.fromkeys(deny + links))
    rules = {"permissions": {
        "allow": [rule(r) for r in roots],
        "deny": ["command(*)", "write_file(*)", "edit_file(*)", "mcp(*)", "read_url(*)", "execute_url(*)",
                 "download_url(*)"] + [rule(d) for d in deny]}}
    with open(out, "w") as f:
        json.dump(rules, f)


main()
