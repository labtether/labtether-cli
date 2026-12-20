#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
selector="${repo_root}/scripts/ci/select-qa-contracts.sh"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/labtether-qa-selector-test.XXXXXX")"
cleanup() {
  rm -rf -- "${tmp_dir}"
}
trap cleanup EXIT

assert_output() {
  local key="$1" want="$2" file="$3" got
  got="$(awk -F '=' -v k="${key}" '$1 == k { sub(/^[^=]*=/, ""); print }' "${file}")"
  if [[ "${got}" != "${want}" ]]; then
    echo "expected ${key}=${want}, got ${key}=${got}" >&2
    exit 1
  fi
}

run_select() {
  : > "${tmp_dir}/github_output"
  GITHUB_OUTPUT="${tmp_dir}/github_output" "${selector}" "$@"
}

printf '%s\n' "cmd/config_security_windows.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract cross-platform-build:" <<< "${output}"
grep -Fq "QA contract tls-permission-behavior:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"
assert_output cross_build_required true "${tmp_dir}/github_output"
assert_output installed_cli_package_required false "${tmp_dir}/github_output"
assert_output rust_cli_required false "${tmp_dir}/github_output"

printf '%s\n' "main.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract installed-cli-package:" <<< "${output}"
grep -Fq "QA contract cross-platform-build:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"
assert_output cross_build_required true "${tmp_dir}/github_output"
assert_output installed_cli_package_required true "${tmp_dir}/github_output"
assert_output rust_cli_required false "${tmp_dir}/github_output"

printf '%s\n' "cmd/root_test.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
if grep -Fq "QA contract cross-platform-build:" <<< "${output}"; then
  echo "a *_test.go-only change selected cross-platform-build" >&2
  exit 1
fi
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"
assert_output cross_build_required false "${tmp_dir}/github_output"
assert_output installed_cli_package_required false "${tmp_dir}/github_output"
assert_output rust_cli_required false "${tmp_dir}/github_output"

printf '%s\n' "internal/client/client_test.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract tls-permission-behavior:" <<< "${output}"
if grep -Fq "QA contract cross-platform-build:" <<< "${output}"; then
  echo "a *_test.go-only client change selected cross-platform-build" >&2
  exit 1
fi
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"

printf '%s\n' "cmd/root_test.go" "cmd/root.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract cross-platform-build:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"

printf '%s\n' "rust/cli/src/app.rs" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract rust-cli:" <<< "${output}"
if grep -Fq "QA contract installed-cli-package:" <<< "${output}"; then
  echo "a Rust-only change selected the Go package smoke" >&2
  exit 1
fi
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required false "${tmp_dir}/github_output"
assert_output cross_build_required false "${tmp_dir}/github_output"
assert_output installed_cli_package_required false "${tmp_dir}/github_output"
assert_output rust_cli_required true "${tmp_dir}/github_output"
assert_output contracts rust-cli "${tmp_dir}/github_output"

printf '%s\n' ".github/workflows/rust-cli-build.yml" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "No slow QA contracts selected;" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required false "${tmp_dir}/github_output"
assert_output contracts "" "${tmp_dir}/github_output"

printf '%s\n' "scripts/release/build-rust-cli.sh" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "No slow QA contracts selected;" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required false "${tmp_dir}/github_output"
assert_output contracts "" "${tmp_dir}/github_output"

printf '%s\n' "rust/README.md" "rust/crates/client/NOTES.md" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "No slow QA contracts selected;" <<< "${output}"
assert_output checks_required false "${tmp_dir}/github_output"
assert_output go_checks_required false "${tmp_dir}/github_output"
assert_output cross_build_required false "${tmp_dir}/github_output"
assert_output installed_cli_package_required false "${tmp_dir}/github_output"
assert_output rust_cli_required false "${tmp_dir}/github_output"
assert_output contracts "" "${tmp_dir}/github_output"

printf '%s\n' "rust/README.md" "main.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract installed-cli-package:" <<< "${output}"
grep -Fq "QA contract cross-platform-build:" <<< "${output}"
if grep -Fq "QA contract rust-cli:" <<< "${output}"; then
  echo "a Rust markdown file selected rust-cli" >&2
  exit 1
fi
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"

printf '%s\n' "rust/cli/src/app.rs" "main.go" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract rust-cli:" <<< "${output}"
grep -Fq "QA contract installed-cli-package:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"

printf '%s\n' "testdata/hub-routes.json" > "${tmp_dir}/files"
output="$(run_select --files-from "${tmp_dir}/files")"
grep -Fq "QA contract rust-cli:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"

output="$(run_select --mode full)"
grep -Fq "QA contract installed-cli-package:" <<< "${output}"
grep -Fq "QA contract cross-platform-build:" <<< "${output}"
grep -Fq "QA contract tls-permission-behavior:" <<< "${output}"
grep -Fq "QA contract rust-cli:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"
assert_output cross_build_required true "${tmp_dir}/github_output"
assert_output installed_cli_package_required true "${tmp_dir}/github_output"
assert_output rust_cli_required true "${tmp_dir}/github_output"
assert_output mode full "${tmp_dir}/github_output"

output="$(run_select --base 0000000000000000000000000000000000000000 --head HEAD)"
grep -Fq "QA contract installed-cli-package:" <<< "${output}"
grep -Fq "QA contract cross-platform-build:" <<< "${output}"
grep -Fq "QA contract tls-permission-behavior:" <<< "${output}"
assert_output checks_required true "${tmp_dir}/github_output"
assert_output go_checks_required true "${tmp_dir}/github_output"

printf 'broken\trow\n' > "${tmp_dir}/bad-manifest"
if "${selector}" --files-from "${tmp_dir}/files" --manifest "${tmp_dir}/bad-manifest" >/dev/null 2>&1; then
  echo "malformed QA manifest was accepted" >&2
  exit 1
fi

echo "QA contract selector tests passed"
