#!/bin/bash

# Script para instalação de programas básicos no Ubuntu
# Primeira parte: Instalação e configuração do ZSH
#
# Para baixar este script do repositório usando curl, execute:
#   curl -O https://raw.githubusercontent.com/USUARIO/REPOSITORIO/main/script-install-basic.sh
#
# Ou para baixar e executar diretamente (não recomendado por segurança):
#   curl -fsSL https://raw.githubusercontent.com/USUARIO/REPOSITORIO/main/script-install-basic.sh | bash
#
# Após baixar, torne o script executável e execute:
#   chmod +x script-install-basic.sh
#   ./script-install-basic.sh

set -e  # Para o script se houver algum erro

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Função para imprimir mensagens coloridas
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Verifica se está rodando como root
if [ "$EUID" -eq 0 ]; then 
    print_error "Por favor, não execute este script como root (use sudo quando necessário)"
    exit 1
fi

print_info "Iniciando instalação do ZSH..."

# Atualiza a lista de pacotes
print_info "Atualizando lista de pacotes..."
sudo apt update

# Instala o zsh
print_info "Instalando ZSH..."
sudo apt install -y zsh

# Verifica se o zsh foi instalado corretamente
if ! command -v zsh &> /dev/null; then
    print_error "Falha na instalação do ZSH"
    exit 1
fi

print_info "ZSH instalado com sucesso!"

# Verifica a versão do zsh instalada
ZSH_VERSION=$(zsh --version)
print_info "Versão instalada: $ZSH_VERSION"

# Verifica se o zsh já é o shell padrão
CURRENT_SHELL=$(echo $SHELL)
if [ "$CURRENT_SHELL" = "/bin/zsh" ] || [ "$CURRENT_SHELL" = "/usr/bin/zsh" ]; then
    print_warning "ZSH já é o shell padrão!"
else
    print_info "Configurando ZSH como shell padrão..."
    # Altera o shell padrão para zsh
    chsh -s $(which zsh)
    print_info "ZSH configurado como shell padrão!"
    print_warning "Você precisará fazer logout e login novamente para que a mudança tenha efeito."
fi

# Instala o Oh My Zsh (framework popular para zsh)
print_info "Instalando Oh My Zsh..."
if [ ! -d "$HOME/.oh-my-zsh" ]; then
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    print_info "Oh My Zsh instalado com sucesso!"
else
    print_warning "Oh My Zsh já está instalado!"
fi

# Configura o ZSH
print_info "Configurando ZSH..."

# Cria o arquivo .zshrc se não existir
if [ ! -f "$HOME/.zshrc" ]; then
    print_info "Criando arquivo .zshrc..."
    touch "$HOME/.zshrc"
fi

# Backup do .zshrc atual
if [ -f "$HOME/.zshrc" ]; then
    cp "$HOME/.zshrc" "$HOME/.zshrc.backup.$(date +%Y%m%d_%H%M%S)"
    print_info "Backup do .zshrc criado"
fi

# Configura o tema dpoggi
print_info "Configurando tema 'dpoggi'..."
# Remove linhas comentadas e não comentadas do ZSH_THEME e substitui
sed -i '/^#\?ZSH_THEME=/d' "$HOME/.zshrc"
# Adiciona o tema após a linha do export ZSH (padrão do Oh My Zsh)
if grep -q "^export ZSH=" "$HOME/.zshrc"; then
    sed -i '/^export ZSH=/a ZSH_THEME="dpoggi"' "$HOME/.zshrc"
elif grep -q "^ZSH=" "$HOME/.zshrc"; then
    sed -i '/^ZSH=/a ZSH_THEME="dpoggi"' "$HOME/.zshrc"
else
    # Se não houver export ZSH, adiciona no início
    sed -i '1i ZSH_THEME="dpoggi"' "$HOME/.zshrc"
fi

# Configura os plugins (git)
print_info "Configurando plugins (git)..."
# Remove linhas comentadas e não comentadas dos plugins e substitui
sed -i '/^#\?plugins=(/d' "$HOME/.zshrc"
# Adiciona os plugins após o ZSH_THEME
if grep -q "^ZSH_THEME=" "$HOME/.zshrc"; then
    sed -i '/^ZSH_THEME=/a plugins=(git)' "$HOME/.zshrc"
else
    # Se não houver ZSH_THEME, adiciona após o export ZSH
    if grep -q "^export ZSH=" "$HOME/.zshrc"; then
        sed -i '/^export ZSH=/a plugins=(git)' "$HOME/.zshrc"
    else
        # Último recurso: adiciona no início
        sed -i '1i plugins=(git)' "$HOME/.zshrc"
    fi
fi

# Adiciona o alias r="source ~/.zshrc"
print_info "Adicionando alias r='source ~/.zshrc'..."
if grep -q "^alias r=" "$HOME/.zshrc"; then
    print_warning "Alias 'r' já existe, atualizando..."
    sed -i 's|^alias r=.*|alias r="source ~/.zshrc"|' "$HOME/.zshrc"
