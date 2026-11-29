# Psych Engine PS4 - base de build (Etapa 0)

## Instalar usando só o celular
1. No repo: **Add file → Create new file** → nome `.github/workflows/build.yml` → cole o conteúdo do `build.yml` → Commit.
2. **Apague** `.github/workflows/main.yml` (é o workflow Haxe da Psych original; vai falhar).
3. **Add file → Upload files** → envie `psych-ps4-base.zip` renomeado para `bootstrap/base.zip`
   (o GitHub não descompacta ZIP sozinho).
4. Crie `.github/workflows/bootstrap.yml` colando o `bootstrap.yml` → Commit.
5. **Actions → Bootstrap (extrair ZIP no repo) → Run workflow**. Ele extrai tudo na raiz e commita.
6. O push dispara **Build PS4 PKG**. Ao terminar: abra a execução → **Artifacts → PsychEngine-PS4-pkg**.
7. Se falhar: baixe o artifact **build-logs** (ou copie o texto do passo que ficou vermelho) e me envie.

## O que a Etapa 0 faz no PS4
Abre o app, cria `/data/PsychEngine/{mods,assets,logs}`, conta os mods e grava
`/data/PsychEngine/logs/engine.log` por 10 s. Tela preta é esperado (vídeo entra na Etapa 1).
Sucesso = o arquivo `engine.log` aparecer via FTP.

## Estrutura
```
.github/workflows/build.yml   CI: toolchain -> make -> make pkg -> artifact
bootstrap/bootstrap.yml       (colar manualmente) extrai o ZIP no repo
Makefile                      clang + ld.lld, flags do OpenOrbis
sfo.xml                       metadados do PKG (TITLE_ID, CONTENT_ID...)
scripts/                      fetch_toolchain, fetch_thirdparty, make_sfo.py, build_pkg.sh, make_release_zip.sh
sce_sys/icon0.png             ícone 512x512 (obrigatório)
src/main.cpp, src/core/*      etapa 0
```
Lua 5.4.7 e stb são baixados pelo CI em `third_party/` (não ficam no repo).

## Pontos NÃO verificados (não consegui rodar o toolchain real aqui)
- Nome exato do asset de release do toolchain (o script lista os assets e faz fallback para `git clone`).
- Flags do `create-fself` / sintaxe `sfo_setentry` / `pkg_build` (seguem os samples do OpenOrbis, de memória).
- Não encontrei confirmação da imagem Docker `openorbis/toolchain`; por isso o CI baixa o toolchain oficial.
Qualquer divergência aparece no log do CI e eu ajusto na rodada seguinte.
