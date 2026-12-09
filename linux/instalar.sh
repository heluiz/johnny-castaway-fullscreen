#!/usr/bin/env bash
# Instala o Johnny Castaway como protetor de tela no Linux (XFCE), usando o
# Johnny Reborn (https://github.com/jno6809/jc_reborn) com o patch desta pasta.
#
# Uso:
#   sudo ./instalar.sh ARQUIVO.zip     o mesmo johnny-castaway-screensaver.zip do Windows
#   sudo ./instalar.sh PASTA           uma pasta com RESOURCE.MAP e RESOURCE.001
#   sudo ./instalar.sh                 reinstala com os arquivos do jogo já instalados
#   sudo ./instalar.sh --desinstalar   remove tudo o que este script instalou
#
# Opções:
#   --sem-ativar   só instala, sem escolher o Johnny Castaway como protetor de tela
#   -h, --ajuda    mostra esta ajuda

set -euo pipefail

JCR_URL="https://github.com/jno6809/jc_reborn"
JCR_COMMIT="524a5803e4fa65f840379c781f40ce39a927032e"

BIN=/usr/local/bin/johnny-castaway
LIBDIR=/usr/local/lib/johnny-castaway
DATADIR=/usr/local/share/johnny-castaway
SRCDIR=/usr/local/src/jc_reborn
APPDIR=/usr/local/share/applications
SAVERDIR=/usr/lib/xscreensaver      # o xfce4-screensaver só aceita temas em pastas conhecidas
TEMA=screensavers-johnny-castaway   # ID do tema no xfce4-screensaver

AQUI="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SCRIPT="${BASH_SOURCE[0]}"
TMP=""
CC=""
FONTE=""
DADOS_MAP=""
DADOS_001=""
USUARIO=""

if [ -t 1 ] && [ -t 2 ]; then
    COR_OK=$'\033[1;32m'; COR_AVISO=$'\033[1;33m'; COR_ERRO=$'\033[1;31m'; COR_FIM=$'\033[0m'
else
    COR_OK=""; COR_AVISO=""; COR_ERRO=""; COR_FIM=""
fi

msg()   { printf '%s==>%s %s\n' "$COR_OK" "$COR_FIM" "$*"; }
aviso() { printf '%s==>%s %s\n' "$COR_AVISO" "$COR_FIM" "$*" >&2; }
erro()  { printf '%sErro:%s %s\n' "$COR_ERRO" "$COR_FIM" "$*" >&2; exit 1; }
uso()   { sed -n '2,/^$/s/^# \{0,1\}//p' "$SCRIPT"; }

virar_root() {
    [ "$(id -u)" -eq 0 ] && return 0
    command -v sudo >/dev/null 2>&1 || erro "Rode este script como root."
    msg "Pedindo permissão de administrador (sudo)..."
    exec sudo -- bash "$SCRIPT" "$@"
}

# Comando que instala as dependências de compilação na distribuição atual.
comando_pacotes() {
    local ids
    # shellcheck source=/dev/null
    ids=" $( . /etc/os-release 2>/dev/null; echo "${ID:-} ${ID_LIKE:-}" ) "
    case "$ids" in
        *" arch "*)                echo "pacman -S --needed git base-devel sdl2-compat" ;;
        *" debian "*|*" ubuntu "*) echo "apt-get install git build-essential libsdl2-dev" ;;
        *" fedora "*|*" rhel "*)   echo "dnf install git make gcc SDL2-devel" ;;
        *" suse "*|*" opensuse "*) echo "zypper install git make gcc libSDL2-devel" ;;
        *)                         echo "" ;;
    esac
}

achar_compilador() {
    command -v cc || command -v gcc || command -v clang || true
}