else
    # Adiciona o alias no final do arquivo
    echo "" >> "$HOME/.zshrc"
    echo "# Alias para recarregar o zshrc" >> "$HOME/.zshrc"
    echo 'alias r="source ~/.zshrc"' >> "$HOME/.zshrc"
fi

print_info "Configuração do ZSH concluída!"
print_info "Tema: dpoggi"
print_info "Plugins: git"
print_info "Alias 'r' adicionado para recarregar o .zshrc"

# Função auxiliar para adicionar PATH ao /etc/zsh/zshenv
add_to_zshenv_path() {
    local path_entry="$1"
    local comment="$2"
    local zshenv_file="/etc/zsh/zshenv"
    
    # Cria o diretório /etc/zsh se não existir
    if [ ! -d "/etc/zsh" ]; then
        sudo mkdir -p /etc/zsh
    fi
    
    # Cria o arquivo /etc/zsh/zshenv se não existir
    if [ ! -f "$zshenv_file" ]; then
        sudo touch "$zshenv_file"
        sudo chmod 644 "$zshenv_file"
    fi
    
    # Verifica se o PATH já existe no /etc/zsh/zshenv
    # Escapa caracteres especiais para busca com grep
    local escaped_entry=$(echo "$path_entry" | sed 's/[[\.*^$()+?{|]/\\&/g')
    if ! sudo grep -q "$escaped_entry" "$zshenv_file" 2>/dev/null; then
        # Usa um arquivo temporário para adicionar as linhas
        local temp_file=$(mktemp)
        # Copia o conteúdo do arquivo original para o temporário (sem sudo para garantir permissões de escrita)
        sudo cat "$zshenv_file" > "$temp_file" 2>/dev/null || touch "$temp_file"
        echo "" >> "$temp_file"
        if [ -n "$comment" ]; then
            echo "# $comment" >> "$temp_file"
        fi
        echo "export PATH=\"$path_entry\"" >> "$temp_file"
        # Copia o arquivo temporário de volta para o arquivo de sistema
        sudo cp "$temp_file" "$zshenv_file"
        sudo chmod 644 "$zshenv_file"
        rm -f "$temp_file"
        return 0
    else
        return 1
    fi
}

# Adiciona ~/.local/bin ao PATH
print_info "Configurando PATH para incluir ~/.local/bin..."
if add_to_zshenv_path "\$HOME/.local/bin:\$PATH" "Adiciona ~/.local/bin ao PATH"; then
    print_info "~/.local/bin adicionado ao PATH no /etc/zsh/zshenv"
else
    print_warning "~/.local/bin já está configurado no PATH"
fi


print_info ""
print_info "Instalação do ZSH concluída!"
print_info "Para aplicar as mudanças, execute: exec zsh"
print_info "Ou faça logout e login novamente."
print_info "Depois, você pode usar 'r' para recarregar o .zshrc"

# Instalação do Neovim
print_info ""
print_info "Iniciando instalação do Neovim..."

# Verifica se o Neovim já está instalado e a versão
NEED_INSTALL=true
if command -v nvim &> /dev/null; then
    NVIM_VERSION_FULL=$(nvim --version | head -n 1)
    # Extrai versão numérica (ex: "0.9.0" de "NVIM v0.9.0")
    NVIM_VERSION=$(nvim --version | head -n 1 | sed -n 's/.*v\([0-9]\+\.[0-9]\+\.[0-9]\+\).*/\1/p' || echo "0.0.0")
    print_info "Neovim já está instalado: $NVIM_VERSION_FULL"
    print_info "Versão detectada: $NVIM_VERSION"
    
    # Compara versão (verifica se é menor que 0.8.0)
    # Extrai números da versão
    VERSION_MAJOR=$(echo "$NVIM_VERSION" | cut -d. -f1)
    VERSION_MINOR=$(echo "$NVIM_VERSION" | cut -d. -f2)
    
    # Verifica se a versão é menor que 0.8.0
    NEED_UPGRADE=false
    if [ -z "$VERSION_MAJOR" ] || [ -z "$VERSION_MINOR" ]; then
        NEED_UPGRADE=true
    elif [ "$VERSION_MAJOR" -lt 0 ] 2>/dev/null; then
        NEED_UPGRADE=true
    elif [ "$VERSION_MAJOR" -eq 0 ] && [ "$VERSION_MINOR" -lt 8 ] 2>/dev/null; then
        NEED_UPGRADE=true
    fi
    
    if [ "$NEED_UPGRADE" = true ]; then
        print_warning "Versão do Neovim ($NVIM_VERSION) é inferior a 0.8.0"
        print_info "Desinstalando versão antiga..."
        
        # Remove instalação via apt se existir
        sudo apt remove -y neovim 2>/dev/null || true
        sudo apt purge -y neovim 2>/dev/null || true
        
        # Remove instalação em /opt se existir
        sudo rm -rf /opt/nvim-linux-x86_64 2>/dev/null || true
        
        # Remove do PATH do /etc/zsh/zshenv se existir
        sudo sed -i '/nvim-linux-x86_64\/bin/d' /etc/zsh/zshenv 2>/dev/null || true
        
        print_info "Versão antiga removida"
        NEED_INSTALL=true
    else
        print_info "Versão do Neovim ($NVIM_VERSION) é 0.8.0 ou superior"
        print_info "Pulando instalação do Neovim..."
        NEED_INSTALL=false
    fi
