# SourceDayZ

Código-fonte do cliente, do servidor dedicado e das ferramentas do SourceDayZ. A solução principal usa C++ no Windows x64. O workspace Rust contém o codec PBO.

[Build e CI](#build-e-ci) · [Estrutura](#estrutura) · [Avaliação de desempenho](Docs/AVALIACAO_DESEMPENHO.md)

> [!IMPORTANT]
> Preserve as integrações da **Steam** (Steamworks e `steam_api64`) e do **BattlEye** no cliente, no servidor e nos scripts de build, instalação e empacotamento. Alterações que removam, desativem ou substituam essas integrações ficam fora do escopo do projeto.

## Build e CI

Abra [Game.sln](Game.sln) no **Visual Studio 2026** com MSBuild, ferramentas C++ x64 (toolset v145) e Windows SDK 10.0.26100.0. Selecione a plataforma **x64** e a configuração do alvo que você quer compilar.

| Alvo | Configuração |
| --- | --- |
| Cliente | `Retail` |
| Servidor dedicado | `Retail Server` |

O linker precisa do `steam_api64.lib` x64 do [Steamworks SDK](https://partner.steamgames.com/doc/sdk/api). Em um terminal de desenvolvimento x64 do Visual Studio, acrescente o diretório que contém a biblioteca à variável `LIB` antes de compilar. Por exemplo, com o SDK extraído em `C:\SDKs\steamworks`:

```powershell
$steamLib = 'C:\SDKs\steamworks\redistributable_bin\win64'
if (-not (Test-Path -LiteralPath (Join-Path $steamLib 'steam_api64.lib') -PathType Leaf)) {
    throw "steam_api64.lib ausente em $steamLib"
}
$env:LIB = "$steamLib;$env:LIB"
cmd /c build\buildRelease.bat
```

O mesmo diretório precisa estar disponível ao linker no runner Windows. A execução requer o `steam_api64.dll` correspondente ao lado do executável ou em um diretório de busca de DLLs.

No Windows, [`build\buildRelease.bat`](build/buildRelease.bat) executa as duas compilações na mesma ordem que o [workflow Build and Release](.github/workflows/build-release.yml). Consulte a [avaliação de desempenho](Docs/AVALIACAO_DESEMPENHO.md) para ver as revisões testadas, os resultados e os limites da validação em runtime.

## Estrutura

| Caminho | Conteúdo |
| --- | --- |
| [`RV/`](RV/) | Código do motor e do jogo. |
| [`FileBank/`](FileBank/) e [`binarize/`](binarize/) | Ferramentas de conteúdo e empacotamento. |
| [`rust/`](rust/) | Workspace Rust com o crate `pbo_codec`. |
| [`Docs/`](Docs/) | Notas técnicas e medições. |
