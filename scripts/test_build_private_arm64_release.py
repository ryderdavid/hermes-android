from __future__ import annotations

import os
import pathlib
import re
import shutil
import stat
import subprocess
import tempfile
import unittest


REPO_ROOT = pathlib.Path(__file__).resolve().parent.parent
RECIPE_SRC = REPO_ROOT / "scripts" / "build_private_arm64_release.sh"
LOCKFILE_SRC = REPO_ROOT / "pubspec.lock"

# Pins come from the recipe itself, so a version bump does not break the fixture.
_PINS = dict(
    re.findall(r'^EXPECTED_([A-Z0-9_]+)="([^"$]*)"$', RECIPE_SRC.read_text(encoding="utf-8"), re.M)
)
EXPECTED_FLUTTER_REV = _PINS["FLUTTER_REV"]
EXPECTED_FLUTTER_VERSION = _PINS["FLUTTER_VERSION"]
EXPECTED_CERT_SHA256 = _PINS["CERT_SHA256"]
VALID_BADGING = (
    f"package: name='{_PINS['PACKAGE']}' "
    f"versionCode='{_PINS['ARM64_CODE']}' versionName='{_PINS['VERSION_NAME']}' "
    "compileSdkVersion='36'\n"
    "sdkVersion:'24'\n"
    "targetSdkVersion:'36'\n"
    "native-code: 'arm64-v8a'\n"
)