fi

if [ "$NEED_INSTALL" = true ]; then
    print_info "Instalando Neovim (versão mais recente via binário pré-compilado)..."
    
    # Instala curl se não estiver instalado
    if ! command -v curl &> /dev/null; then
        sudo apt install -y curl
    fi
    
    # Cria diretório temporário
    TEMP_DIR=$(mktemp -d)
    
    # Baixa o binário pré-compilado do Neovim
    NVIM_TAR="nvim-linux-x86_64.tar.gz"
    NVIM_TAR_PATH="$TEMP_DIR/$NVIM_TAR"
    print_info "Baixando Neovim..."
    if curl -L -o "$NVIM_TAR_PATH" "https://github.com/neovim/neovim/releases/latest/download/${NVIM_TAR}" 2>/dev/null; then
        # Remove instalação anterior se existir
        print_info "Removendo instalação anterior do Neovim (se existir)..."
        sudo rm -rf /opt/nvim-linux-x86_64
        
        # Extrai o Neovim para /opt
        print_info "Extraindo Neovim para /opt..."
        if sudo tar -C /opt -xzf "$NVIM_TAR_PATH"; then
            NVIM_BIN_PATH="/opt/nvim-linux-x86_64/bin"
            
            # Verifica se o binário foi extraído corretamente
            if [ -f "${NVIM_BIN_PATH}/nvim" ]; then
                # Adiciona ao PATH no /etc/zsh/zshenv se não existir
                if add_to_zshenv_path "\$PATH:/opt/nvim-linux-x86_64/bin" "Neovim binário pré-compilado"; then
                    print_info "Caminho do Neovim adicionado ao /etc/zsh/zshenv: ${NVIM_BIN_PATH}"
                else
                    print_warning "Caminho do Neovim já existe no PATH"
                fi
                
                
                # Verifica se o Neovim foi instalado corretamente
                if command -v nvim &> /dev/null; then
                    NVIM_VERSION=$(nvim --version | head -n 1)
                    print_info "Neovim instalado com sucesso!"
                    print_info "Versão instalada: $NVIM_VERSION"
                    print_info "Localização: ${NVIM_BIN_PATH}/nvim"
                else
                    print_warning "Neovim não encontrado no PATH da sessão atual"
                    print_info "O PATH foi adicionado ao /etc/zsh/zshenv e estará disponível após recarregar o shell"
                    print_info "Execute: source /etc/zsh/zshenv ou reinicie o terminal"
                fi
            else
                print_error "Falha: Binário do Neovim não encontrado em ${NVIM_BIN_PATH}/nvim"
                exit 1
            fi
        else
            print_error "Falha ao extrair o Neovim"
            exit 1
        fi
    else
        print_error "Falha ao baixar o Neovim"
        exit 1
    fi
    
    # Limpa diretório temporário
    rm -rf "$TEMP_DIR"
fi

# Instalação do nvims (configuração pré-fabricada do Neovim)
print_info ""
print_info "Iniciando instalação do nvims..."

# Verifica se curl está instalado (necessário para baixar o script)
if ! command -v curl &> /dev/null; then
    print_info "Instalando curl..."
    sudo apt install -y curl
fi

# Instala o nvims usando o script oficial
print_info "Instalando nvims usando script oficial..."
if /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Traap/nvims/master/install.sh)"; then
    print_info "nvims instalado com sucesso!"
    
    # Adiciona configuração do nvims ao .zshrc
    print_info "Configurando nvims no .zshrc..."
    if ! grep -q "nvim_appnames" "$HOME/.zshrc" 2>/dev/null; then
        echo "" >> "$HOME/.zshrc"
        echo "# Configuração do nvims" >> "$HOME/.zshrc"
        echo 'if [[ -f "$HOME/.config/nvims/nvim_appnames" ]]; then' >> "$HOME/.zshrc"
        echo '	source "$HOME/.config/nvims/nvim_appnames"' >> "$HOME/.zshrc"
        echo 'fi' >> "$HOME/.zshrc"
        print_info "Configuração do nvims adicionada ao .zshrc"
    else
        print_warning "Configuração do nvims já existe no .zshrc"
    fi
    
    print_info "Execute 'nvim' para iniciar o Neovim com a configuração do nvims"
    print_info "Na primeira execução, o Neovim pode instalar plugins automaticamente"
else
    print_error "Falha na instalação do nvims"
    print_info "Verifique sua conexão com a internet e tente novamente"
fi

# Instalação das Nerd Fonts
print_info ""
print_info "Iniciando instalação das Nerd Fonts..."

# Instala dependências necessárias
print_info "Instalando dependências (fontconfig, unzip, coreutils)..."
sudo apt install -y fontconfig unzip coreutils

# Cria diretório para fontes do usuário
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"

# Lista de fontes Nerd Fonts populares para instalar
NERD_FONTS=(
    "VictorMono"
    "FiraCode"
)

