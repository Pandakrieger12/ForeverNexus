"""Verify an existing Forever Nexus package. Only --upload submits a Beta."""
import argparse
import hashlib
import http.client
import json
import os
from pathlib import Path
import re
import secrets
import zipfile

from build import PACKS, ROOT, VERSION

GAME = "1.60.1"
INTERFACE = 16001
FOLDERS = {"ForeverNexus", *(p[0] for p in PACKS)}
ORIGINAL = "abd8ca355b0255c388b4f4e29b8d93414f3d40cd333c8f646ee3929e93c7a00b"
WARNING = ("Early alpha test build. In-game verification is pending. "
           "Published on the Beta channel for testing in the CurseForge app. "
           "This build is not stable.")


def package(version, path):
    if not re.fullmatch(r'\d+\.\d+\.\d+-(alpha|beta)(?:\.\d+)?', version):
        raise ValueError("Only alpha/beta test builds are accepted")
    if path.name != f"ForeverNexus-v{version}.zip":
        raise ValueError("Unexpected archive filename")
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if version == "0.1.0-alpha" and digest != ORIGINAL:
        raise ValueError("This is not the approved v0.1.0-alpha archive")
    with zipfile.ZipFile(path) as z:
        folders = {n.split('/')[0] for n in z.namelist()}
        if z.testzip() or folders != FOLDERS or any('..' in n.split('/') for n in z.namelist()):
            raise ValueError("Unexpected package structure")
        for folder in sorted(folders):
            lines = z.read(f"{folder}/{folder}.toc").decode().splitlines()
            if f"## Interface: {INTERFACE}" not in lines or f"## Version: {version}" not in lines:
                raise ValueError("Wrong target or version")
        notes = z.read("ForeverNexus/CHANGELOG.md").decode()
    if not re.search(r"^## "+re.escape(version)+r"(?:\s|$)", notes, re.M):
        raise ValueError("Missing version in changelog")
    notes = re.sub(r"<!--.*?-->\n*", "", notes)
    stage = "Early alpha" if "-alpha" in version else "Beta test"
    warning = WARNING if "-alpha" in version else "Beta test build for World of Warcraft Forever."
    return {
        "displayName": f"Forever Nexus v{version} - {stage}",
        "releaseType": "beta",
        "isMarkedForManualRelease": False,
        "changelogType": "markdown",
        "changelog": f"**{warning}**\n\nTarget: WoW Forever {GAME} (Interface {INTERFACE}).\n\n{notes}"
    }


def game_id(versions):
    matches = [v["id"] for v in versions if v.get("name") == GAME]
    if len(matches) != 1 or type(matches[0]) is not int or matches[0] <= 0:
        raise ValueError("Missing or ambiguous CurseForge game version for Forever "+GAME)
    return matches[0]


def api(path, token, body=None, content_type=None):
    con = http.client.HTTPSConnection("wow.curseforge.com",timeout=90)
    try:
        headers = {"X-Api-Token": token, "Accept": "application/json", "User-Agent": "ForeverNexus/"+VERSION}
        if content_type:
            headers["Content-Type"] = content_type
        con.request("GET" if body is None else "POST", "/api/"+path, body=body, headers=headers)
        response = con.getresponse()
        if response.status not in (200, 201):
            raise RuntimeError(f"CurseForge HTTP {response.status}. Check the dashboard before retrying.")
        return json.load(response)
    finally:
        con.close()


def submit(project, token, path, meta):
    if not re.fullmatch("[1-9][0-9]*",project) or not token.strip():
        raise ValueError("Set CF_PROJECT_ID and CF_API_TOKEN")
    if meta["releaseType"] != "beta":
        raise ValueError("Only Beta is supported")
    version = game_id(api("game/versions",token))
    meta = dict(meta, gameVersions=[version])
    boundary = secrets.token_hex(24)
    body = (f'--{boundary}\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n'
            f'{json.dumps(meta)}\r\n--{boundary}\r\n'
            f'Content-Disposition: form-data; name="file"; filename="{path.name}"\r\n'
            'Content-Type: application/zip\r\n\r\n').encode()
    body += path.read_bytes()+f'\r\n--{boundary}--\r\n'.encode()
    reply = api(f"projects/{project}/upload-file",token,body,"multipart/form-data; boundary="+boundary)
    if type(reply.get("id")) is not int or reply["id"] <= 0:
        raise RuntimeError("Missing file ID. Check the dashboard before retrying.")
    print("Upload accepted. File ID", reply["id"], "Game version ID", version,
          "Approval must be verified separately.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--upload",action="store_true")
    parser.add_argument("--tag",default="cf-beta-v"+VERSION)
    args = parser.parse_args()
    if args.tag != "cf-beta-v"+VERSION:
        parser.error("Tag and package version differ")
    path = ROOT/"dist"/f"ForeverNexus-v{VERSION}.zip"
    meta = package(VERSION,path)
    if args.upload:
        submit(os.environ.get("CF_PROJECT_ID",""),os.environ.get("CF_API_TOKEN",""),path,meta)
    else:
        print(json.dumps(dict(meta,gameVersionNames=[GAME]),indent=2,ensure_ascii=False))


if __name__ == "__main__":
    main()
