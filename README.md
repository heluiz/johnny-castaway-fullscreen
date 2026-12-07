# Johnny Castaway Fullscreen (Windows 11)

Adaptador independente para executar o Johnny Castaway original de 16 bits no Windows 11 de 64 bits. Usa WineVDM para compatibilidade e WinForms/GDI para ampliar a imagem original de 640 × 400 em tempo real, com interpolação por vizinho mais próximo.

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

## Implementação

O executável Win16 (formato NE) é executado pelo WineVDM. O adaptador lê os quadros da janela original, recorta a área gráfica de 640 × 400, amplia a imagem mantendo a proporção e cobre o monitor principal. Outras proporções usam recorte central para preencher a tela. O usuário pode encerrar com atividade de mouse ou teclado. Não altera a resolução do monitor.

## Verificação e limites

- Testado em Windows 11 x64 (build 26100), 2560 × 1600, escala de 150%.
- Renderização verificada em resolução completa, 4× a resolução original, sem bordas, com pixels definidos.
- O modo de configuração continua usando a interface original.
- O modo de miniatura embutida do Windows (`/p`) não é suportado.
- Som e outras configurações de monitor não foram validados.

## Dependências e direitos

Este repositório contém somente o código do adaptador e scripts de instalação. O executável, os sons, os sprites e demais recursos do Johnny Castaway não são distribuídos aqui. Utilize a sua própria cópia. WineVDM é um projeto independente: https://github.com/otya128/winevdm/releases/tag/v0.9.0.
