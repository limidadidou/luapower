-- lib/midi_player.lua
local M = {}

local function arquivo_existe(caminho)
    local f = io.open(caminho, "rb")
    if f then
        f:close()
        return true
    end
    return false
end

local function normalizar_win(caminho)
    return (tostring(caminho):gsub("/", "\\"))
end

local function escapar_aspas(s)
    return (normalizar_win(s):gsub('"', '\\"'))
end

-- Abre o arquivo MIDI no Windows Media Player legado (wmplayer.exe)
function M.tocar(caminho, opts)
    opts = opts or {}
    caminho = caminho or "C:\\Windows\\Media\\onestop.mid"

    if not arquivo_existe(caminho) then
        return false, "Arquivo MIDI nao encontrado: " .. tostring(caminho)
    end

    local wmplayer = "C:\\Program Files (x86)\\Windows Media Player\\wmplayer.exe"
    local caminho_seguro = escapar_aspas(caminho)
    local comando

    if opts.bloquear then
        -- Aguarda o encerramento do processo wmplayer
        comando = string.format('"%s" "%s"', wmplayer, caminho_seguro)
    else
        -- O primeiro par de aspas ("wmplayer") é o título da janela para o start
        comando = string.format('start "wmplayer" "%s" "%s"', wmplayer, caminho_seguro)
    end

    local ok, motivo, codigo = os.execute(comando)
    if not ok then
        return false, string.format("Falha ao executar wmplayer (%s, %s)", tostring(motivo), tostring(codigo))
    end

    return true
end

-- Atalho específico para onestop.mid
function M.tocar_onestop(opts)
    return M.tocar("C:\\Windows\\Media\\onestop.mid", opts)
end

return M