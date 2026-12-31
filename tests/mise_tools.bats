#!/usr/bin/env bats

# Behavior of mise entries, checked against a fake mise that records its calls

load test_helper

setup() {
    FAKE_BIN=$(mktemp -d)
    export MISE_LOG="${FAKE_BIN}/calls"
    printf '#!/bin/sh\necho "$*" >> "$MISE_LOG"\n' > "${FAKE_BIN}/mise"
    chmod +x "${FAKE_BIN}/mise"
    export PATH="${FAKE_BIN}:${PATH}"
}

teardown() {
    rm -rf "$FAKE_BIN"
}

@test "install-tool passes comma-separated versions to one mise use, first as default" {
    "${LIB_DIR}/install-tool" "mise:node@26,24"
    grep -qx "use -g node@26 node@24" "$MISE_LOG"
}

@test "install-tool defaults a mise entry to latest" {
    "${LIB_DIR}/install-tool" "mise:uv"
    grep -qx "use -g uv@latest" "$MISE_LOG"
}

@test "install-tool keeps mise tool options" {
    "${LIB_DIR}/install-tool" "mise:pipx:reuse[extras=charset-normalizer]"
    grep -qx "use -g pipx:reuse\[extras=charset-normalizer\]@latest" "$MISE_LOG"
}

@test "uninstall-tool drops mise tool options" {
    "${LIB_DIR}/uninstall-tool" "mise:pipx:reuse[extras=charset-normalizer]"
    grep -qx "unuse -g pipx:reuse" "$MISE_LOG"
    grep -qx "uninstall --all --yes pipx:reuse" "$MISE_LOG"
}

@test "tools.conf declares the mise global tools" {
    for entry in "mise:node@26,24" "mise:bun" "mise:uv" "mise:grype" "mise:syft" \
        "mise:pipx:reuse[extras=charset-normalizer]"; do
        awk -v want="$entry" '$1 == want { found = 1 } END { exit !found }' "${PROJECT_DIR}/tools.conf"
    done
}

@test "tools.conf takes bun from mise only" {
    ! grep -q '^brew:oven-sh/bun/bun' "${PROJECT_DIR}/tools.conf"
}

@test "install-tool installs no mise plugin" {
    "${LIB_DIR}/install-tool" "mise:gradle"
    ! grep -q "^plugins " "$MISE_LOG"
}

@test "uninstall-tool unuses, uninstalls, then removes a leftover plugin" {
    "${LIB_DIR}/uninstall-tool" "mise:gradle"
    [[ "$(cat "$MISE_LOG")" == $'unuse -g gradle\nuninstall --all --yes gradle\nplugins uninstall gradle' ]]
}