# Lista (separada por vírgulas) o que falta para compilar; vazio se nada faltar.
faltando() {
    local falta=() lista compilador
    command -v git  >/dev/null 2>&1 || falta+=("git")
    command -v make >/dev/null 2>&1 || falta+=("make")
    compilador="$(achar_compilador)"
    if [ -z "$compilador" ]; then
        falta+=("compilador C")
    else
        printf '#include <stdio.h>\nint main(void) { return 0; }\n' > "$TMP/teste.c"
        printf '#include <SDL2/SDL.h>\nint main(void) { return SDL_Init(0); }\n' > "$TMP/teste-sdl.c"
        if ! "$compilador" "$TMP/teste.c" -o "$TMP/teste" >/dev/null 2>&1; then
            falta+=("bibliotecas de compilação do C")
        elif ! "$compilador" "$TMP/teste-sdl.c" -o "$TMP/teste-sdl" -lSDL2 >/dev/null 2>&1; then
            falta+=("SDL2 para desenvolvimento")
        fi
    fi
    if [ ${#falta[@]} -gt 0 ]; then
        lista="$(printf '%s, ' "${falta[@]}")"
        echo "${lista%, }"
    fi
}

verificar_dependencias() {
    local falta cmd resposta
    falta="$(faltando)"
    CC="$(achar_compilador)"
    [ -z "$falta" ] && return 0

    aviso "Falta instalar: $falta"
    cmd="$(comando_pacotes)"
    [ -n "$cmd" ] || erro "Instale git, make, um compilador C e a SDL2 para desenvolvimento e rode de novo."
    if [ ! -t 0 ]; then
        erro "Instale com: sudo $cmd"
    fi
    read -r -p "Posso instalar agora com \"$cmd\"? [S/n] " resposta
    case "${resposta,,}" in
        ""|s|sim|y|yes) $cmd || erro "A instalação das dependências falhou." ;;
        *) erro "Instale com: sudo $cmd" ;;
    esac
    falta="$(faltando)"
    [ -z "$falta" ] || erro "Ainda falta: $falta"
    CC="$(achar_compilador)"
}

extrair_zip() {   # $1 = arquivo .zip, $2 = pasta de destino
    mkdir -p "$2"
    if command -v unzip >/dev/null 2>&1; then
        unzip -qq -o "$1" -d "$2"
    elif command -v bsdtar >/dev/null 2>&1; then
        bsdtar -xf "$1" -C "$2"
    elif command -v python3 >/dev/null 2>&1; then
        python3 -m zipfile -e "$1" "$2"
    else
        erro "Para abrir o ZIP preciso do unzip, do bsdtar ou do python3."
    fi
}

# Procura RESOURCE.MAP com RESOURCE.001 na mesma pasta (sem diferenciar maiúsculas).
procurar_dados() {   # $1 = pasta
    local map r001
    while IFS= read -r map; do
        r001="$(find "$(dirname "$map")" -maxdepth 1 -type f -iname 'RESOURCE.001' -print -quit)"
        if [ -n "$r001" ]; then
            DADOS_MAP="$map"
            DADOS_001="$r001"
            return 0
        fi
    done < <(find "$1" -maxdepth 4 -type f -iname 'RESOURCE.MAP' | sort)
    return 1
}

localizar_dados() {   # $1 = .zip, pasta, RESOURCE.MAP ou vazio
    local origem="$1" candidato interno zipdir

    if [ -z "$origem" ]; then
        for candidato in "$DATADIR" "$AQUI/../dist/original" \
                         "$AQUI/../johnny-castaway-screensaver.zip" \
                         "$PWD/johnny-castaway-screensaver.zip"; do
            if [ -e "$candidato" ]; then
                origem="$candidato"
                break
            fi
        done
        if [ -z "$origem" ]; then
            uso >&2
            erro "Informe o johnny-castaway-screensaver.zip ou a pasta com RESOURCE.MAP e RESOURCE.001."
        fi
        msg "Usando os arquivos do jogo em $origem"
    fi

    [ -e "$origem" ] || erro "Não encontrei $origem"

    if [ -d "$origem" ]; then
        procurar_dados "$origem" || erro "Não achei RESOURCE.MAP e RESOURCE.001 em $origem"
    elif [[ "${origem,,}" == *.zip ]]; then
        msg "Abrindo $origem..."
        zipdir="$TMP/zip"
        extrair_zip "$origem" "$zipdir" || erro "Não consegui abrir $origem."
        if ! procurar_dados "$zipdir"; then
            # O pacote do Internet Archive guarda os arquivos dentro de scrantic-run.zip
            interno="$(find "$zipdir" -type f -iname 'scrantic-run.zip' -print -quit)"
            if [ -n "$interno" ]; then
                extrair_zip "$interno" "$zipdir/scrantic-run" || erro "Não consegui abrir $interno."
            else
                while IFS= read -r interno; do
                    extrair_zip "$interno" "$interno.d" || aviso "Não consegui abrir $interno."
                done < <(find "$zipdir" -type f -iname '*.zip')
            fi
            procurar_dados "$zipdir" || erro "O ZIP não contém RESOURCE.MAP e RESOURCE.001."
        fi
    elif [[ "$(basename "${origem,,}")" == resource.map ]]; then
        procurar_dados "$(dirname "$origem")" ||
            erro "O RESOURCE.001 precisa estar na mesma pasta que $origem"
    else
        erro "Não sei usar $origem. Informe o .zip ou a pasta com RESOURCE.MAP e RESOURCE.001."
    fi

    if [ ! -s "$DADOS_MAP" ] || [ ! -s "$DADOS_001" ]; then
        erro "RESOURCE.MAP ou RESOURCE.001 está vazio."
    fi
}