print_info "Instalando fontes Nerd Fonts..."
for font in "${NERD_FONTS[@]}"; do
    print_info "Instalando $font Nerd Font..."
    
    # URL do GitHub para baixar a fonte
    FONT_URL="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${font}.zip"
    
    # Cria diretório temporário
    TEMP_DIR=$(mktemp -d)
    
    # Baixa a fonte com timeout
    print_info "Baixando $font Nerd Font (isso pode levar alguns minutos)..."
    # Usa curl com timeout para evitar travamentos
    CURL_OUTPUT=$(curl -L --connect-timeout 10 --max-time 600 --silent --show-error --fail -o "$TEMP_DIR/${font}.zip" "$FONT_URL" 2>&1)
    CURL_EXIT_CODE=$?
    
    if [ $CURL_EXIT_CODE -eq 0 ]; then
        # Verifica se o arquivo foi baixado corretamente
        if [ -f "$TEMP_DIR/${font}.zip" ] && [ -s "$TEMP_DIR/${font}.zip" ]; then
            print_info "Extraindo $font Nerd Font (isso pode levar alguns minutos)..."
            # Extrai a fonte com flags para evitar prompts
            # -o: sobrescreve sem perguntar
            # -q: modo quiet (sem output detalhado)
            # Usa timeout para evitar travamentos infinitos (5 minutos)
            if command -v timeout > /dev/null 2>&1; then
                timeout 300 unzip -o -q "$TEMP_DIR/${font}.zip" -d "$FONT_DIR" > /dev/null 2>&1
                UNZIP_EXIT=$?
            else
                # Fallback se timeout não estiver disponível
                unzip -o -q "$TEMP_DIR/${font}.zip" -d "$FONT_DIR" > /dev/null 2>&1
                UNZIP_EXIT=$?
            fi
            
            if [ $UNZIP_EXIT -eq 0 ]; then
                print_info "$font Nerd Font instalada com sucesso!"
            elif [ $UNZIP_EXIT -eq 124 ]; then
                print_warning "Timeout ao extrair $font Nerd Font (pode ter extraído parcialmente)"
            else
                print_warning "Falha ao extrair $font Nerd Font (código de saída: $UNZIP_EXIT)"
            fi
        else
            print_warning "Arquivo baixado está vazio ou corrompido para $font Nerd Font"
        fi
    else
        print_warning "Falha ao baixar $font Nerd Font (timeout ou erro de conexão)"
        if [ -n "$CURL_OUTPUT" ]; then
            print_info "Detalhes: $CURL_OUTPUT"
        fi
    fi
    
    # Limpa diretório temporário
    rm -rf "$TEMP_DIR"
done

# Atualiza o cache de fontes
print_info "Atualizando cache de fontes..."
fc-cache -fv "$FONT_DIR" > /dev/null 2>&1

print_info "Nerd Fonts instaladas com sucesso!"
print_info "Fontes instaladas em: $FONT_DIR"
print_info "Reinicie seu terminal ou aplicativos para usar as novas fontes."

# Instalação do fzf (fuzzy finder)
print_info ""
print_info "Iniciando instalação do fzf..."

if command -v fzf &> /dev/null; then
    FZF_VERSION=$(fzf --version | head -n 1)
    print_warning "fzf já está instalado: $FZF_VERSION"
else
    print_info "Instalando fzf via apt..."
    sudo apt install -y fzf
    
    # Verifica se o fzf foi instalado corretamente
    if ! command -v fzf &> /dev/null; then
        print_error "Falha na instalação do fzf"
        exit 1
    fi
    
    FZF_VERSION=$(fzf --version | head -n 1)
    print_info "fzf instalado com sucesso!"
    print_info "Versão instalada: $FZF_VERSION"
fi

# Configuração do fzf para integração com o shell
print_info "Configurando integração do fzf com o shell..."