def _write_executable(path: pathlib.Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")
    path.chmod(path.stat().st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


class BuildPrivateArm64ReleaseTest(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.base = pathlib.Path(self._tmp.name).resolve()
        self.real_git = shutil.which("git")
        self.assertIsNotNone(self.real_git)

        self.mock_bin = self.base / "mock-bin"
        self.flutter_sdk = self.base / "shared-flutter"
        self.pub_cache = self.base / "shared-pub-cache"
        self.jbr = self.base / "jbr"
        self.android_sdk = self.base / "android-sdk"
        self.repo = self.base / "repo"
        self.log_file = self.base / "invocations.log"

        self._setup_mock_toolchain()
        self.head_sha = self._setup_fixture_repo()

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def _setup_mock_toolchain(self) -> None:
        _write_executable(
            self.mock_bin / "git",
            "#!/usr/bin/env python3\n"
            "import os, pathlib, sys\n"
            "args = sys.argv[1:]\n"
            "if len(args) >= 4 and args[0] == '-C' and args[2:] == ['rev-parse', 'HEAD']:\n"
            "    marker = pathlib.Path(args[1]) / '.mock_flutter_rev'\n"
            "    if marker.is_file():\n"
            "        sys.stdout.write(marker.read_text(encoding='utf-8'))\n"
            "        sys.exit(0)\n"
            "real_git = os.environ['REAL_GIT_BIN']\n"
            "os.execv(real_git, [real_git, *args])\n",
        )

        (self.flutter_sdk / ".git").mkdir(parents=True, exist_ok=True)
        (self.flutter_sdk / ".mock_flutter_rev").write_text(
            f"{EXPECTED_FLUTTER_REV}\n", encoding="utf-8"
        )
        _write_executable(
            self.flutter_sdk / "bin" / "flutter",
            "#!/usr/bin/env python3\n"
            "import os, pathlib, subprocess, sys\n"
            "args = sys.argv[1:]\n"
            "log = pathlib.Path(os.environ['MOCK_LOG_FILE'])\n"
            "with log.open('a', encoding='utf-8') as fh:\n"
            "    fh.write('flutter ' + ' '.join(args) + '\\n')\n"
            "if '--version' in args:\n"
            f"    print('Flutter {EXPECTED_FLUTTER_VERSION} • channel stable')\n"
            "    sys.exit(0)\n"
            "if 'test' in args and os.environ.get('MOCK_DIRTY_ON_TEST') == '1':\n"
            "    (pathlib.Path.cwd() / 'midrun_untracked.txt').write_text('dirty\\n')\n"
            "if 'test' in args and os.environ.get('MOCK_COMMIT_ON_TEST') == '1':\n"
            "    p = pathlib.Path.cwd() / 'pubspec.yaml'\n"
            "    p.write_text(p.read_text() + '# drift\\n')\n"
            "    git = os.environ['REAL_GIT_BIN']\n"
            "    subprocess.run([git, 'commit', '-am', 'drift'], check=True)\n"
            "if 'build' in args and 'apk' in args:\n"
            "    mode = os.environ.get('MOCK_BUILD_BEHAVIOR', 'valid')\n"
            "    out_dir = pathlib.Path.cwd() / 'build/app/outputs/flutter-apk'\n"
            "    out_dir.mkdir(parents=True, exist_ok=True)\n"
            "    apk = out_dir / 'app-arm64-v8a-release.apk'\n"
            "    if mode == 'skip_write':\n"
            "        sys.exit(0)\n"
            "    if os.environ.get('MOCK_HERMES_SIGNS') == '1':\n"
            "        apk.write_bytes(b'mock-unsigned-arm64-apk')\n"
            "        raw = pathlib.Path.cwd() / 'build/app/outputs/apk/release'\n"
            "        raw.mkdir(parents=True, exist_ok=True)\n"
            "        (raw / 'app-arm64-v8a-release-unsigned-signed.apk').write_bytes(b'mock-signed-arm64-apk')\n"
            "        sys.exit(0)\n"
            "    apk.write_bytes(b'mock-signed-arm64-apk')\n"
            "    if mode == 'fail_after_write':\n"
            "        sys.exit(17)\n"
            "    elif mode == 'stale_mtime':\n"
            "        os.utime(apk, (946684800, 946684800))\n"
            "    elif mode == 'extra_apk':\n"
            "        (out_dir / 'app-armeabi-v7a-release.apk').write_bytes(b'extra')\n"
            "    elif mode == 'dirty_on_build':\n"
            "        (pathlib.Path.cwd() / 'build_leak.dart').write_text('// leak\\n')\n"
            "sys.exit(0)\n",
        )

        (self.pub_cache / "hosted").mkdir(parents=True, exist_ok=True)
        _write_executable(
            self.jbr / "bin" / "java",
            "#!/usr/bin/env bash\n"
            "echo 'openjdk version \"21.0.10\" 2026-01-20' >&2\n",
        )
        (self.android_sdk / "platforms" / "android-36").mkdir(
            parents=True, exist_ok=True
        )
        build_tools = self.android_sdk / "build-tools" / "36.0.0"
        _write_executable(
            build_tools / "aapt2",
            "#!/usr/bin/env python3\n"
            "import os, sys\n"
            "if os.environ.get('MOCK_AAPT2_FAIL') == '1':\n"
            "    sys.stderr.write('aapt2 failed\\n')\n"
            "    sys.exit(1)\n"
            "sys.stdout.write(os.environ.get('MOCK_BADGING', ''))\n",
        )
        _write_executable(
            build_tools / "apksigner",
            "#!/usr/bin/env python3\n"
            "import os, sys\n"
            "if os.environ.get('MOCK_APKSIGNER_FAIL') == '1':\n"
            "    sys.stderr.write('DOES NOT VERIFY\\n')\n"
            "    sys.exit(1)\n"
            "if open(sys.argv[-1], 'rb').read().startswith(b'mock-unsigned'):\n"
            "    sys.stderr.write('DOES NOT VERIFY\\n')\n"
            "    sys.exit(1)\n"
            "cert = os.environ.get('MOCK_CERT_SHA256', '')\n"
            "print(f'Signer #1 certificate DN: CN=Test')\n"
            "print(f'Signer #1 certificate SHA-256 digest: {cert}')\n",
        )

    def _git(self, *args: str) -> str:
        res = subprocess.run(
            [self.real_git, "-C", str(self.repo), *args],
            check=True,
            text=True,
            capture_output=True,
        )
        return res.stdout.strip()

    def _setup_fixture_repo(self) -> str:
        self.repo.mkdir(parents=True, exist_ok=True)
        self._git("init", "-q")
        self._git("config", "user.email", "test@example.com")
        self._git("config", "user.name", "Test Runner")

        (self.repo / ".gitignore").write_text(
            ".dart_tool/\n/build/\n/android/app/release\n/key.properties\nkey.properties\n",
            encoding="utf-8",
        )
        (self.repo / "pubspec.yaml").write_text(
            f"name: hermes_android\nversion: {_PINS['VERSION_NAME']}+{_PINS['BASE_CODE']}\n",
            encoding="utf-8",
        )
        shutil.copyfile(LOCKFILE_SRC, self.repo / "pubspec.lock")
        recipe_dst = self.repo / "scripts" / "build_private_arm64_release.sh"
        recipe_dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(RECIPE_SRC, recipe_dst)
        recipe_dst.chmod(0o755)
        (self.repo / "test").mkdir(parents=True, exist_ok=True)
        (self.repo / "test" / "release_identity_test.dart").write_text(
            "// stub test fixture\n", encoding="utf-8"
        )

        self._git("add", ".")
        self._git("commit", "-qm", "Initial fixture commit")
        return self._git("rev-parse", "HEAD")

    def _run_recipe(
        self,
        *args: str,
        extra_env: dict[str, str] | None = None,
        include_default_sha: bool = False,
    ) -> subprocess.CompletedProcess[str]:
        env = os.environ.copy()
        env.pop("EXPECTED_GIT_SHA", None)
        env.update(
            {
                "PATH": f"{self.mock_bin}:{env.get('PATH', '')}",
                "REAL_GIT_BIN": self.real_git,
                "MOCK_LOG_FILE": str(self.log_file),
                "SHARED_FLUTTER_SDK": str(self.flutter_sdk),
                "SHARED_PUB_CACHE": str(self.pub_cache),
                "ANDROID_STUDIO_JBR": str(self.jbr),
                "ANDROID_SDK_ROOT_PIN": str(self.android_sdk),
                "MOCK_BADGING": VALID_BADGING,
                "MOCK_CERT_SHA256": EXPECTED_CERT_SHA256,
                # No Hermes unless a test provides one, so key.properties decides.
                "HERMES_BIN": str(self.base / "no-hermes"),
            }
        )
        if include_default_sha:
            env["EXPECTED_GIT_SHA"] = self.head_sha
        if extra_env:
            env.update(extra_env)

        cmd = [str(self.repo / "scripts" / "build_private_arm64_release.sh"), *args]
        return subprocess.run(cmd, text=True, capture_output=True, env=env, timeout=15)

    def _apk_path(self) -> pathlib.Path:
        return (
            self.repo
            / "build"
            / "app"
            / "outputs"
            / "flutter-apk"
            / "app-arm64-v8a-release.apk"
        )

    def test_rejects_missing_or_noncanonical_expected_sha(self) -> None:
        missing = self._run_recipe("--check-only")
        self.assertNotEqual(missing.returncode, 0)
        self.assertIn("Exact 40-character source SHA is mandatory", missing.stderr)

        short_sha = self._run_recipe(
            "--expected-sha", self.head_sha[:12], "--check-only"
        )
        self.assertNotEqual(short_sha.returncode, 0)
        self.assertIn("40-character lowercase hex", short_sha.stderr)

        upper_sha = self._run_recipe(
            "--expected-sha", self.head_sha.upper(), "--check-only"
        )
        self.assertNotEqual(upper_sha.returncode, 0)
        self.assertIn("40-character lowercase hex", upper_sha.stderr)

        ref_name = self._run_recipe("--expected-sha", "HEAD", "--check-only")
        self.assertNotEqual(ref_name.returncode, 0)

    def test_rejects_conflicting_or_mismatched_sha(self) -> None:
        other_sha = "0" * 40 if self.head_sha != "0" * 40 else "1" * 40
        conflict = self._run_recipe(
            "--expected-sha",
            self.head_sha,
            "--check-only",
            extra_env={"EXPECTED_GIT_SHA": other_sha},
        )
        self.assertEqual(conflict.returncode, 2)
        self.assertIn("Conflicting", conflict.stderr)

        mismatch = self._run_recipe("--expected-sha", other_sha, "--check-only")
        self.assertNotEqual(mismatch.returncode, 0)
        self.assertIn("!= expected", mismatch.stderr)

    def test_rejects_dirty_staged_and_untracked_inputs(self) -> None:
        # Unstaged tracked modification
        pubspec = self.repo / "pubspec.yaml"
        orig = pubspec.read_text(encoding="utf-8")
        pubspec.write_text(orig + "# dirty\n", encoding="utf-8")
        res_unstaged = self._run_recipe("--check-only", include_default_sha=True)
        self.assertNotEqual(res_unstaged.returncode, 0)
        self.assertIn("Tracked working tree changes", res_unstaged.stderr)

        # Staged modification
        self._git("add", "pubspec.yaml")
        res_staged = self._run_recipe("--check-only", include_default_sha=True)
        self.assertNotEqual(res_staged.returncode, 0)
        self.assertIn("Staged index changes", res_staged.stderr)
        self._git("reset", "--hard", "-q")

        # Untracked file (even if covered by caller's global core.excludesFile)
        global_ignore = self.base / "global-ignore"
        global_ignore.write_text("sneaky_input.dart\n", encoding="utf-8")
        self._git("config", "core.excludesFile", str(global_ignore))
        sneaky = self.repo / "sneaky_input.dart"
        sneaky.write_text("// unignored by repo .gitignore\n", encoding="utf-8")
        res_untracked = self._run_recipe("--check-only", include_default_sha=True)
        self.assertNotEqual(res_untracked.returncode, 0)
        self.assertIn("Dirty or untracked non-ignored inputs", res_untracked.stderr)
        self.assertIn("sneaky_input.dart", res_untracked.stderr)

    def test_missing_signing_refuses_build_without_touching_existing_output(self) -> None:
        stale_apk = self._apk_path()
        stale_apk.parent.mkdir(parents=True, exist_ok=True)
        stale_apk.write_bytes(b"stale-apk")

        res = self._run_recipe(include_default_sha=True)
        self.assertEqual(res.returncode, 3)
        self.assertIn("SIGNED_BUILD_BLOCKED", res.stderr)
        self.assertEqual(stale_apk.read_bytes(), b"stale-apk")
        invocations = (
            self.log_file.read_text(encoding="utf-8")
            if self.log_file.exists()
            else ""
        )
        self.assertNotIn("build apk", invocations)

        conflict = self._run_recipe(
            "--check-only", "--require-signing", include_default_sha=True
        )
        self.assertEqual(conflict.returncode, 2)

    def test_check_only_passes_reports_sha_and_catches_handoff_drift(self) -> None:
        ok = self._run_recipe(
            "--expected-sha", self.head_sha, "--check-only"
        )
        self.assertEqual(ok.returncode, 0, msg=ok.stderr)
        self.assertIn("CHECKS_PASSED:", ok.stdout)
        self.assertIn(f"sourceSha:   {self.head_sha}", ok.stdout)
        self.assertNotIn("build apk", self.log_file.read_text(encoding="utf-8"))

        dirty_handoff = self._run_recipe(
            "--check-only",
            include_default_sha=True,
            extra_env={"MOCK_DIRTY_ON_TEST": "1"},
        )
        self.assertNotEqual(dirty_handoff.returncode, 0)
        self.assertIn("[handoff]", dirty_handoff.stderr)
        (self.repo / "midrun_untracked.txt").unlink()

        commit_handoff = self._run_recipe(
            "--check-only",
            include_default_sha=True,
            extra_env={"MOCK_COMMIT_ON_TEST": "1"},
        )
        self.assertNotEqual(commit_handoff.returncode, 0)
        self.assertIn("[handoff]", commit_handoff.stderr)

    def test_rejects_stale_missing_or_extra_apk_outputs(self) -> None:
        # Dummy empty marker file in isolated temp repo only; no secrets exist.
        (self.repo / "key.properties").write_text("", encoding="utf-8")

        stale_apk = self._apk_path()
        stale_apk.parent.mkdir(parents=True, exist_ok=True)
        stale_apk.write_bytes(b"preexisting-stale-apk")

        missing_new = self._run_recipe(
            include_default_sha=True,
            extra_env={"MOCK_BUILD_BEHAVIOR": "skip_write"},
        )
        self.assertNotEqual(missing_new.returncode, 0)
        self.assertFalse(stale_apk.exists())

        stale_mtime = self._run_recipe(
            include_default_sha=True,
            extra_env={"MOCK_BUILD_BEHAVIOR": "stale_mtime"},
        )
        self.assertNotEqual(stale_mtime.returncode, 0)
        self.assertIn("stale output rejected", stale_mtime.stderr)
        self.assertFalse(stale_apk.exists())

        extra_apk = self._run_recipe(
            include_default_sha=True,
            extra_env={"MOCK_BUILD_BEHAVIOR": "extra_apk"},
        )
        self.assertNotEqual(extra_apk.returncode, 0)
        self.assertIn("Expected sole APK", extra_apk.stderr)
        self.assertFalse(stale_apk.exists())

    def test_build_failure_propagates_exit_and_removes_partial_output(self) -> None:
        (self.repo / "key.properties").write_text("", encoding="utf-8")
        failed = self._run_recipe(
            include_default_sha=True,
            extra_env={"MOCK_BUILD_BEHAVIOR": "fail_after_write"},
        )
        self.assertEqual(failed.returncode, 17)
        self.assertNotIn("SIGNED_ARM64_APK_VERIFIED:", failed.stdout)
        self.assertFalse(self._apk_path().exists())

    def test_validates_arm64_abi_from_badging_and_purges_on_bad_apk(self) -> None:
        (self.repo / "key.properties").write_text("", encoding="utf-8")

        wrong_abi = VALID_BADGING.replace("'arm64-v8a'", "'armeabi-v7a'")
        res_wrong = self._run_recipe(
            include_default_sha=True, extra_env={"MOCK_BADGING": wrong_abi}
        )
        self.assertNotEqual(res_wrong.returncode, 0)
        self.assertIn("native-code mismatch", res_wrong.stderr)
        self.assertFalse(self._apk_path().exists())

        multi_abi = VALID_BADGING.replace(
            "native-code: 'arm64-v8a'",
            "native-code: 'arm64-v8a' 'armeabi-v7a'",
        )
        res_multi = self._run_recipe(
            include_default_sha=True, extra_env={"MOCK_BADGING": multi_abi}
        )
        self.assertNotEqual(res_multi.returncode, 0)
        self.assertIn("native-code mismatch", res_multi.stderr)
        self.assertFalse(self._apk_path().exists())

        no_native = "\n".join(
            line
            for line in VALID_BADGING.splitlines()
            if not line.startswith("native-code:")
        )
        res_missing = self._run_recipe(
            include_default_sha=True, extra_env={"MOCK_BADGING": no_native}
        )
        self.assertNotEqual(res_missing.returncode, 0)
        self.assertIn("native-code mismatch", res_missing.stderr)
        self.assertFalse(self._apk_path().exists())

        alt_native = VALID_BADGING + "alt-native-code: 'armeabi-v7a'\n"
        res_alt = self._run_recipe(
            include_default_sha=True, extra_env={"MOCK_BADGING": alt_native}
        )
        self.assertNotEqual(res_alt.returncode, 0)
        self.assertIn("alt-native-code", res_alt.stderr)
        self.assertFalse(self._apk_path().exists())

    def test_validates_cert_and_handoff_then_accepts_valid_mock_apk(self) -> None:
        (self.repo / "key.properties").write_text("", encoding="utf-8")

        bad_cert = self._run_recipe(
            include_default_sha=True, extra_env={"MOCK_CERT_SHA256": "ab" * 32}
        )
        self.assertNotEqual(bad_cert.returncode, 0)
        self.assertIn("cert SHA-256 mismatch", bad_cert.stderr)
        self.assertFalse(self._apk_path().exists())

        dirty_build = self._run_recipe(
            include_default_sha=True,
            extra_env={"MOCK_BUILD_BEHAVIOR": "dirty_on_build"},
        )
        self.assertNotEqual(dirty_build.returncode, 0)
        self.assertIn("[handoff]", dirty_build.stderr)
        self.assertFalse(self._apk_path().exists())
        (self.repo / "build_leak.dart").unlink()

        valid = self._run_recipe("--expected-sha", self.head_sha)
        self.assertEqual(valid.returncode, 0, msg=valid.stderr)
        self.assertIn("SIGNED_ARM64_APK_VERIFIED:", valid.stdout)
        self.assertIn(f"sourceSha:   {self.head_sha}", valid.stdout)
        self.assertIn("abi:         arm64-v8a", valid.stdout)
        self.assertIn(f"certSha256:  {EXPECTED_CERT_SHA256}", valid.stdout)
        self.assertTrue(self._apk_path().is_file())
        self.assertIn(
            "build apk --release --split-per-abi --target-platform android-arm64\n",
            self.log_file.read_text(encoding="utf-8"),
        )

    def test_hermes_signs_when_key_properties_is_absent(self) -> None:
        hermes = self.base / "bin-hermes" / "hermes"
        _write_executable(hermes, "#!/usr/bin/env bash\nexit 0\n")
        env = {"HERMES_BIN": str(hermes), "MOCK_HERMES_SIGNS": "1"}

        valid = self._run_recipe(include_default_sha=True, extra_env=env)
        self.assertEqual(valid.returncode, 0, msg=valid.stderr)
        self.assertIn("signing: hermes", valid.stdout)
        self.assertIn(f"certSha256:  {EXPECTED_CERT_SHA256}", valid.stdout)
        self.assertEqual(self._apk_path().read_bytes(), b"mock-signed-arm64-apk")

        unsigned = self._run_recipe(include_default_sha=True, extra_env={"HERMES_BIN": str(hermes)})
        self.assertNotEqual(unsigned.returncode, 0)
        self.assertIn("Hermes did not sign the build", unsigned.stderr)
        self.assertFalse(self._apk_path().exists())


if __name__ == "__main__":
    unittest.main()
