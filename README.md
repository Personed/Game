# SourceDayZ — DayZ Source

Este repositório contém o código-fonte do SourceDayZ.

## Versões e desenvolvimento

- O workflow **Build and Release** compila cliente `Retail` e servidor `Retail Server` para Windows x64 quando uma versão é solicitada manualmente. Use `v1.2.3` para release estável ou `v1.2.3-rc.1` para pré-release. A tag publica no GitHub os binários que passaram na homologação. Veja o [fluxo de release e os assets no Git LFS](release-assets/README.md).
- A migração para Rust prioriza o jogo em execução. O primeiro piloto é a descompressão PBO no cliente e no servidor, seguido de mipmaps no cliente DX11 e de trabalho de replicação ou A* no servidor conforme o perfil. As ferramentas têm prioridade secundária. Veja o [plano de desempenho](Docs/superpowers/plans/2026-11-21-desempenho-cliente-servidor-rust.md).

## Distribuição privada e LAN

Os binários Windows x64 publicados neste repositório usam o perfil privado/LAN.
Steam, autenticação de conta Steam e BattlEye ficam desativados nesse perfil.
Use os pacotes em redes privadas com participantes de confiança.