# Adiciona configurações do fzf ao .zshrc se não existirem
if ! grep -q "# Configurações do fzf" "$HOME/.zshrc" 2>/dev/null; then
    echo "" >> "$HOME/.zshrc"
    echo "# Configurações do fzf" >> "$HOME/.zshrc"
    echo "# Configurações de cores e tema" >> "$HOME/.zshrc"
    echo 'export FZF_DEFAULT_OPTS="--height 40% --layout=reverse --border --preview '\''echo {}'\'' --preview-window=right:60%:wrap"' >> "$HOME/.zshrc"
    echo 'export FZF_CTRL_T_OPTS="--preview '\''if [ -f {} ]; then if command -v bat &> /dev/null; then bat --color=always --style=header,grid --line-range :300 {}; else head -n 50 {}; fi; elif [ -d {} ]; then ls -lah {} | head -n 20; fi'\'' --preview-window=right:60%:wrap"' >> "$HOME/.zshrc"
    echo 'export FZF_CTRL_R_OPTS="--preview '\''echo {}\\\\n\\\\n'\'' --preview-window=down:3:wrap"' >> "$HOME/.zshrc"
    echo "" >> "$HOME/.zshrc"
    
    # Integração com git
    echo "# Integração do fzf com git" >> "$HOME/.zshrc"
    echo 'alias gco="git checkout \$(git branch -a | fzf | tr -d '\'' *'\'')"' >> "$HOME/.zshrc"
    echo 'alias gcf="git checkout \$(git branch -a | fzf | sed '\''s#remotes/[^/]*/##'\'' | tr -d '\'' *'\'')"' >> "$HOME/.zshrc"
    echo 'alias glog="git log --oneline --graph --decorate --all | fzf"' >> "$HOME/.zshrc"
    echo "" >> "$HOME/.zshrc"
    
    # Aliases úteis do fzf
    echo "# Aliases úteis do fzf" >> "$HOME/.zshrc"
    echo 'alias ff="fzf"' >> "$HOME/.zshrc"
    echo 'alias fcd="cd \$(find . -type d 2>/dev/null | fzf)"' >> "$HOME/.zshrc"
    echo 'alias fvim="vim \$(fzf)"' >> "$HOME/.zshrc"
    echo 'alias fnvim="nvim \$(fzf)"' >> "$HOME/.zshrc"
    echo 'alias fkill="kill -9 \$(ps aux | fzf | awk '\''{print \$2}'\'')"' >> "$HOME/.zshrc"
    echo "" >> "$HOME/.zshrc"
    
    # Função para buscar arquivos com preview
    echo "# Função para buscar arquivos com preview" >> "$HOME/.zshrc"
    echo 'fzf-file-widget-with-preview() {' >> "$HOME/.zshrc"
    echo '  local file' >> "$HOME/.zshrc"
    echo '  file=$(fzf-tmux --preview '\''if [ -f {} ]; then if command -v bat &> /dev/null; then bat --color=always --style=header,grid --line-range :300 {}; else head -n 50 {}; fi; elif [ -d {} ]; then ls -lah {} | head -n 20; fi'\'' --preview-window=right:60%:wrap)' >> "$HOME/.zshrc"
    echo '  if [ -n "$file" ]; then' >> "$HOME/.zshrc"
    echo '    LBUFFER="${LBUFFER}$file "' >> "$HOME/.zshrc"
    echo '  fi' >> "$HOME/.zshrc"
    echo '}' >> "$HOME/.zshrc"
    echo 'zle -N fzf-file-widget-with-preview' >> "$HOME/.zshrc"
    echo 'bindkey '\''^T'\'' fzf-file-widget-with-preview' >> "$HOME/.zshrc"
    echo "" >> "$HOME/.zshrc"
    
    # Configuração de histórico melhorado
    echo "# Configuração de histórico melhorado com fzf" >> "$HOME/.zshrc"
    echo 'export FZF_CTRL_R_OPTS="--preview '\''echo {}\\\\n\\\\n'\'' --preview-window=down:3:wrap --bind '\''ctrl-y:execute-silent(echo -n {2..} | xclip -selection clipboard)+abort'\'' --bind '\''ctrl-k:kill-line'\''"' >> "$HOME/.zshrc"
    echo "" >> "$HOME/.zshrc"
    
    print_info "Configurações do fzf adicionadas ao .zshrc"
    print_info "Atalhos disponíveis:"
    print_info "  Ctrl+R - Buscar no histórico de comandos"
    print_info "  Ctrl+T - Buscar arquivos"
    print_info "  Alt+C  - Navegar para diretório"
    print_info "Aliases disponíveis:"
    print_info "  gco    - Checkout de branch Git"
    print_info "  fcd    - Navegar para diretório"
    print_info "  fvim   - Abrir arquivo no vim"
    print_info "  fnvim  - Abrir arquivo no neovim"
    print_info "  fkill  - Matar processo"
else
    print_warning "Configurações do fzf já existem no .zshrc"
fi

# Instalação do zoxide (cd inteligente)
print_info ""
print_info "Iniciando instalação do zoxide..."

if command -v zoxide &> /dev/null; then
    ZOXIDE_VERSION=$(zoxide --version)
    print_warning "zoxide já está instalado: $ZOXIDE_VERSION"
else
    print_info "Instalando zoxide..."
    
    # Instala curl se não estiver instalado
    if ! command -v curl &> /dev/null; then
        sudo apt install -y curl
    fi
    
    # Baixa e instala o zoxide usando o script oficial
    print_info "Executando script oficial de instalação do zoxide..."
    if curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh; then
        # Adiciona diretórios comuns ao PATH se necessário
        if [ -f "$HOME/.local/bin/zoxide" ]; then
            export PATH="$HOME/.local/bin:$PATH"
            # Adiciona ao /etc/zsh/zshenv se não existir
            if ! add_to_zshenv_path "\$HOME/.local/bin:\$PATH" "Adiciona ~/.local/bin ao PATH"; then
                print_info "~/.local/bin já está no PATH"
            fi
        elif [ -f "$HOME/.cargo/bin/zoxide" ]; then
            export PATH="$HOME/.cargo/bin:$PATH"
            # Adiciona ao /etc/zsh/zshenv se não existir
            if ! add_to_zshenv_path "\$HOME/.cargo/bin:\$PATH" "Adiciona ~/.cargo/bin ao PATH"; then
                print_info "~/.cargo/bin já está no PATH"
            fi
        fi
        
        # Verifica se o zoxide foi instalado
        if command -v zoxide &> /dev/null || [ -f "$HOME/.local/bin/zoxide" ] || [ -f "$HOME/.cargo/bin/zoxide" ]; then
            print_info "zoxide instalado com sucesso!"
            
            # Adiciona inicialização do zoxide ao .zshrc se não existir
            if ! grep -q "eval \"\$(zoxide init" "$HOME/.zshrc" 2>/dev/null; then
                echo "" >> "$HOME/.zshrc"
                echo "# Inicialização do zoxide" >> "$HOME/.zshrc"
                echo 'eval "$(zoxide init zsh)"' >> "$HOME/.zshrc"
                print_info "Configuração do zoxide adicionada ao .zshrc"
            fi
        else
            print_warning "zoxide pode precisar ser adicionado ao PATH manualmente"
        fi
    else
        print_error "Falha na instalação do zoxide"
        print_info "Verifique sua conexão com a internet e tente novamente"
    fi
