#!/usr/bin/env python3
"""Persist Codex project and reviewed hook trust for one Git worktree."""

from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import select
import subprocess
import sys
import threading
import time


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
                tail = " | ".join(self.stderr_lines[-10:])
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
                        f"{method} failed: {json.dumps(message['error'], ensure_ascii=False)}"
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


def load_hashes(paths: list[Path], inline: list[str]) -> set[str]:
    hashes = {value.strip() for value in inline if value.strip()}
    for path in paths:
        for line in path.read_text(encoding="utf-8").splitlines():
            value = line.split("#", 1)[0].strip()
            if value:
                hashes.add(value)
    invalid = sorted(value for value in hashes if not value.startswith("sha256:"))
    if invalid:
        raise RuntimeError(f"invalid reviewed hook hash entries: {invalid}")
    return hashes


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
    allowed_hashes = load_hashes(args.allow_hook_hash_file, args.allow_hook_hash)
    if not allowed_hashes:
        raise RuntimeError("reviewed hook hash allowlist is empty")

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
        entries = first.get("data", [])
        if len(entries) != 1:
            raise RuntimeError(f"hooks/list returned {len(entries)} entries")
        entry = entries[0]
        if entry.get("errors") or entry.get("warnings"):
            raise RuntimeError(
                f"hook discovery diagnostics: errors={entry.get('errors')} "
                f"warnings={entry.get('warnings')}"
            )

        review = [
            hook
            for hook in entry.get("hooks", [])
            if not hook.get("isManaged")
            and hook.get("trustStatus") in ("untrusted", "modified")
        ]
        invalid_sources = [
            hook
            for hook in review
            if hook.get("source") != "project"
            or not Path(hook.get("sourcePath", "")).resolve().is_relative_to(
                canonical_project / ".codex"
            )
        ]
        if invalid_sources:
            raise RuntimeError("review-required hooks are outside the canonical project .codex layer")
        unexpected = [
            hook for hook in review if hook.get("currentHash") not in allowed_hashes
        ]
        if unexpected:
            evidence = [
                {
                    "key": hook.get("key"),
                    "hash": hook.get("currentHash"),
                    "sourcePath": hook.get("sourcePath"),
                }
                for hook in unexpected
            ]
            raise RuntimeError(
                "unapproved hook hashes: " + json.dumps(evidence, ensure_ascii=False)
            )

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
        after = second["data"][0]
        remaining = [
            hook
            for hook in after.get("hooks", [])
            if not hook.get("isManaged")
            and hook.get("trustStatus") in ("untrusted", "modified")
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
                    "hooks_discovered": len(after.get("hooks", [])),
                    "hooks_trusted_this_run": len(review),
                    "hook_trust_statuses": sorted(
                        {hook.get("trustStatus") for hook in after.get("hooks", [])}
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
        print(f"codex trust preflight failed: {error}", file=sys.stderr)
        raise SystemExit(1)
