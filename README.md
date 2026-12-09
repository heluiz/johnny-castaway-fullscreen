# Johnny Castaway Fullscreen (Windows 11 e Linux)

Adaptador independente para executar o Johnny Castaway original de 16 bits no Windows 11 de 64 bits. Usa WineVDM para compatibilidade e WinForms/GDI para ampliar a imagem original de 640 × 400 em tempo real, com interpolação por vizinho mais próximo.

No Linux, o mesmo resultado vem do [Johnny Reborn](https://github.com/jno6809/jc_reborn), um motor livre que lê os recursos originais, com um patch para tela cheia e para a proteção de tela do XFCE.

## Como usar

Requisitos: Windows 11 x64, .NET Framework 4.x, acesso à internet para baixar a versão 0.9.0 do WineVDM e sua própria cópia do pacote `johnny-castaway-screensaver.zip` contendo `scrantic-run.zip`.

1. Baixe o arquivo original `johnny-castaway-screensaver.zip` no [Internet Archive](https://archive.org/details/johnny-castaway-screensaver).

2. No PowerShell, na pasta do repositório, execute:

```powershell
.\setup.ps1 -OriginalZip 'C:\caminho\johnny-castaway-screensaver.zip'
```

- `dist\JohnnyCastaway.exe`: iniciar em tela cheia.
- `dist\JohnnyCastaway.scr`: adaptador de protetor de tela.
- `dist\Ativar no Windows.cmd`: selecionar o protetor de tela para o usuário atual.
- `JohnnyCastaway.scr /c`: abrir as configurações originais.

Mantenha a pasta `dist` no mesmo local depois de instalar. O arquivo INI aponta para os recursos originais.

## Como usar no Linux (XFCE)

Requisitos: git, make, um compilador C e a SDL2 para desenvolvimento (se faltar algo, o instalador mostra o comando da sua distribuição), acesso à internet para baixar o Johnny Reborn e a mesma cópia do `johnny-castaway-screensaver.zip`.

1. Baixe o `johnny-castaway-screensaver.zip` no [Internet Archive](https://archive.org/details/johnny-castaway-screensaver).

2. No terminal, na pasta do repositório, execute:

```bash
sudo ./linux/instalar.sh ~/Downloads/johnny-castaway-screensaver.zip
```

O instalador também aceita uma pasta com `RESOURCE.MAP` e `RESOURCE.001`, como a `dist\original` gerada no Windows. Ele baixa o Johnny Reborn na versão fixada, aplica `linux/protetor-de-tela-linux.patch`, compila e instala em `/usr/local`.

- Menu Jogos > Johnny Castaway, ou o comando `johnny-castaway`: iniciar em tela cheia. Encerra com mouse, toque ou teclado.
- Proteção de tela do XFCE: o tema Johnny Castaway já fica escolhido para o seu usuário. Use `--sem-ativar` para só instalar.
- `JC_FIT=contain johnny-castaway`: mostrar a imagem inteira, com bordas. `JC_AREA_HEIGHT=480` inclui as 80 linhas de baixo do quadro.
- `sudo ./linux/instalar.sh --desinstalar`: remover tudo e voltar a proteção de tela para a tela preta.

## Implementação

O executável Win16 (formato NE) é executado pelo WineVDM. O adaptador lê os quadros da janela original, recorta a área gráfica de 640 × 400, amplia a imagem mantendo a proporção e cobre o monitor principal. Outras proporções usam recorte central para preencher a tela. O usuário pode encerrar com atividade de mouse ou teclado. Não altera a resolução do monitor.

No Linux, o patch faz o Johnny Reborn desenhar num quadro virtual de 640 × 480 e ampliar a mesma área de 640 × 400 com o renderizador por software da SDL, sem OpenGL, o que mantém o uso de CPU baixo em máquinas sem aceleração 3D. Dentro do xfce4-screensaver, desenha na janela recebida em `XSCREENSAVER_WINDOW`. O tema aponta para `/usr/lib/xscreensaver`, uma das pastas de onde o protetor aceita executar temas.

## Verificação e limites

- Testado em Windows 11 x64 (build 26100), 2560 × 1600, escala de 150%.
- Renderização verificada em resolução completa, 4× a resolução original, sem bordas, com pixels definidos.
- O modo de configuração continua usando a interface original.
- O modo de miniatura embutida do Windows (`/p`) não é suportado.
- Som e outras configurações de monitor não foram validados.
- Linux: testado no Arch Linux com xfce4-screensaver 4.20 num netbook Positivo Mobo 5950 (Atom N2600, vídeo sem aceleração 3D) e no Ubuntu 24.04 com SDL 2.30, xfwm4 e xfce4-screensaver 4.18 em tela virtual (Xvfb) de 1024 × 600.
- Linux: sem som. O Johnny Reborn precisa de arquivos WAV extraídos à parte, e o atalho usa a opção `nosound`.
- Linux: a proteção de tela depende do xfce4-screensaver. Em outros ambientes, use o atalho do menu ou o comando `johnny-castaway`.

## Dependências e direitos

Este repositório contém somente o código do adaptador, o patch para Linux e scripts de instalação. O executável, os sons, os sprites e demais recursos do Johnny Castaway não são distribuídos aqui. Utilize a sua própria cópia. WineVDM é um projeto independente: https://github.com/otya128/winevdm/releases/tag/v0.9.0.

O Johnny Reborn, de Jeremie Guillaume, também é um projeto independente, distribuído sob a GNU GPL versão 3 ou posterior: https://github.com/jno6809/jc_reborn. O instalador baixa o código dele, e o patch em `linux/protetor-de-tela-linux.patch` é distribuído sob a mesma licença.