fi

# Instalação do lazygit (interface TUI para Git)
print_info ""
print_info "Iniciando instalação do lazygit..."

if command -v lazygit &> /dev/null; then
    LAZYGIT_VERSION=$(lazygit --version 2>/dev/null || echo "instalado")
    print_warning "lazygit já está instalado: $LAZYGIT_VERSION"
else
    print_info "Instalando lazygit..."
    
    # Instala curl se não estiver instalado
    if ! command -v curl &> /dev/null; then
        sudo apt install -y curl
    fi
    
    # Detecta a arquitetura do sistema
    ARCH=$(uname -m)
    case $ARCH in
        x86_64)
            LAZYGIT_ARCH="x86_64"
            ;;
        aarch64|arm64)
            LAZYGIT_ARCH="arm64"
            ;;
        *)
            print_error "Arquitetura não suportada: $ARCH"
            print_info "Tentando instalar via apt como fallback..."
            sudo apt install -y lazygit
            if command -v lazygit &> /dev/null; then
                LAZYGIT_VERSION=$(lazygit --version 2>/dev/null || echo "instalado")
                print_info "lazygit instalado via apt: $LAZYGIT_VERSION"
            else
                print_error "Falha na instalação do lazygit"
                exit 1
            fi
            ARCH=""
            ;;
    esac
    
    if [ -n "$LAZYGIT_ARCH" ]; then
        # Cria diretório temporário
        TEMP_DIR=$(mktemp -d)
        
        # Obtém a versão mais recente do lazygit
        print_info "Obtendo versão mais recente do lazygit..."
        LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": *"v\K[^"]*')
        
        if [ -z "$LAZYGIT_VERSION" ]; then
            print_error "Falha ao obter versão do lazygit"
            print_info "Tentando instalar via apt como fallback..."
            sudo apt install -y lazygit
            if command -v lazygit &> /dev/null; then
                LAZYGIT_VERSION=$(lazygit --version 2>/dev/null || echo "instalado")
                print_info "lazygit instalado via apt: $LAZYGIT_VERSION"
            else
                print_error "Falha na instalação do lazygit"
                exit 1
            fi
        else
            # Baixa o lazygit
            LAZYGIT_TAR="$TEMP_DIR/lazygit.tar.gz"
            print_info "Baixando lazygit v${LAZYGIT_VERSION}..."
            if curl -Lo "$LAZYGIT_TAR" "https://github.com/jesseduffield/lazygit/releases/download/v${LAZYGIT_VERSION}/lazygit_${LAZYGIT_VERSION}_Linux_${LAZYGIT_ARCH}.tar.gz" 2>/dev/null; then
                # Extrai apenas o binário lazygit
                print_info "Extraindo lazygit..."
                tar xf "$LAZYGIT_TAR" -C "$TEMP_DIR" lazygit
                
                # Instala o lazygit em /usr/local/bin/
                if [ -f "$TEMP_DIR/lazygit" ]; then
                    sudo install "$TEMP_DIR/lazygit" -D -t /usr/local/bin/
                    
                    # Verifica se o lazygit foi instalado corretamente
                    if command -v lazygit &> /dev/null; then
                        LAZYGIT_VERSION_INSTALLED=$(lazygit --version 2>/dev/null || echo "v${LAZYGIT_VERSION}")
                        print_info "lazygit instalado com sucesso!"
                        print_info "Versão instalada: $LAZYGIT_VERSION_INSTALLED"
                        print_info "Localização: /usr/local/bin/lazygit"
                        print_info "Execute 'lazygit' para usar a interface TUI do Git"
                    else
                        print_error "Falha: lazygit não encontrado após instalação"
                        exit 1
                    fi
                else
                    print_error "Falha: binário lazygit não encontrado após extração"
                    exit 1
                fi
            else
                print_error "Falha ao baixar lazygit"
                print_info "Tentando instalar via apt como fallback..."
                sudo apt install -y lazygit
                if command -v lazygit &> /dev/null; then
                    LAZYGIT_VERSION=$(lazygit --version 2>/dev/null || echo "instalado")
                    print_info "lazygit instalado via apt: $LAZYGIT_VERSION"
                else
                    print_error "Falha na instalação do lazygit"
                    exit 1
                fi
            fi
        fi
        
        # Limpa diretório temporário
        rm -rf "$TEMP_DIR"
    fi
fi

# Instalação e configuração do SSH
print_info ""
print_info "Iniciando instalação e configuração do SSH..."

# Verifica se o SSH já está instalado
if command -v ssh &> /dev/null && systemctl is-active --quiet ssh 2>/dev/null || systemctl is-active --quiet sshd 2>/dev/null; then
    print_warning "SSH já está instalado e rodando!"
    SSH_STATUS=$(systemctl is-active ssh 2>/dev/null || systemctl is-active sshd 2>/dev/null || echo "desconhecido")
    print_info "Status do serviço SSH: $SSH_STATUS"
else
    print_info "Instalando OpenSSH Server..."
    sudo apt install -y openssh-server
    
    # Verifica se o serviço foi instalado corretamente
    if systemctl list-unit-files | grep -q "ssh.service\|sshd.service"; then
        print_info "OpenSSH Server instalado com sucesso!"
        
        # Habilita o serviço SSH para iniciar automaticamente no boot
        print_info "Habilitando serviço SSH para iniciar no boot..."
        sudo systemctl enable ssh 2>/dev/null || sudo systemctl enable sshd 2>/dev/null
        
        # Inicia o serviço SSH
        print_info "Iniciando serviço SSH..."
        sudo systemctl start ssh 2>/dev/null || sudo systemctl start sshd 2>/dev/null
        
        # Verifica o status do serviço
        if systemctl is-active --quiet ssh 2>/dev/null || systemctl is-active --quiet sshd 2>/dev/null; then
            print_info "Serviço SSH iniciado e habilitado com sucesso!"
            
            # Mostra informações do SSH
            SSH_PORT=$(sudo grep -E "^Port|^#Port" /etc/ssh/sshd_config 2>/dev/null | grep -v "^#" | awk '{print $2}' | head -n 1 || echo "22")
            if [ "$SSH_PORT" = "" ]; then
                SSH_PORT="22"
            fi
            
            # Obtém o IP da máquina
            IP_ADDRESS=$(hostname -I | awk '{print $1}' 2>/dev/null || ip addr show | grep "inet " | grep -v "127.0.0.1" | head -n 1 | awk '{print $2}' | cut -d/ -f1)
            
            print_info "SSH está rodando na porta: $SSH_PORT"
            if [ -n "$IP_ADDRESS" ]; then
                print_info "IP da máquina: $IP_ADDRESS"
                print_info "Você pode conectar usando: ssh $USER@$IP_ADDRESS"
            fi
        else
            print_error "Falha ao iniciar o serviço SSH"
            print_info "Verifique o status com: sudo systemctl status ssh"
        fi
    else
        print_error "Falha na instalação do OpenSSH Server"
    fi
fi

# Verifica se o firewall precisa ser configurado
if command -v ufw &> /dev/null; then
    print_info ""
    print_info "Verificando configuração do firewall (UFW)..."
    if sudo ufw status | grep -q "Status: active"; then
        if ! sudo ufw status | grep -q "22/tcp"; then
            print_warning "Firewall está ativo, mas a porta SSH (22) pode não estar aberta"
            print_info "Para abrir a porta SSH, execute: sudo ufw allow 22/tcp"
        else
            print_info "Porta SSH (22) já está aberta no firewall"
        fi
    else
        print_info "Firewall (UFW) não está ativo"
    fi
fi

# Instalação e configuração do tmux
print_info ""
print_info "Iniciando instalação e configuração do tmux..."

# Verifica se o tmux já está instalado
if command -v tmux &> /dev/null; then
    TMUX_VERSION=$(tmux -V)
    print_warning "tmux já está instalado: $TMUX_VERSION"
else
    print_info "Instalando tmux..."
    sudo apt install -y tmux
    
    # Verifica se o tmux foi instalado corretamente
    if ! command -v tmux &> /dev/null; then
        print_error "Falha na instalação do tmux"
        exit 1
    fi
    
    TMUX_VERSION=$(tmux -V)
    print_info "tmux instalado com sucesso!"
    print_info "Versão instalada: $TMUX_VERSION"
fi

# Instala o TPM (Tmux Plugin Manager)
print_info "Instalando Tmux Plugin Manager (TPM)..."
TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ ! -d "$TPM_DIR" ]; then
    mkdir -p "$TPM_DIR"
    git clone https://github.com/tmux-plugins/tpm "$TPM_DIR" > /dev/null 2>&1
    print_info "TPM instalado com sucesso!"
