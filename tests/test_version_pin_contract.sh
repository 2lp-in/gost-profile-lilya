#!/usr/bin/env bash
# Contrato do pin de VERSION (lilya#54): exercita o bloco §6 de
# tests/test_lilya_v2_1_spec.sh contra fixtures de VERSION/versions.json.
# Estados legitimos: selo vigente, ou carimbo -dev do cccp cuja base e o
# sucessor imediato (patch+1 ou minor+1) do selo. Todo o resto e FAIL.
set -u
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SPEC_TEST="$REPO_DIR/tests/test_lilya_v2_1_spec.sh"
FAILED=0

BLOCK=$(mktemp)
trap 'rm -f "$BLOCK"' EXIT
awk '/^# 6\. VERSION/{f=1} f{print} f&&/^fi$/{exit}' "$SPEC_TEST" > "$BLOCK"
if [ ! -s "$BLOCK" ]; then
    echo "  [FAIL] bloco §6 nao encontrado em test_lilya_v2_1_spec.sh"
    exit 1
fi

run_case() {
    local desc="$1" version="$2" expect="$3"
    local fix out failed
    fix=$(mktemp -d)
    mkdir -p "$fix/site"
    printf '%s\n' "$version" > "$fix/VERSION"
    printf '{"standard":"lilya","latest":"2.5.0","versions":["2.5.0"]}\n' > "$fix/site/versions.json"
    out=$(
        REPO_DIR="$fix" VERSION_FILE="$fix/VERSION" FAILED=0
        # shellcheck disable=SC1090
        . "$BLOCK"
        echo "FAILED=$FAILED"
    )
    rm -rf "$fix"
    failed=$(printf '%s' "$out" | grep -o 'FAILED=[01]' | tail -1)
    if [ "$expect" = "pass" ] && [ "$failed" = "FAILED=0" ]; then
        echo "  [PASS] $desc"
    elif [ "$expect" = "fail" ] && [ "$failed" = "FAILED=1" ]; then
        echo "  [PASS] $desc"
    else
        echo "  [FAIL] $desc (VERSION='$version', esperado=$expect, obtido=$failed)"
        FAILED=1
    fi
}

echo "=== [CONTRACT] Pin de VERSION em dois estados (lilya#54) ==="
run_case "selo vigente aceito"                 "2.5.0"                          pass
run_case "carimbo -dev patch+1 aceito"         "2.5.1-dev.9+20261228.79d4494"   pass
run_case "carimbo -dev minor+1 aceito"         "2.6.0-dev.9+20261228.79d4494"   pass
run_case "versao limpa estranha rejeitada"     "9.9.9"                          fail
run_case "prefixo v rejeitado"                 "v2.5.0"                         fail
run_case "sucessor limpo sem carimbo rejeitado" "2.5.1"                         fail
run_case "carimbo -dev de base distante rejeitado" "3.0.0-dev.1+20261228.abcdef0" fail
run_case "carimbo -dev malformado rejeitado"   "2.5.1-dev"                      fail

if [ "$FAILED" -eq 0 ]; then
    echo "=== [CONTRACT] pin de VERSION OK ==="
else
    echo "=== [CONTRACT] pin de VERSION FALHOU ==="
    exit 1
fi