compilar() {
    FONTE="$TMP/jc_reborn"
    msg "Baixando o Johnny Reborn (versão ${JCR_COMMIT:0:7})..."
    git -c init.defaultBranch=main init -q "$FONTE"
    git -C "$FONTE" remote add origin "$JCR_URL"
    if git -C "$FONTE" fetch -q --depth 1 origin "$JCR_COMMIT" 2>/dev/null; then
        git -C "$FONTE" -c advice.detachedHead=false checkout -q FETCH_HEAD
    else
        rm -rf "$FONTE"
        git clone -q "$JCR_URL" "$FONTE" || erro "Não consegui baixar $JCR_URL. Confira a internet."
        git -C "$FONTE" -c advice.detachedHead=false checkout -q "$JCR_COMMIT" ||
            erro "A versão $JCR_COMMIT não existe mais no Johnny Reborn."
    fi

    msg "Aplicando o patch do protetor de tela..."
    git -C "$FONTE" apply "$AQUI/protetor-de-tela-linux.patch" || erro "O patch não se aplicou."
    cp "$AQUI/protetor-de-tela-linux.patch" "$FONTE/"

    msg "Compilando..."
    if ! make -C "$FONTE" -f Makefile.linux CC="$CC" CFLAGS="-O2 -std=c99" \
            > "$TMP/compilacao.log" 2>&1; then
        tail -n 30 "$TMP/compilacao.log" >&2
        erro "A compilação falhou (veja as mensagens acima)."
    fi
}

escrever_leiame() {
    cat > "$DATADIR/LEIA-ME.txt" <<EOF
Johnny Castaway (Sierra/Dynamix, 1992) no Linux, pelo Johnny Reborn

Instalado pelo linux/instalar.sh do repositório johnny-castaway-fullscreen:
  atalho (rode este)            $BIN
  motor com o patch             $LIBDIR/jc_reborn
  sua cópia dos dados do jogo   $DATADIR/RESOURCE.MAP e RESOURCE.001
  código-fonte (GNU GPL v3)     $SRCDIR/
  ligação para o protetor       $SAVERDIR/johnny-castaway
  item do menu                  $APPDIR/johnny-castaway.desktop
  tema do protetor de tela      $APPDIR/screensavers/johnny-castaway.desktop

Opções: JC_FIT=contain johnny-castaway      imagem inteira, com bordas
        JC_AREA_HEIGHT=480 johnny-castaway  inclui as 80 linhas de baixo do quadro
O progresso da história fica em ~/.jc_reborn de cada usuário.

Para remover: sudo ./instalar.sh --desinstalar (na pasta linux do repositório)
EOF
    chmod 644 "$DATADIR/LEIA-ME.txt"
}

instalar_arquivos() {
    local saida
    msg "Instalando..."
    mkdir -p /usr/local/bin /usr/local/src "$SAVERDIR"
    install -d -m 755 "$LIBDIR" "$DATADIR" "$APPDIR/screensavers"
    install -m 755 "$FONTE/jc_reborn" "$LIBDIR/jc_reborn"
    saida="$("$LIBDIR/jc_reborn" version 2>&1 || true)"   # "version" sai com código 1
    grep -q "Johnny Reborn" <<< "$saida" || erro "O programa compilado não executou."
    if [ "$(readlink -f "$DADOS_MAP")" != "$(readlink -f "$DATADIR/RESOURCE.MAP")" ]; then
        install -m 644 "$DADOS_MAP" "$DATADIR/RESOURCE.MAP"
    fi
    if [ "$(readlink -f "$DADOS_001")" != "$(readlink -f "$DATADIR/RESOURCE.001")" ]; then
        install -m 644 "$DADOS_001" "$DATADIR/RESOURCE.001"
    fi
    install -m 755 "$AQUI/johnny-castaway" "$BIN"
    install -m 644 "$AQUI/applications/johnny-castaway.desktop" "$APPDIR/johnny-castaway.desktop"
    install -m 644 "$AQUI/applications/screensavers/johnny-castaway.desktop" \
                   "$APPDIR/screensavers/johnny-castaway.desktop"
    ln -sfn "$BIN" "$SAVERDIR/johnny-castaway"

    # Código-fonte com o patch, para consulta e para recompilar
    make -C "$FONTE" -f Makefile.linux clean > /dev/null 2>&1 || true
    rm -rf "$SRCDIR"
    cp -R "$FONTE" "$SRCDIR"
    chmod -R u=rwX,go=rX "$SRCDIR"

    escrever_leiame
}

