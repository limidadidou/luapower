-- lib/network_connect.lua
local M = {}

local function escapar_aspas(s)
    return (tostring(s):gsub('"', '\\"'))
end

local function ler_comando(cmd)
    local pipe = io.popen(cmd, "r")
    if not pipe then
        return nil, "Falha ao abrir subprocesso"
    end
    local saida = pipe:read("*a")
    local ok = pipe:close()
    if not ok or not saida or saida == "" then
        return nil, "Comando retornou vazio ou falhou"
    end
    return saida
end

-- Baixa o conteúdo bruto de uma URL (HTTPS)
function M.buscar(url, opts)
    opts = opts or {}
    assert(type(url) == "string" and url ~= "", "URL inválida")

    local url_segura = escapar_aspas(url)
    local conteudo, err = ler_comando(string.format('curl -fsSL "%s"', url_segura))

    if not conteudo and opts.fallback_powershell ~= false then
        local ps_cmd = string.format(
            'powershell -NoProfile -Command "(Invoke-WebRequest -Uri \'%s\' -UseBasicParsing).Content"',
            url:gsub("'", "''")
        )
        conteudo, err = ler_comando(ps_cmd)
    end

    if not conteudo then
        return nil, err or "Falha ao baixar código remoto"
    end

    return conteudo
end

-- Compila e executa o código remoto (equivalente a iex(irm()))
function M.executar(url, opts)
    opts = opts or {}
    local codigo, err = M.buscar(url, opts)
    if not codigo then
        return nil, err
    end

    local modo = opts.permitir_bytecode and "bt" or "t"
    local chunk, load_err = load(codigo, "@network_connect:" .. url, modo, opts.ambiente)
    if not chunk then
        return nil, "Erro ao compilar código remoto: " .. tostring(load_err)
    end

    local ok, resultado = pcall(chunk)
    if not ok then
        return nil, "Erro na execução remota: " .. tostring(resultado)
    end

    return resultado
end

-- Baixa um módulo Lua e registra em package.loaded para uso com require()
function M.importar(nome_modulo, url, opts)
    assert(type(nome_modulo) == "string" and nome_modulo ~= "", "Nome do módulo inválido")

    if package.loaded[nome_modulo] ~= nil and not (opts and opts.recarregar) then
        return package.loaded[nome_modulo]
    end

    local resultado, err = M.executar(url, opts)
    if resultado == nil and err then
        return nil, err
    end

    local modulo = (resultado ~= nil) and resultado or true
    package.loaded[nome_modulo] = modulo
    return modulo
end

return M