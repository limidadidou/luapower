-- lib/iox.lua
local M = {}

M.cores = {
    reset    = "\27[0m",
    negrito  = "\27[1m",
    vermelho = "\27[31m",
    verde    = "\27[32m",
    amarelo  = "\27[33m",
    azul     = "\27[34m",
    ciano    = "\27[36m",
}

local function pintar(texto, cor)
    if not cor or not M.cores[cor] then
        return tostring(texto)
    end
    return M.cores[cor] .. tostring(texto) .. M.cores.reset
end

local function trim(s)
    return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

-- Escrita simples (sem quebra de linha opcional)
function M.escrever(texto, opts)
    opts = opts or {}
    local saida = pintar(texto, opts.cor)
    if opts.negrito then
        saida = M.cores.negrito .. saida .. M.cores.reset
    end
    io.write(saida)
    if opts.nova_linha ~= false then
        io.write("\n")
    end
    io.flush()
end

-- Efeito de máquina de escrever
function M.digitar(texto, delay, cor)
    delay = delay or 0.03
    local usar_sleep = false
    local sleep_fn

    -- Tenta usar socket.sleep se existir; senão faz espera ocupada leve
    local ok, socket = pcall(require, "socket")
    if ok and socket and socket.sleep then
        usar_sleep = true
        sleep_fn = socket.sleep
    end

    if cor and M.cores[cor] then
        io.write(M.cores[cor])
    end

    for i = 1, #texto do
        io.write(texto:sub(i, i))
        io.flush()
        if delay > 0 then
            if usar_sleep then
                sleep_fn(delay)
            else
                local t0 = os.clock()
                while os.clock() - t0 < delay do end
            end
        end
    end

    if cor and M.cores[cor] then
        io.write(M.cores.reset)
    end
    io.write("\n")
    io.flush()
end

-- Input de texto (com valor padrão e obrigatoriedade)
function M.ler_texto(prompt, opts)
    opts = opts or {}
    while true do
        local sufixo = opts.padrao and (" [" .. opts.padrao .. "]") or ""
        io.write(pintar(prompt .. sufixo .. ": ", opts.cor or "ciano"))
        io.flush()

        local linha = io.read("*l")
        if not linha then
            return opts.padrao
        end

        if opts.aparar ~= false then
            linha = trim(linha)
        end

        if linha == "" and opts.padrao ~= nil then
            return opts.padrao
        end

        if linha ~= "" or not opts.obrigatorio then
            return linha
        end

        M.escrever("Entrada obrigatória. Tente novamente.", { cor = "vermelho" })
    end
end

-- Input numérico (inteiro ou decimal, com faixa opcional)
function M.ler_numero(prompt, opts)
    opts = opts or {}
    while true do
        local raw = M.ler_texto(prompt, {
            padrao = opts.padrao and tostring(opts.padrao) or nil,
            obrigatorio = true,
            cor = opts.cor or "ciano",
        })
        local num = tonumber(raw)

        local valido = num ~= nil
        if valido and opts.inteiro and math.type then
            valido = (math.type(num) == "integer") or (num % 1 == 0)
        end
        if valido and opts.min and num < opts.min then
            valido = false
        end
        if valido and opts.max and num > opts.max then
            valido = false
        end

        if valido then
            return num
        end

        M.escrever("Número inválido. Verifique o formato ou intervalo.", { cor = "vermelho" })
    end
end

-- Confirmação sim/não
function M.confirmar(prompt, padrao)
    local dica = padrao == true and "S/n" or (padrao == false and "s/N" or "s/n")
    while true do
        local resp = M.ler_texto(string.format("%s (%s)", prompt, dica), { cor = "amarelo" })
        resp = string.lower(resp or "")

        if resp == "" and padrao ~= nil then
            return padrao
        elseif resp == "s" or resp == "sim" or resp == "y" or resp == "yes" then
            return true
        elseif resp == "n" or resp == "nao" or resp == "não" or resp == "no" then
            return false
        end

        M.escrever("Responda com 's' ou 'n'.", { cor = "vermelho" })
    end
end

-- Menu de escolha por índice
function M.escolher(titulo, opcoes)
    assert(type(opcoes) == "table" and #opcoes > 0, "Informe ao menos uma opção")
    M.escrever(titulo, { cor = "negrito" })
    for i, op in ipairs(opcoes) do
        M.escrever(string.format("  %d) %s", i, tostring(op)), { cor = "ciano" })
    end

    local idx = M.ler_numero("Escolha uma opção", {
        inteiro = true,
        min = 1,
        max = #opcoes,
    })
    return idx, opcoes[idx]
end

return M