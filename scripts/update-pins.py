#!/usr/bin/env python3
"""Update pins.nix when upstream changes the Surface kernel inputs.

The scheduled workflow runs this script, validates any resulting pins with
scripts/check-eval.sh, commits the change to main, and dispatches build.yml.
The script itself only rewrites pins.nix; it never commits or contacts the
consumer configuration.
"""

from __future__ import annotations

import json
import os
import pathlib
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
PINS_PATH = ROOT / "pins.nix"

NIXOS_HARDWARE_REPO = "https://github.com/NixOS/nixos-hardware.git"
NIXPKGS_REPO = "https://github.com/NixOS/nixpkgs.git"
NIXOS_HARDWARE_BRANCH = "master"
SURFACE_COMMON_PATH = "microsoft/surface/common/default.nix"


class UpdateError(RuntimeError):
    pass


def run_checked(command: list[str], *, capture: bool = True) -> subprocess.CompletedProcess[str]:
    result = subprocess.run(
        command,
        check=False,
        text=True,
        stdout=subprocess.PIPE if capture else None,
        stderr=subprocess.PIPE if capture else None,
    )
    if result.returncode != 0:
        detail = (result.stderr or result.stdout or "").strip()
        raise UpdateError(
            f"command failed ({result.returncode}): {' '.join(command)}"
            + (f"\n{detail}" if detail else "")
        )
    return result


def remote_branch_rev(repo_url: str, branch: str) -> str:
    result = run_checked(["git", "ls-remote", repo_url, f"refs/heads/{branch}"])
    lines = [line for line in result.stdout.splitlines() if line.strip()]
    if not lines:
        raise UpdateError(f"branch {branch!r} was not found in {repo_url}")
    rev = lines[0].split()[0]
    if not re.fullmatch(r"[0-9a-f]{40}", rev):
        raise UpdateError(f"unexpected revision {rev!r} for {repo_url} {branch}")
    return rev


def fetch_text(url: str) -> str:
    last_error: Exception | None = None
    for attempt in range(3):
        request = urllib.request.Request(
            url,
            headers={"User-Agent": "nixos-surface-kernel-cache-updater"},
        )
        try:
            with urllib.request.urlopen(request, timeout=60) as response:
                return response.read().decode("utf-8")
        except (urllib.error.URLError, TimeoutError, OSError) as exc:
            last_error = exc
            if attempt < 2:
                time.sleep(2**attempt)
    raise UpdateError(f"failed to fetch {url}: {last_error}")


def raw_url(rev: str) -> str:
    return (
        "https://raw.githubusercontent.com/NixOS/nixos-hardware/"
        f"{rev}/{SURFACE_COMMON_PATH}"
    )


def eval_pins() -> dict:
    result = run_checked(
        ["nix-instantiate", "--eval", "--strict", "--json", str(PINS_PATH)]
    )
    try:
        return json.loads(result.stdout)
    except json.JSONDecodeError as exc:
        raise UpdateError(f"could not parse evaluated pins.nix: {exc}") from exc


