#!/usr/bin/env bash
# Local quality gate for the DevFlutt repository.
#
# Prints every command, propagates every exit code, and writes per-command logs
# to build/verify-logs/. It never ends with an unconditional success message.
set -u

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
LOG_DIR="$PROJECT_ROOT/build/verify-logs"
GENERATOR_DIR="$PROJECT_ROOT/tool/ftemplate_cli"
MODULE_DEPENDENCY_AUDIT_DIR="$PROJECT_ROOT/tool/module_dependency_audit"
MODULAR_CORE_DIR="$PROJECT_ROOT/modular/core/modular_core"
MODULAR_CLI_DIR="$PROJECT_ROOT/modular/shell/modular_cli"
MODULAR_TEST_GUARD="$MODULAR_CLI_DIR/tool/check_test_results.dart"
mkdir -p "$LOG_DIR"

cd "$PROJECT_ROOT"

FAILED=0

run_check() {
  local name="$1"
  shift
  local log="$LOG_DIR/$name.log"
  echo "==> $name: $*"
  if "$@" >"$log" 2>&1; then
    echo "    PASS"
  else
    echo "    FAIL (exit $?). See $log"
    cat "$log"
    FAILED=$((FAILED + 1))
  fi
}

run_check_in() {
  local name="$1"
  local dir="$2"
  shift 2
  local log="$LOG_DIR/$name.log"
  echo "==> $name: $*"
  if (cd "$dir" && "$@") >"$log" 2>&1; then
    echo "    PASS"
  else
    echo "    FAIL (exit $?). See $log"
    cat "$log"
    FAILED=$((FAILED + 1))
  fi
}

run_required_security_check() {
  local name="$1"
  shift
  if ! command -v "$1" >/dev/null 2>&1; then
    echo "==> $name: FAIL ($1 is required; install the pinned release described in .github/workflows/ci.yml)"
    FAILED=$((FAILED + 1))
    return
  fi
  run_check "$name" "$@"
}

run_check pub_get flutter pub get --enforce-lockfile
run_check format dart format --output=none --set-exit-if-changed lib test
run_check analyze flutter analyze --fatal-infos
run_check test flutter test
run_check apk_debug flutter build apk --debug --flavor dev
run_check apk_release flutter build apk --release --flavor prod

run_check_in generator_pub_get "$GENERATOR_DIR" dart pub get --enforce-lockfile
run_check_in generator_format "$GENERATOR_DIR" dart format --output=none --set-exit-if-changed .
run_check_in generator_analyze "$GENERATOR_DIR" dart analyze --fatal-infos
run_check_in generator_test "$GENERATOR_DIR" dart test

run_check_in module_dependency_audit_pub_get "$MODULE_DEPENDENCY_AUDIT_DIR" flutter pub get --enforce-lockfile

run_check_in modular_core_pub_get "$MODULAR_CORE_DIR" dart pub get --enforce-lockfile
run_check_in modular_core_format "$MODULAR_CORE_DIR" dart format --output=none --set-exit-if-changed .
run_check_in modular_core_analyze "$MODULAR_CORE_DIR" dart analyze --fatal-infos
run_check_in modular_core_test "$MODULAR_CORE_DIR" dart test --reporter=json
run_check modular_core_test_guard dart "$MODULAR_TEST_GUARD" "$LOG_DIR/modular_core_test.log"

run_check_in modular_cli_pub_get "$MODULAR_CLI_DIR" dart pub get --enforce-lockfile
run_check_in modular_core_policy "$MODULAR_CLI_DIR" dart run tool/check_core_dependencies.dart
run_check_in modular_cli_format "$MODULAR_CLI_DIR" dart format --output=none --set-exit-if-changed .
run_check_in modular_cli_analyze "$MODULAR_CLI_DIR" dart analyze --fatal-infos
run_check_in modular_cli_test "$MODULAR_CLI_DIR" dart test --reporter=json
run_check modular_cli_test_guard dart "$MODULAR_TEST_GUARD" "$LOG_DIR/modular_cli_test.log"

run_check license_inventory dart run tool/ftemplate_cli/tool/license_inventory.dart --check

run_required_security_check secret_scan_history \
  gitleaks git --redact --verbose --report-format json --report-path "$LOG_DIR/gitleaks-history.json" .
run_required_security_check secret_scan_worktree \
  gitleaks dir --redact --verbose --report-format json --report-path "$LOG_DIR/gitleaks-worktree.json" .
run_required_security_check dependency_audit \
  osv-scanner scan source --lockfile pubspec.lock --lockfile tool/ftemplate_cli/pubspec.lock \
    --lockfile tool/module_dependency_audit/pubspec.lock \
    --lockfile modular/core/modular_core/pubspec.lock \
    --lockfile modular/shell/modular_cli/pubspec.lock --format json \
    --output-file "$LOG_DIR/osv-scanner.json"

echo "==> release_permissions"
RELEASE_APK="$PROJECT_ROOT/build/app/outputs/flutter-apk/app-prod-release.apk"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
AAPT2="$(ls -d "$SDK"/build-tools/*/ 2>/dev/null | sort -V | tail -1)aapt2"
if [ -z "$AAPT2" ] || [ ! -x "$AAPT2" ]; then
  echo "    SKIP (aapt2 not found; CI performs this check)"
elif "$AAPT2" dump permissions "$RELEASE_APK" >"$LOG_DIR/release-permissions.log" 2>&1 \
  && ! grep -q "android.permission.INTERNET" "$LOG_DIR/release-permissions.log"; then
  echo "    PASS"
else
  echo "    FAIL. See $LOG_DIR/release-permissions.log"
  cat "$LOG_DIR/release-permissions.log"
  FAILED=$((FAILED + 1))
fi

echo
if [ "$FAILED" -eq 0 ]; then
  echo "All checks passed."
  exit 0
else
  echo "$FAILED check(s) failed. See $LOG_DIR for details."
  exit 1
fi
