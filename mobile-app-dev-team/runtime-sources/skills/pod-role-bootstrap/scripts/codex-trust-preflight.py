#!/usr/bin/env python3
"""Persist Codex project and reviewed hook trust for one Git worktree."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import select
import subprocess
import sys
import threading
import time


def redact(value: object) -> str:
    text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)
    text = re.sub(
        r'("(?:token|access_token|refresh_token|api_key|client_secret|key|secret|password|authorization)"\s*:\s*)"[^"]*"',
        r'\1"***REDACTED***"',
        text,
        flags=re.IGNORECASE,
    )
    text = re.sub(r"(\bBearer\s+)[^\s,\"']+", r"\1***REDACTED***", text, flags=re.IGNORECASE)
    text = re.sub(
        r"([a-z][a-z0-9+.-]*://)[^/@\s]+@",
        r"\1***REDACTED***@",
        text,
        flags=re.IGNORECASE,
    )
    text = re.sub(
        r"\b(token|key|secret|password)([=: ][^\s,]+)",
        r"\1=***REDACTED***",
        text,
        flags=re.IGNORECASE,
    )
    return text


class AppServer:
    def __init__(self, codex_bin: str) -> None:
        self.proc = subprocess.Popen(
            [codex_bin, "app-server", "--listen", "stdio://"],
            stdin=subprocess.PIPE,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
            bufsize=1,
        )
        self.next_id = 1
        self.stderr_lines: list[str] = []
        threading.Thread(target=self._drain_stderr, daemon=True).start()

    def _drain_stderr(self) -> None:
        assert self.proc.stderr is not None
        for line in self.proc.stderr:
            self.stderr_lines.append(line.rstrip())

    def _send(self, payload: dict) -> None:
        assert self.proc.stdin is not None
        self.proc.stdin.write(json.dumps(payload, separators=(",", ":")) + "\n")
        self.proc.stdin.flush()

    def notify(self, method: str, params: dict | None = None) -> None:
        self._send({"method": method, "params": params or {}})

    def call(self, method: str, params: dict | None = None, timeout: int = 60):
        request_id = self.next_id
        self.next_id += 1
        self._send({"id": request_id, "method": method, "params": params or {}})
        deadline = time.monotonic() + timeout
        assert self.proc.stdout is not None
        while time.monotonic() < deadline:
            if self.proc.poll() is not None:
                tail = redact(" | ".join(self.stderr_lines[-10:]))
                raise RuntimeError(f"app-server exited {self.proc.returncode}: {tail}")
            remaining = max(0.0, deadline - time.monotonic())
            readable, _, _ = select.select([self.proc.stdout], [], [], min(0.5, remaining))
            if not readable:
                continue
            line = self.proc.stdout.readline()
            if not line:
                continue
            message = json.loads(line)
            if message.get("id") == request_id:
                if "error" in message:
                    raise RuntimeError(
                        f"{method} failed: {redact(message['error'])}"
                    )
                return message.get("result")
            if "id" in message and "method" in message:
                self._send(
                    {
                        "id": message["id"],
                        "error": {
                            "code": -32601,
                            "message": "bootstrap client does not service server requests",
                        },
                    }
                )
        raise TimeoutError(f"timeout waiting for {method}")

    def close(self) -> None:
        if self.proc.poll() is None:
            self.proc.terminate()
            try:
                self.proc.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.proc.kill()


def git(cwd: Path, *args: str) -> str:
    return subprocess.check_output(
        ["git", "-C", str(cwd), *args], text=True, stderr=subprocess.DEVNULL
    ).strip()


def load_manifest(paths: list[Path], inline: list[str]) -> set[tuple[str, str, str, str]]:
    rows: list[str] = [value.strip() for value in inline if value.strip()]
    for path in paths:
        for line in path.read_text(encoding="utf-8").splitlines():
            value = line.split("#", 1)[0].strip()
            if value:
                rows.append(value)
    manifest: set[tuple[str, str, str, str]] = set()
    for row in rows:
        fields = tuple(row.split("\t"))
        if (
            len(fields) != 4
            or fields[1] != "project"
            or fields[2] != ".codex/hooks.json"
            or not re.fullmatch(r"sha256:[0-9a-f]{64}", fields[3])
        ):
            raise RuntimeError("invalid reviewed hook manifest row")
        manifest.add(fields)
    if len(manifest) != len(rows):
        raise RuntimeError("duplicate reviewed hook manifest row")
    return manifest


def validate_hook_entry(
    result: object,
    canonical_project: Path,
    manifest: set[tuple[str, str, str, str]],
) -> tuple[dict, list[dict]]:
    if not isinstance(result, dict):
        raise RuntimeError("hooks/list returned an invalid result")
    entries = result.get("data", [])
    if not isinstance(entries, list) or len(entries) != 1:
        count = len(entries) if isinstance(entries, list) else "invalid"
        raise RuntimeError(f"hooks/list returned {count} entries")
    entry = entries[0]
    if not isinstance(entry, dict):
        raise RuntimeError("hooks/list returned an invalid entry")
    if entry.get("errors") or entry.get("warnings"):
        raise RuntimeError(
            "hook discovery diagnostics: "
            f"errors={redact(entry.get('errors'))} warnings={redact(entry.get('warnings'))}"
        )
    hooks = entry.get("hooks", [])
    if not isinstance(hooks, list):
        raise RuntimeError("hooks/list returned invalid hooks")
    actual: set[tuple[str, str, str, str]] = set()
    for hook in hooks:
        if not isinstance(hook, dict) or hook.get("isManaged"):
            raise RuntimeError("hooks/list crossed the exact reviewed hook manifest boundary")
        source_path = Path(str(hook.get("sourcePath", ""))).resolve()
        expected_source_path = (canonical_project / ".codex/hooks.json").resolve()
        key_prefix = f"{source_path}:"
        key = str(hook.get("key", ""))
        if source_path != expected_source_path or not key.startswith(key_prefix):
            raise RuntimeError("hooks/list crossed the exact reviewed hook manifest boundary")
        actual.add(
            (
                key.removeprefix(key_prefix),
                str(hook.get("source", "")),
                ".codex/hooks.json",
                str(hook.get("currentHash", "")),
            )
        )
    if len(hooks) != len(manifest) or actual != manifest:
        raise RuntimeError("hooks/list crossed the exact reviewed hook manifest boundary")
    return entry, hooks


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--cwd", required=True)
    parser.add_argument("--expected-head")
    parser.add_argument("--allow-hook-hash", action="append", default=[])
    parser.add_argument(
        "--allow-hook-hash-file", action="append", type=Path, default=[]
    )
    args = parser.parse_args()

    cwd = Path(args.cwd).resolve(strict=True)
    if not (cwd / ".git").exists():
        raise RuntimeError(f"not a Git worktree root: {cwd}")
    if git(cwd, "rev-parse", "--show-toplevel") != str(cwd):
        raise RuntimeError("cwd must be the Git worktree root")
    head = git(cwd, "rev-parse", "HEAD")
    if args.expected_head and head != args.expected_head:
        raise RuntimeError(f"HEAD mismatch: expected {args.expected_head}, got {head}")
    status = git(cwd, "status", "--porcelain")
    if status:
        raise RuntimeError("worktree is not clean before Codex trust preflight")

    common_dir = Path(git(cwd, "rev-parse", "--path-format=absolute", "--git-common-dir"))
    canonical_project = common_dir.parent.resolve()
    manifest = load_manifest(args.allow_hook_hash_file, args.allow_hook_hash)
    if not manifest:
        raise RuntimeError("reviewed hook manifest is empty")

    server = AppServer(os.environ.get("CODEX_BIN", "codex"))
    try:
        server.call(
            "initialize",
            {
                "clientInfo": {
                    "name": "wm_pod_role_bootstrap",
                    "title": "WonderMove Pod Role Bootstrap",
                    "version": "1.0.0",
                }
            },
        )
        server.notify("initialized")
        thread = server.call(
            "thread/start",
            {
                "cwd": str(cwd),
                "sandbox": "workspace-write",
                "approvalPolicy": "never",
                "ephemeral": True,
            },
            timeout=120,
        )
        first = server.call("hooks/list", {"cwds": [str(cwd)]})
        entry, first_hooks = validate_hook_entry(first, canonical_project, manifest)

        review = [
            hook
            for hook in first_hooks
            if hook.get("trustStatus") in ("untrusted", "modified")
        ]

        if review:
            trust_value = {
                hook["key"]: {"trusted_hash": hook["currentHash"]}
                for hook in review
            }
            server.call(
                "config/batchWrite",
                {
                    "edits": [
                        {
                            "keyPath": "hooks.state",
                            "value": trust_value,
                            "mergeStrategy": "upsert",
                        }
                    ],
                    "reloadUserConfig": True,
                },
            )

        second = server.call("hooks/list", {"cwds": [str(cwd)]})
        after, after_hooks = validate_hook_entry(second, canonical_project, manifest)
        remaining = [
            hook for hook in after_hooks if hook.get("trustStatus") != "trusted"
        ]
        if remaining:
            raise RuntimeError("hook trust did not persist")

        print(
            json.dumps(
                {
                    "status": "ready",
                    "cwd": str(cwd),
                    "canonical_project": str(canonical_project),
                    "head": head,
                    "worktree_clean": True,
                    "project_trust": "trusted",
                    "hooks_discovered": len(after_hooks),
                    "hooks_trusted_this_run": len(review),
                    "hook_trust_statuses": sorted(
                        {hook.get("trustStatus") for hook in after_hooks}
                    ),
                    "ephemeral_thread": bool(
                        (thread or {}).get("thread", {}).get("ephemeral", True)
                    ),
                },
                indent=2,
            )
        )
        return 0
    finally:
        server.close()


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Exception as error:
        print(f"codex trust preflight failed: {redact(error)}", file=sys.stderr)
        raise SystemExit(1)
