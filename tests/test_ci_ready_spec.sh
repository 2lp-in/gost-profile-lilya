#!/bin/bash
set -eo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "=== [TEST] Auditoria da adopcao ci_ready na publicacao do site (Ticket #45) ==="

check_ci_ready() {
    local root="$1"
    local delivery="$root/.gost/delivery.toml"
    local ghwf="$root/.github/workflows/ci.yml"
    local fjwf="$root/.forgejo/workflows/ci.yml"
    local failed=0

    # 1. delivery.toml: a frente [sites] declara o interruptor ci_ready
    if grep -qF 'name = "gost-profile-lilya"' "$delivery" && \
       grep -qF 'domain = "lilya.2lp.in"' "$delivery" && \
       grep -qF 'manifest_url = "https://github.com/lumenpink/gost-profile-lilya/releases/latest/download/ci-manifest.json"' "$delivery"; then
        true
    else
        echo "  [FAIL] [sites] sem name/domain/manifest_url do ci_ready"
        failed=1
    fi

    # 2. GitHub: publicacao so em tag v* (gost#57)
    if grep -qF -- "- 'v*'" "$ghwf" && \
       grep -qF "startsWith(github.ref, 'refs/tags/v')" "$ghwf"; then
        true
    else
        echo "  [FAIL] Workflow do GitHub sem gatilho de tag v* no publish"
        failed=1
    fi

    # 3. Publish: bundle site.tar.gz anexado a release da tag + descritor
    if grep -qF 'tar -czf site.tar.gz -C site .' "$ghwf" && \
       grep -qF 'gh release upload "$REL" site.tar.gz --clobber' "$ghwf" && \
       grep -qF 'releases/download/${REL}/site.tar.gz' "$ghwf" && \
       grep -qF -- '--arg type "site"' "$ghwf" && \
       grep -qF 'digest' "$ghwf" && \
       grep -qF 'sha256:' "$ghwf"; then
        true
    else
        echo "  [FAIL] Publish sem bundle na release da tag ou sem descritor (type/location/digest)"
        failed=1
    fi

    # 4. Notify canonico: needs com success(), manifesto {repo, sha, artifacts}
    #    publicado na release latest e evento ci_ready uma vez por (repo, SHA)
    if grep -qF 'needs: [test, publish]' "$ghwf" && \
       grep -qF "if: success() && vars.GOSSNAB_URL != '' && vars.GOSSNAB_AUDIENCE != ''" "$ghwf" && \
       grep -qF '{repo: "${{ github.repository }}", sha: "${{ github.sha }}", artifacts: .}' "$ghwf" && \
       grep -qF 'gh release upload latest ci-manifest.json --clobber' "$ghwf" && \
       grep -qF '"X-GitHub-Event: ci_ready"' "$ghwf"; then
        true
    else
        echo "  [FAIL] Job notify fora do molde canonico (needs/manifesto/latest/ci_ready)"
        failed=1
    fi

    # 5. OIDC efemero e desacoplamento: id-token, token do run, variaveis do
    #    repo; nenhum endereco de infra hardcoded nem segredo alem do
    #    GITHUB_TOKEN automatico
    if grep -qF 'id-token: write' "$ghwf" && \
       grep -qF 'ACTIONS_ID_TOKEN_REQUEST_TOKEN' "$ghwf" && \
       ! grep -qF 'gossnab.2lp.in' "$ghwf" && \
       ! grep -qF 'gambi.2lp.in' "$ghwf" && \
       [ -z "$(grep -o 'secrets\.[A-Z_]*' "$ghwf" | grep -v 'secrets.GITHUB_TOKEN' || true)" ]; then
        true
    else
        echo "  [FAIL] Notify sem OIDC efemero, com infra hardcoded ou com segredo indevido"
        failed=1
    fi

    # 6. Caminho antigo preservado ate a prova de ponta a ponta: o job
    #    deploy-site da forja so sai depois do aceite vivo (corpo do #45)
    if grep -qF 'deploy-site:' "$fjwf"; then
        true
    else
        echo "  [FAIL] deploy-site removido da forja antes da prova de aceite"
        failed=1
    fi

    return $failed
}

if check_ci_ready "$REPO_ROOT"; then
    echo "  [PASS] Contrato ci_ready presente (delivery, publish, notify, desacoplamento)!"
else
    echo "❌ [FAIL] Auditoria ci_ready falhou."
    exit 1
fi

echo "=== [MUTATION] Verificando sensibilidade dos testes a mutacoes ==="

TMP_MUTANT=$(mktemp -d)
trap 'rm -rf "$TMP_MUTANT"' EXIT

make_mutant() {
    mkdir -p "$TMP_MUTANT/.gost" "$TMP_MUTANT/.github/workflows" "$TMP_MUTANT/.forgejo/workflows"
    cp "$REPO_ROOT/.gost/delivery.toml" "$TMP_MUTANT/.gost/delivery.toml"
    cp "$REPO_ROOT/.github/workflows/ci.yml" "$TMP_MUTANT/.github/workflows/ci.yml"
    cp "$REPO_ROOT/.forgejo/workflows/ci.yml" "$TMP_MUTANT/.forgejo/workflows/ci.yml"
}

# Mutante 1: omissao do manifest_url (interruptor desligado em silencio)
make_mutant
sed -i '/manifest_url/d' "$TMP_MUTANT/.gost/delivery.toml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 1 (sem manifest_url) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 1 (sem manifest_url) capturado"
fi

# Mutante 2: evento trocado (notify deixa de ser ci_ready)
make_mutant
sed -i 's/ci_ready/package_uploaded/g' "$TMP_MUTANT/.github/workflows/ci.yml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 2 (evento nao e ci_ready) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 2 (evento nao e ci_ready) capturado"
fi

# Mutante 3: notify sem a guarda de variaveis (deixa de pular como verde)
make_mutant
sed -i '/vars.GOSSNAB_URL/d' "$TMP_MUTANT/.github/workflows/ci.yml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 3 (sem skip-verde por variaveis) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 3 (sem skip-verde por variaveis) capturado"
fi

# Mutante 4: remocao prematura do deploy-site da forja
make_mutant
sed -i '/deploy-site:/d' "$TMP_MUTANT/.forgejo/workflows/ci.yml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 4 (deploy-site removido cedo demais) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 4 (deploy-site removido cedo demais) capturado"
fi

# Mutante 5: notify sem a permissao id-token (OIDC efemero some, gossnab#120)
make_mutant
sed -i '/id-token: write/d' "$TMP_MUTANT/.github/workflows/ci.yml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 5 (sem id-token: write) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 5 (sem id-token: write) capturado"
fi

# Mutante 6: endereco de infra hardcoded no workflow (desacoplamento quebrado)
make_mutant
sed -i 's|vars.GOSSNAB_URL|https://gossnab.2lp.in|' "$TMP_MUTANT/.github/workflows/ci.yml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 6 (infra hardcoded) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 6 (infra hardcoded) capturado"
fi

# Mutante 7: publish sem o gatilho de tag (publicacao fora de release limpa)
make_mutant
sed -i "/- 'v\*'/d" "$TMP_MUTANT/.github/workflows/ci.yml"
if check_ci_ready "$TMP_MUTANT" >/dev/null 2>&1; then
    echo "  [FAIL] Mutante 7 (sem gatilho de tag v*) nao foi capturado!"
    exit 1
else
    echo "  [PASS] Mutante 7 (sem gatilho de tag v*) capturado"
fi

echo "✔ [GREEN TEST] Todas as assercoes e mutacoes foram aprovadas."
exit 0
