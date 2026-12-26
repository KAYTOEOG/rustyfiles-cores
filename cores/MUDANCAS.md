# rustyfiles cores: o que muda em relação ao oficial

Versão modificada, sem ligação com o projeto oficial. O programa original é de [gelenmedya/rustyfiles](https://github.com/gelenmedya/rustyfiles), com licença MIT (arquivo `LICENSE`).

## Como instalar (Windows)

Precisa de uns 30 GB livres e de uns 20 minutos. O script baixa o código oficial, aplica as mudanças, compila e apaga os temporários.

1. Baixe `compilar-rustyfiles.ps1` e `mudancas-rustyfiles.patch`, desta pasta, para a pasta Downloads.
2. No PowerShell (para usar outro disco, junte `-Pasta D:\temp` no fim):

```
powershell -ExecutionPolicy Bypass -File "$env:USERPROFILE\Downloads\compilar-rustyfiles.ps1"
```

3. Abra pelo atalho "rustyfiles cores" na área de trabalho.

## Base

Base: rustyfiles 1.3.3 (`gelenmedya/rustyfiles`, commit `48f83e57806906555b5ee7b90ce68cb0fa569a94`).

- `oficial`: o código oficial da base, sem os workflows do GitHub.
- `main`: o oficial mais as mudanças abaixo. `git diff oficial main -- . ':!cores'` mostra tudo.

| # | Mudança | Como saber se o oficial já tem | Onde fica |
|---|---|---|---|
| 1 | Cor própria na barra de uso dos discos internos e dos externos | opção de cor por tipo de disco em Aparência > Tema | `external_drive_color`, `internal_drive_color`, `places.rs` |
| 2 | Pasta oculta fixada some quando os itens ocultos estão desligados | fixar uma pasta oculta e apertar Ctrl+H | `pin_shown` em `places.rs` |
| 3 | Recentes dentro de pasta oculta somem junto | abrir um arquivo em pasta oculta e apertar Ctrl+H | `in_hidden` em `places.rs` |
| 4 | Botão da Visão de Tarefas ao lado do Iniciar do Dock | botão ou opção de Task View no Dock | `dock_task_view`, `dock/left.rs`, `dock/plan.rs` |
| 5 | Fim da barra de uso em amarelo (80%) e vermelho (90%) | barra com mais de uma cor | `drive_bar_yellow_from`, `drive_bar_red_from`, `drive_bar_parts` |
| 6 | Correção: o Dock ficava opaco em todos os monitores, e mesmo com a barra única desligada | ver se `sync_plain` em `dock/host.rs` decide por monitor | `solid_island`, `sync_plain` |
| 7 | Mídia tocando no Dock, com anterior, play/pause e próxima | controles de mídia fixos na ilha direita | `dock_media`, `dock/right.rs` |
| 8 | Ícone do rustyfiles fixado no Dock segue o ícone escolhido em Aparência | fechar a última janela e ver se o ícone fixado muda | `wear_app_icon` em `dock/own_pins.rs` |
| 9 | Botões de girar para a esquerda e para a direita na barra de cima, só com imagens selecionadas | selecionar uma foto e olhar a barra | `rotateleft`, `rotateright` em `toolbar_layout.rs`, `workspace.rs` |

## Quando sair versão oficial nova

1. Pôr o código novo no ramo `oficial`, em um commit só, sem `.github/workflows`.
2. Para cada linha da tabela, ver se o oficial novo já faz aquilo. Se já faz, a mudança sai daqui. Se faz só parte, fica só o que falta.
3. Reaplicar as que sobraram em cima do oficial novo e conferir na compilação para Windows, porque o código do Dock não é compilado no Linux.
4. Atualizar esta tabela, a versão da base, e o commit e o patch do `compilar-rustyfiles.ps1`.

O patch que o script usa sai de `git diff --binary oficial main -- . ':!cores'`.
