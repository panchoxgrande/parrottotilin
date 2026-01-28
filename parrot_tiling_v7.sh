#!/usr/bin/env bash

if [ "$EUID" -ne 0 ]; then 
  echo "[-] Por favor, ejecuta con sudo."
  exit 1
fi

USER_NAME=$(logname)
USER_HOME=$(eval echo "~$USER_NAME")

echo "[*] Corrigiendo dependencias para Parrot 7..."

# Eliminamos 'xcb' y nos aseguramos de que zsh esté presente
apt update
apt install -y zsh bspwm sxhkd polybar picom rofi kitty neovim \
    bat lsd build-essential git vim libxcb1-dev libxcb-util-dev \
    libxcb-ewmh-dev libxcb-randr0-dev libxcb-icccm4-dev \
    libxcb-keysyms1-dev libxcb-xinerama0-dev libasound2-dev \
    libxcb-xtest0-dev libxcb-shape0-dev feh fontconfig unzip curl

# Verificación de ZSH para Oh My Zsh
if ! command -v zsh >/dev/null 2>&1; then
    echo "[-] Error crítico: zsh no se pudo instalar. Revisa tu conexión o repositorios."
    exit 1
fi

# 2. INSTALACIÓN DE NERD FONTS (JetBrainsMono)
echo "[*] Descargando e instalando JetBrainsMono Nerd Font..."
FONT_DIR="$USER_HOME/.local/share/fonts"
sudo -u $USER_NAME mkdir -p $FONT_DIR
cd /tmp
curl -LO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
unzip -o JetBrainsMono.zip -d $FONT_DIR
rm JetBrainsMono.zip
sudo -u $USER_NAME fc-cache -fv

# 3. ESTRUCTURA DE CONFIGURACIÓN
echo "[*] Creando estructura de carpetas .config..."
sudo -u $USER_NAME mkdir -p $USER_HOME/.config/{bspwm,sxhkd,polybar,picom,rofi,nvim,kitty,scripts}

# 4. SCRIPT DE RESIZE (Smart Resize)
echo "[*] Configurando Smart Resize Engine..."
cat << 'EOF' > $USER_HOME/.config/scripts/resize.sh
#!/usr/bin/env dash
if bspc query -N -n focused.floating > /dev/null; then
    step=20
else
    step=100
fi
case "$1" in
    west)  dir=right; falldir=left;   x="-$step"; y=0;;
    east)  dir=right; falldir=left;   x="$step";  y=0;;
    north) dir=top;   falldir=bottom; x=0;        y="-$step";;
    south) dir=top;   falldir=bottom; x=0;        y="$step";;
esac
bspc node -z "$dir" "$x" "$y" || bspc node -z "$falldir" "$x" "$y"
EOF
chmod +x $USER_HOME/.config/scripts/resize.sh

# 5. CONFIGURACIÓN DE BSPWM (Auto-start)
echo "[*] Configurando bspwmrc..."
cat << EOF > $USER_HOME/.config/bspwm/bspwmrc
#!/bin/bash
sxhkd &
picom --animations -b &
feh --bg-fill /usr/share/backgrounds/parrot/flat-grey.png &
polybar &

bspc monitor -d I II III IV V VI
bspc config border_width         2
bspc config window_gap          10
bspc config split_ratio          0.52
bspc config focus_follows_pointer true
EOF
chmod +x $USER_HOME/.config/bspwm/bspwmrc

# 6. CONFIGURACIÓN DE SXHKD
echo "[*] Configurando sxhkdrc (Atajos)..."
cat << EOF > $USER_HOME/.config/sxhkd/sxhkdrc
# Terminal y Launcher
super + Return
    kitty
super + d
    rofi -show drun

# Gestión de Ventanas
super + {h,j,k,l}
    bspc node -f {west,south,north,east}
super + shift + {h,j,k,l}
    bspc node -s {west,south,north,east}
super + w
    bspc node -c

# Tu Smart Resize
super + alt + {h,j,k,l}
    $USER_HOME/.config/scripts/resize.sh {west,south,north,east}

# Sistema
super + alt + {q,r}
    bspc {quit,reload}
EOF

# 7. ZSH + POWERLEVEL10K + NVCHAD
echo "[*] Configurando Shell y Neovim..."
# Oh My Zsh
if [ ! -d "$USER_HOME/.oh-my-zsh" ]; then
    sudo -u $USER_NAME sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi
# P10k
sudo -u $USER_NAME git clone --depth=1 https://github.com/romkatv/powerlevel10k.git $USER_HOME/.oh-my-zsh/custom/themes/powerlevel10k
# NvChad
rm -rf $USER_HOME/.config/nvim
sudo -u $USER_NAME git clone https://github.com/NvChad/starter $USER_HOME/.config/nvim

# Config .zshrc
sed -i 's/ZSH_THEME="robbyrussell"/ZSH_THEME="powerlevel10k\/powerlevel10k"/' $USER_HOME/.zshrc
cat << EOF >> $USER_HOME/.zshrc
alias ls='lsd'
alias l='ls -l'
alias la='ls -a'
alias cat='batcat'
alias vi='nvim'
alias grep='grep --color=auto'
EOF

# 8. LIMPIEZA Y PERMISOS
echo "[*] Finalizando configuraciones y permisos..."
chown -R $USER_NAME:$USER_NAME $USER_HOME/.config
chown -R $USER_NAME:$USER_NAME $USER_HOME/.local
chown -R $USER_NAME:$USER_NAME $USER_HOME/.zshrc
chown -R $USER_NAME:$USER_NAME $USER_HOME/.oh-my-zsh

echo "--- [TRANSFORMACIÓN COMPLETADA] ---"
echo "1. Cierra sesión."
echo "2. Selecciona 'bspwm' en el gestor de login."
echo "3. Al abrir kitty, configura Powerlevel10k escribiendo: p10k configure"