# Roda xfconf-query na sessão do usuário que chamou o sudo.
xfconf_usuario() {
    sudo -u "$USUARIO" env DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$(id -u "$USUARIO")/bus" \
        xfconf-query -c xfce4-screensaver "$@"
}

sessao_disponivel() {
    USUARIO="${SUDO_USER:-}"
    [ -n "$USUARIO" ] && [ "$USUARIO" != root ] &&
        command -v xfconf-query >/dev/null 2>&1 &&
        [ -S "/run/user/$(id -u "$USUARIO")/bus" ]
}

ativar_protetor() {
    local manual="Para usar como protetor de tela: Configurações > Proteção de tela > Johnny Castaway."
    if ! command -v xfce4-screensaver >/dev/null 2>&1; then
        aviso "O xfce4-screensaver não está instalado. Instale o pacote xfce4-screensaver para usar como protetor de tela."
        return 0
    fi
    if ! sessao_disponivel; then
        aviso "$manual"
        return 0
    fi
    if xfconf_usuario -p /saver/mode -n -t int -s 2 &&
       xfconf_usuario -p /saver/themes/list -n -a -t string -s "$TEMA"; then
        msg "Johnny Castaway escolhido como protetor de tela de $USUARIO."
    else
        aviso "$manual"
    fi
}

desativar_protetor() {
    local lista
    sessao_disponivel || return 0
    lista="$(xfconf_usuario -p /saver/themes/list 2>/dev/null || true)"
    if grep -qx "$TEMA" <<< "$lista"; then
        xfconf_usuario -p /saver/mode -s 0 || true
        xfconf_usuario -p /saver/themes/list -r || true
        msg "A proteção de tela de $USUARIO voltou para a tela preta."
    fi
}

desinstalar() {
    msg "Removendo o Johnny Castaway..."
    if [ -L "$SAVERDIR/johnny-castaway" ]; then
        rm -f "$SAVERDIR/johnny-castaway"
    fi
    rm -f "$BIN" "$APPDIR/johnny-castaway.desktop" "$APPDIR/screensavers/johnny-castaway.desktop"
    rm -rf "$LIBDIR" "$DATADIR" "$SRCDIR"
    rmdir "$APPDIR/screensavers" "$SAVERDIR" 2> /dev/null || true   # só se ficaram vazias
    desativar_protetor
    msg "Pronto. O progresso da história de cada usuário fica em ~/.jc_reborn, se quiser apagar."
}

main() {
    local origem="" ativar=1 acao=instalar arg

    for arg in "$@"; do
        case "$arg" in
            -h|--ajuda|--help)          uso; exit 0 ;;
            --desinstalar|--uninstall)  acao=desinstalar ;;
            --sem-ativar|--no-activate) ativar=0 ;;
            -*) erro "Opção desconhecida: $arg (veja --ajuda)" ;;
            *)  [ -z "$origem" ] || erro "Informe só um arquivo ou uma pasta."
                origem="$arg" ;;
        esac
    done

    virar_root "$@"

    if [ "$acao" = desinstalar ]; then
        desinstalar
        exit 0
    fi

    for arg in protetor-de-tela-linux.patch johnny-castaway \
               applications/johnny-castaway.desktop \
               applications/screensavers/johnny-castaway.desktop; do
        [ -f "$AQUI/$arg" ] || erro "Falta $arg em $AQUI. Use a pasta linux completa do repositório."
    done

    TMP="$(mktemp -d)"
    trap 'rm -rf "$TMP"' EXIT

    localizar_dados "$origem"
    verificar_dependencias
    compilar
    instalar_arquivos
    if [ "$ativar" -eq 1 ]; then
        ativar_protetor
    fi

    msg "Pronto!"
    cat <<EOF
  Menu:             Jogos > Johnny Castaway (ou o comando johnny-castaway)
  Protetor de tela: Configurações > Proteção de tela (tempo de espera e prévia)
  Sem cortes:       JC_FIT=contain johnny-castaway
  Desinstalar:      sudo $SCRIPT --desinstalar
EOF
}

main "$@"