else
    print_warning "TPM já está instalado, atualizando..."
    cd "$TPM_DIR" && git pull > /dev/null 2>&1 && cd - > /dev/null
    print_info "TPM atualizado!"
fi

# Cria backup do .tmux.conf se existir
if [ -f "$HOME/.tmux.conf" ]; then
    print_info "Fazendo backup do .tmux.conf existente..."
    cp "$HOME/.tmux.conf" "$HOME/.tmux.conf.backup.$(date +%Y%m%d_%H%M%S)"
fi

# Cria o arquivo .tmux.conf com as configurações
print_info "Criando arquivo de configuração .tmux.conf..."
cat > "$HOME/.tmux.conf" << 'TMUX_CONFIG_EOF'
# reload config
bind r source-file ~/.tmux.conf \; display-message "Config reloaded..."

# dreamsofcode-io configuration
set -g mouse on

# Vim style pane selection
bind h select-pane -L
bind j select-pane -D 
bind k select-pane -U
bind l select-pane -R

# Start windows and panes at 1, not 0
set -g base-index 1
set -g pane-base-index 1
set-window-option -g pane-base-index 1
set-option -g renumber-windows on

# Use Alt-arrow keys without prefix key to switch panes
bind -n M-Left select-pane -L
bind -n M-Right select-pane -R
bind -n M-Up select-pane -U
bind -n M-Down select-pane -D