def parse_surface_inputs(text: str, kernel_key: str) -> dict[str, str]:
    supported = re.search(
        r"\bsupportedKernels\s*=\s*let\b(?P<defs>.*?)\bin\s*\{(?P<mapping>.*?)\n\s*\};",
        text,
        re.S,
    )
    if not supported:
        raise UpdateError(
            "could not find supportedKernels in nixos-hardware Surface module"
        )

    kernel_defs = {
        match.group("name"): (match.group("version"), match.group("hash"))
        for match in re.finditer(
            r"(?P<name>[A-Za-z_][A-Za-z0-9_-]*)\s*=\s*\{\s*"
            r'version\s*=\s*"(?P<version>[^"]+)"\s*;\s*'
            r'hash\s*=\s*"(?P<hash>[^"]+)"\s*;\s*\}',
            supported.group("defs"),
            re.S,
        )
    }

    entry = re.search(
        r'"%s"\s*=\s*(?:\{(?P<inline>.*?)\}|(?P<ref>[A-Za-z_][A-Za-z0-9_-]*))\s*;'
        % re.escape(kernel_key),
        supported.group("mapping"),
        re.S,
    )
    if not entry:
        raise UpdateError(
            f"kernel option {kernel_key!r} is not in nixos-hardware supportedKernels"
        )

    if entry.group("ref") is not None:
        ref = entry.group("ref")
        if ref not in kernel_defs:
            raise UpdateError(f"could not resolve supported kernel reference {ref!r}")
        version, kernel_hash = kernel_defs[ref]
    else:
        inline = entry.group("inline")
        version_match = re.search(r'version\s*=\s*"([^"]+)"', inline)
        hash_match = re.search(r'hash\s*=\s*"([^"]+)"', inline)
        if not version_match or not hash_match:
            raise UpdateError(
                f"could not parse inline supported kernel entry for {kernel_key!r}"
            )
        version = version_match.group(1)
        kernel_hash = hash_match.group(1)

    patches = re.search(
        r"\blinux-surface\s*=\s*pkgs\.fetchFromGitHub\s*\{(?P<body>.*?)\};",
        text,
        re.S,
    )
    if not patches:
        raise UpdateError("could not find linux-surface fetchFromGitHub block")
    patches_rev = re.search(r'\brev\s*=\s*"([^"]+)"', patches.group("body"))
    patches_hash = re.search(r'\bhash\s*=\s*"([^"]+)"', patches.group("body"))
    if not patches_rev or not patches_hash:
        raise UpdateError("could not parse linux-surface revision or hash")

    return {
        "version": version,
        "kernel_hash": kernel_hash,
        "linux_surface_rev": patches_rev.group(1),
        "linux_surface_hash": patches_hash.group(1),
    }


def compare_versions(left: str, right: str) -> int:
    expr = f"builtins.compareVersions {json.dumps(left)} {json.dumps(right)}"
    result = run_checked(
        ["nix-instantiate", "--eval", "--strict", "--json", "-E", expr]
    )
    try:
        return int(result.stdout.strip())
    except ValueError as exc:
        raise UpdateError(
            f"unexpected compareVersions result {result.stdout!r}"
        ) from exc


def prefetch_unpacked_sha256(url: str) -> str:
    result = subprocess.run(
        ["nix-prefetch-url", "--unpack", "--type", "sha256", url],
        check=False,
        text=True,
        stdout=subprocess.PIPE,
    )
    if result.returncode != 0:
        raise UpdateError(f"nix-prefetch-url failed for {url}")
    lines = [line.strip() for line in result.stdout.splitlines() if line.strip()]
    if not lines:
        raise UpdateError(f"nix-prefetch-url printed no hash for {url}")
    digest = lines[-1]
    if not re.fullmatch(r"[0-9a-z]{52}", digest):
        raise UpdateError(f"unexpected tarball hash {digest!r} for {url}")
    return digest


def update_block(
    text: str,
    block_name: str,
    fields: dict[str, str],
    *,
    comment_pattern: str,
    new_comment: str,
) -> str:
    block_re = re.compile(
        rf"(?ms)^(?P<indent>[ \t]*)(?P<name>{re.escape(block_name)})"
        r"\s*=\s*\{\n(?P<body>.*?)(?P<close>^[ \t]*\};)"
    )
    matches = list(block_re.finditer(text))
    if len(matches) != 1:
        raise UpdateError(
            f"expected one {block_name} block in pins.nix, found {len(matches)}"
        )
    match = matches[0]
    body = match.group("body")

    for field, value in fields.items():
        field_re = re.compile(
            rf'(?m)^(?P<prefix>[ \t]*{re.escape(field)}\s*=\s*")'
            r'[^"]*(?P<suffix>";[ \t]*)$'
        )
        body, count = field_re.subn(
            lambda field_match, replacement=value: (
                field_match.group("prefix") + replacement + field_match.group("suffix")
            ),
            body,
            count=1,
        )
        if count != 1:
            raise UpdateError(
                f"expected one {field} field in {block_name} block, found {count}"
            )

    body, count = re.subn(
        comment_pattern,
        lambda comment_match: comment_match.group("indent") + new_comment,
        body,
        count=1,
        flags=re.M,
    )
    if count != 1:
        raise UpdateError(f"could not update the comment in the {block_name} block")

    return text[: match.start("body")] + body + text[match.end("body") :]


