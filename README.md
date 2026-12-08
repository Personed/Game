# SourceDayZ

Código-fonte do cliente, do servidor dedicado e das ferramentas do SourceDayZ. A solução principal usa C++ no Windows x64. O workspace Rust contém o codec PBO.

[Build e CI](#build-e-ci) · [Estrutura](#estrutura) · [Avaliação de desempenho](Docs/AVALIACAO_DESEMPENHO.md)

> [!IMPORTANT]
> Preserve as integrações da **Steam** (Steamworks e `steam_api64`) e do **BattlEye** no cliente, no servidor e nos scripts de build, instalação e empacotamento. Alterações que removam, desativem ou substituam essas integrações ficam fora do escopo do projeto.

## Build e CI

Abra [Game.sln](Game.sln) no **Visual Studio 2026** com MSBuild, ferramentas C++ x64 (toolset v145) e Windows SDK 10.0.26100.0. Selecione a plataforma **x64** e a configuração do alvo que você quer compilar.

| Alvo | Configuração | Comando no Windows | Saída |
| --- | --- | --- | --- |
| Cliente | `Retail` | [`tools\client\build.bat`](tools/client/build.bat) | `build/port-x64/dist/client/DayZ.exe` |
| Servidor dedicado | `Retail Server` | [`tools\server\build.bat`](tools/server/build.bat) | `build/port-x64/dist/server/DayZServer.exe` |

O script [`build\buildRelease.bat`](build/buildRelease.bat) executa as duas compilações em sequência, assim como o [workflow Build and Release](.github/workflows/build-release.yml). Use um worktree por alvo para compilar em paralelo, pois as dependências C++ compartilham arquivos intermediários. Consulte a [avaliação de desempenho](Docs/AVALIACAO_DESEMPENHO.md) para ver as revisões testadas, os resultados e os limites da validação em runtime.

Para empacotar um executável já compilado, use o script da pasta do alvo. O [guia de empacotamento](release-assets/README.md#candidate-and-local-packaging) mostra como baixar só os arquivos do cliente ou do servidor.

## Estrutura

| Caminho | Conteúdo |
| --- | --- |
| [`tools/client/`](tools/client/) e [`tools/server/`](tools/server/) | Comandos de build e empacotamento, validações do pacote e scripts legados específicos de cada alvo. |
| [`.github/scripts/package-release.ps1`](.github/scripts/package-release.ps1) | Lógica compartilhada de empacotamento, manifestos, Git LFS e validação de arquivos. |
| [`RV/`](RV/) | Código do motor e do jogo. |
| [`FileBank/`](FileBank/) e [`binarize/`](binarize/) | Ferramentas de conteúdo e empacotamento. |
| [`rust/`](rust/) | Workspace Rust com o crate `pbo_codec`. |
| [`Docs/`](Docs/) | Notas técnicas e medições. |