# Shift arrow to switch windows
bind -n S-Left  previous-window
bind -n S-Right next-window

# Shift Alt vim keys to switch windows
bind -n M-H previous-window
bind -n M-L next-window

set -g @plugin 'christoomey/vim-tmux-navigator'

# set vi-mode
set-window-option -g mode-keys vi
# keybindings
bind-key -T copy-mode-vi v send-keys -X begin-selection
bind-key -T copy-mode-vi C-v send-keys -X rectangle-toggle
bind-key -T copy-mode-vi y send-keys -X copy-selection-and-cancel

bind '"' split-window -v -c "#{pane_current_path}"
bind % split-window -h -c "#{pane_current_path}"
bind - split-window -v -c "#{pane_current_path}"
bind _ split-window -v -c "#{pane_current_path}"
bind | split-window -h -c "#{pane_current_path}"
bind '\' split-window -h -c "#{pane_current_path}"



# omerxx configuration

set-option -g default-terminal 'screen-254color'
set-option -g terminal-overrides ',xterm-256color:RGB'


set -g prefix ^A
set -g detach-on-destroy off     # don't exit from tmux when closing a session
set -g escape-time 0             # zero-out escape time delay
set -g history-limit 1000000     # increase history size (from 2,000)
set -g set-clipboard on          # use system clipboard
set -g status-position top       # macOS / darwin style
set -g default-terminal "${TERM}"
setw -g mode-keys vi
set -g pane-active-border-style 'fg=magenta,bg=default'
set -g pane-border-style 'fg=brightblack,bg=default'

set -g @fzf-url-fzf-options '-p 60%,30% --prompt="  " --border-label=" Open URL "'
set -g @fzf-url-history-limit '2000'

# Prefix + I - para instalar novos plugins
# Prefix + U - para atualizar os plugins instalados
set -g @plugin 'tmux-plugins/tpm'
set -g @plugin 'tmux-plugins/tmux-sensible'
set -g @plugin 'tmux-plugins/tmux-yank'
set -g @plugin 'sainnhe/tmux-fzf'
set -g @plugin 'wfxr/tmux-fzf-url'
set -g @plugin 'omerxx/tmux-sessionx'
set -g @plugin 'catppuccin/tmux#v2.1.3' # See https://github.com/catppuccin/tmux/tags for additional tags
set -g @sessionx-bind 'o'
set -g @sessionx-x-path '~/dotfiles'
set -g @sessionx-window-height '85%'
set -g @sessionx-window-width '75%'
set -g @sessionx-zoxide-mode 'on'
set -g @sessionx-filter-current 'false'
set -g @sessionx-preview-enabled 'true'


set -g @catppuccin_flavor 'latte' # or latte, frappe, macchiato, mocha
#Make the status line pretty and add some modules
set -g @catppuccin_window_status_style "rounded"
set -g @catppuccin_window_default_fill "number"
set -g @catppuccin_window_default_text "#W"
set -g @catppuccin_window_text "#W"
set -g @catppuccin_window_current_fill "number"
set -g @catppuccin_window_current_text "#W#{?window_zoomed_flag,(),}"
set -g status-right-length 100
set -g status-left-length 100
set -g status-left ""
set -g status-right "#{E:@catppuccin_status_application}"
set -agF status-right "#{E:@catppuccin_status_cpu}"
set -ag status-right "#{E:@catppuccin_status_session}"
set -ag status-right "#{E:@catppuccin_status_uptime}"
#set -agF status-right "#{E:@catppuccin_status_battery}"

# Initialize TMUX plugin manager (keep this line at the very bottom of tmux.conf)
run '~/.tmux/plugins/tpm/tpm'
TMUX_CONFIG_EOF

print_info "Arquivo .tmux.conf criado com sucesso!"
print_info ""
print_info "Configurações do tmux:"
print_info "  Prefix key: Ctrl+A (em vez do padrão Ctrl+B)"
print_info "  Mouse: habilitado"
print_info "  Navegação vim: h/j/k/l para mover entre panes"
print_info "  Alt+setas: navegar entre panes sem prefix"
print_info "  Shift+setas: navegar entre janelas"
print_info ""
print_info "Para instalar os plugins, execute tmux e pressione: Prefix + I"
print_info "Para atualizar os plugins, execute tmux e pressione: Prefix + U"

print_info ""
print_info "Instalação concluída!"