def set_output(**outputs: str) -> None:
    output_path = os.environ.get("GITHUB_OUTPUT")
    if not output_path:
        return
    with open(output_path, "a", encoding="utf-8") as output:
        for key, value in outputs.items():
            output.write(f"{key}={value}\n")


def main() -> int:
    pins = eval_pins()
    kernel_key = pins["surface"]["kernelVersion"]
    current_nh_rev = pins["nixosHardware"]["rev"]
    current_nixpkgs_rev = pins["nixpkgs"]["rev"]
    state_version = pins["stateVersion"]

    upstream_nh_rev = remote_branch_rev(
        NIXOS_HARDWARE_REPO, NIXOS_HARDWARE_BRANCH
    )
    if upstream_nh_rev == current_nh_rev:
        print(f"nixos-hardware {NIXOS_HARDWARE_BRANCH} is already pinned.")
        set_output(changed="false")
        return 0

    current_inputs = parse_surface_inputs(
        fetch_text(raw_url(current_nh_rev)), kernel_key
    )
    upstream_inputs = parse_surface_inputs(
        fetch_text(raw_url(upstream_nh_rev)), kernel_key
    )

    print(
        "Pinned Surface kernel input: "
        f"{current_inputs['version']} "
        f"(linux-surface {current_inputs['linux_surface_rev'][:12]})"
    )
    print(
        "Upstream Surface kernel input: "
        f"{upstream_inputs['version']} "
        f"(linux-surface {upstream_inputs['linux_surface_rev'][:12]})"
    )

    if upstream_inputs == current_inputs:
        print("Upstream changed nixos-hardware but the Surface kernel inputs match.")
        set_output(changed="false")
        return 0

    version_order = compare_versions(
        upstream_inputs["version"], current_inputs["version"]
    )
    if version_order < 0:
        print("Upstream Surface kernel version is older than the pinned version; skipping.")
        set_output(changed="false")
        return 0

    channel = f"nixos-{state_version}"
    upstream_nixpkgs_rev = remote_branch_rev(NIXPKGS_REPO, channel)

    nixpkgs_url = (
        "https://github.com/NixOS/nixpkgs/archive/"
        f"{upstream_nixpkgs_rev}.tar.gz"
    )
    nh_url = (
        "https://github.com/NixOS/nixos-hardware/archive/"
        f"{upstream_nh_rev}.tar.gz"
    )

    if upstream_nixpkgs_rev == current_nixpkgs_rev:
        nixpkgs_sha256 = pins["nixpkgs"]["sha256"]
    else:
        nixpkgs_sha256 = prefetch_unpacked_sha256(nixpkgs_url)
    nh_sha256 = prefetch_unpacked_sha256(nh_url)

    updated = update_block(
        PINS_PATH.read_text(encoding="utf-8"),
        "nixpkgs",
        {
            "rev": upstream_nixpkgs_rev,
            "url": nixpkgs_url,
            "sha256": nixpkgs_sha256,
        },
        comment_pattern=r"^(?P<indent>[ \t]*)# NixOS .*$",
        new_comment=(
            f"# NixOS {state_version} stable channel "
            f"({channel} {upstream_nixpkgs_rev[:12]})"
        ),
    )
    updated = update_block(
        updated,
        "nixosHardware",
        {
            "rev": upstream_nh_rev,
            "url": nh_url,
            "sha256": nh_sha256,
        },
        comment_pattern=r"^(?P<indent>[ \t]*)# microsoft/surface .*$",
        new_comment=(
            f'# microsoft/surface "{kernel_key}" -> '
            f"Surface-patched Linux {upstream_inputs['version']}"
        ),
    )
    PINS_PATH.write_text(updated, encoding="utf-8")

    print(
        "Updated pins.nix to "
        f"Linux {upstream_inputs['version']}, "
        f"nixos-hardware {upstream_nh_rev[:12]}, "
        f"nixpkgs {upstream_nixpkgs_rev[:12]}."
    )
    set_output(
        changed="true",
        kernel_version=upstream_inputs["version"],
        nixos_hardware_rev=upstream_nh_rev,
        nixpkgs_rev=upstream_nixpkgs_rev,
    )
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except UpdateError as exc:
        print(f"error: {exc}", file=sys.stderr)
        sys.exit(1)
