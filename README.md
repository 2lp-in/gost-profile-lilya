# gost-profile-lilya

Perfil Operacional **Lilya** (`2.5.0`) para a norma **[GOST 3.3.0](https://gost.2lp.in/3.3.0/RULES.md)**, estendendo **[Kollontai 2.5.0](https://kollontai.2lp.in/2.5.0/RULES.md)**.

## 📋 Metadados e Artefatos Versionados

- **ID do Perfil:** `lilya` (`2.5.0`)
- **Herança (`inherits_from`):** [`kollontai.2lp.in/2.5.0/RULES.md`](https://kollontai.2lp.in/2.5.0/RULES.md)
- **Especificação (`2.5.0`):** [`lilya.2lp.in/2.4.0/RULES.md`](https://lilya.2lp.in/2.5.0/RULES.md) · [`profile.md`](./profile.md)
- **Regras (`2.5.0`):** [`lilya.2lp.in/2.4.0/RULES.toml`](https://lilya.2lp.in/2.5.0/RULES.toml) · [`rules.toml`](./rules.toml)
- **Catálogo de Versões:** [`lilya.2lp.in/versions.json`](https://lilya.2lp.in/versions.json)
- **Forja Canônica:** [Forgejo em Gambi](https://gambi.2lp.in/2lp-in/gost-profile-lilya) · [Espelho Codeberg](https://codeberg.org/2lp-in/gost-profile-lilya)

## 🎯 Especializações e Uso

1. **Dia Zero e SSOT (`.gost/profile.toml`):** Provisione repositórios com `gossnab new <slug>` (que aciona `cccp gost setup` e `cccp hook --install`).
2. **Forja Primária e Push Mirrors:** `gambi.2lp.in` como origem única e espelhos passivos (`pushurl = no_push`).
3. **Rodapé Transfeminista em 2 Linhas:** `Orgulhosamente produzido por uma travesti latina 🏳️‍⚧️ :)` + `{App} v{LongVersion} • por Lumen Pink • Brasil 🇧🇷 • {Licença}`.
4. **Distribuição e CD:** Banca (`banca.2lp.in`), retenção 5/10 no R2 e deploy via Kombinat (`compose.yaml`, `obizero`/`obione`/`obitwo`).

## 🚀 Publicação do Site (`ci_ready`)

Publicação só em tag `v*` (release limpa): a CI do GitHub monta o bundle `site.tar.gz`, anexa à release da tag e publica o manifesto `ci_ready` (`ci-manifest.json`, com repo, SHA e o descritor do bundle: tipo, nome, versão, localização e digest SHA-256) na release `latest`. O job final `notify` avisa o Gossnab uma única vez por (repo, SHA), com o token OIDC efêmero do run; endereço e audiência vêm de variáveis do repo — sem elas, o job pula como verde. O Gossnab valida e despacha; quem entrega é o Kombinat, como passo derradeiro, guiado pelo `manifest_url` declarado na frente `[sites]` de `.gost/delivery.toml` (GOST §10.9). O job `deploy-site` da forja só sai depois da prova de ponta a ponta registada no ticket #45.

## 🚀 Verificação de Conformidade

```bash
./tests/audit_profile.sh
cccp check --strict
```

## 📄 Licença

Orgulhosamente produzido por uma [travesti latina](https://travesti.2lp.in/pt/) 🏳️‍⚧️ :)
por [Lumen Pink](https://lumen.pink) • Brasil 🇧🇷 • [CC-BY-SA-4.0](LICENSE)
