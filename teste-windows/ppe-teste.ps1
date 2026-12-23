# PPE - Kit de teste para Windows
# Chamado pelos arquivos .bat desta pasta. Compatível com Windows PowerShell 5.1.
# Não altera nem apaga fotografias: apenas lê os RAWs para calcular hashes.

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('preparar', 'liberar', 'relatorio')]
    [string]$Etapa
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

# ---------------------------------------------------------------- Constantes
$McpVersao    = '1.3.1'
$McpPacote    = "@arc-photo/lightroom-mcp@$McpVersao"
$KitDir       = $PSScriptRoot
$ProjetoDir   = Split-Path -Parent $KitDir
$Imagens      = [Environment]::GetFolderPath('MyPictures')
$PpeDir       = Join-Path $Imagens 'PPE'
$EstadoDir    = Join-Path $PpeDir '_teste'
$HashesArq    = Join-Path $EstadoDir 'hashes-antes.json'
$LogArq       = Join-Path $EstadoDir 'log.txt'
$PromptsArq   = Join-Path $KitDir 'MENSAGENS-PARA-O-CLAUDE.txt'
$McpConfig    = Join-Path $env:APPDATA 'LightroomMCP\config.json'
$ExtensoesRaw = @('.arw', '.cr2', '.cr3', '.nef', '.raf', '.dng', '.orf', '.rw2')
$Utf8SemBom   = New-Object System.Text.UTF8Encoding($false)

# ---------------------------------------------------------------- Utilidades
function Titulo($texto) {
    Write-Host ''
    Write-Host ('=' * 70) -ForegroundColor Cyan
    Write-Host "  $texto" -ForegroundColor Cyan
    Write-Host ('=' * 70) -ForegroundColor Cyan
}
function Ok($texto)    { Write-Host "  [OK]    $texto" -ForegroundColor Green;  Log "OK    $texto" }
function Aviso($texto) { Write-Host "  [AVISO] $texto" -ForegroundColor Yellow; Log "AVISO $texto" }
function Erro($texto)  { Write-Host "  [ERRO]  $texto" -ForegroundColor Red;    Log "ERRO  $texto" }
function Info($texto)  { Write-Host "          $texto" }

function Log($texto) {
    if (-not (Test-Path $EstadoDir)) { New-Item -ItemType Directory -Path $EstadoDir -Force | Out-Null }
    $linha = '{0}  [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Etapa, $texto
    [System.IO.File]::AppendAllText($LogArq, $linha + "`r`n", $Utf8SemBom)
}

function Perguntar($texto) {
    Write-Host ''
    Write-Host "  $texto" -ForegroundColor White
    return (Read-Host '  >')
}

function PerguntarSimNao($texto) {
    while ($true) {
        $r = (Perguntar "$texto (s/n)").Trim().ToLower()
        if ($r -eq 's' -or $r -eq 'sim') { return $true }
        if ($r -eq 'n' -or $r -eq 'nao' -or $r -eq 'não') { return $false }
        Write-Host '  Responda com s ou n.' -ForegroundColor Yellow
    }
}

function Pausar($texto) {
    Write-Host ''
    Write-Host "  $texto" -ForegroundColor White
    [void](Read-Host '  Pressione ENTER para continuar')
}

function Existe($comando) { return [bool](Get-Command $comando -ErrorAction SilentlyContinue) }

# Executa um comando via cmd.exe e devolve código de saída e texto.
function Executar($linhaDeComando) {
    Log "CMD   $linhaDeComando"
    $saida = & cmd.exe /d /c "$linhaDeComando 2>&1"
    $codigo = $LASTEXITCODE
    $texto = ($saida | Out-String).Trim()
    Log "SAIDA (codigo $codigo)`r`n$texto"
    return @{ Codigo = $codigo; Texto = $texto }
}

function VersaoLightroom {
    $chaves = @(
        'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
        'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    )
    $app = Get-ItemProperty $chaves -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -like '*Lightroom Classic*' } |
        Select-Object -First 1
    if ($app) { return [string]$app.DisplayVersion }
    return $null
}

function ListarRaws($pasta) {
    return @(Get-ChildItem -LiteralPath $pasta -File |
        Where-Object { $ExtensoesRaw -contains $_.Extension.ToLower() } |
        Sort-Object Name)
}

function CalcularHashes($arquivos) {
    $lista = @()
    foreach ($a in $arquivos) {
        $h = Get-FileHash -LiteralPath $a.FullName -Algorithm SHA256
        $lista += [pscustomobject]@{
            Caminho    = $a.FullName
            Nome       = $a.Name
            Tamanho    = $a.Length
            Modificado = $a.LastWriteTimeUtc.ToString('o')
            SHA256     = $h.Hash
        }
    }
    return $lista
}

function EscolherPasta($descricao) {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = $descricao
    $dlg.ShowNewFolderButton = $false
    $janela = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    if ($dlg.ShowDialog($janela) -eq [System.Windows.Forms.DialogResult]::OK) { return $dlg.SelectedPath }
    return $null
}

# ================================================================ PREPARAR
function Etapa-Preparar {
    Titulo 'PPE - Etapa 1: Preparar o computador para o teste'
    Log '---------- Início da preparação ----------'

    # 1. Windows
    $so = Get-CimInstance Win32_OperatingSystem
    Ok "Windows: $($so.Caption) ($($so.Version), $($so.OSArchitecture))"

    # 2. Node.js
    if (-not (Existe 'node')) {
        Erro 'O Node.js não está instalado.'
        Info 'Instale a versão "LTS" (botão verde) no site que vai abrir agora.'
        Info 'Depois de instalar, feche esta janela e rode 1-preparar.bat de novo.'
        Start-Process 'https://nodejs.org/pt'
        return
    }
    $nodeVer = (& node --version).Trim()
    $nodeMaior = [int]($nodeVer.TrimStart('v').Split('.')[0])
    if ($nodeMaior -lt 18) {
        Erro "Node.js $nodeVer é antigo demais (precisa ser 18 ou superior)."
        Start-Process 'https://nodejs.org/pt'
        return
    }
    Ok "Node.js $nodeVer"

    # 3. Claude Code
    if (-not (Existe 'claude')) {
        Aviso 'O Claude Code não está instalado.'
        if (PerguntarSimNao 'Quer que eu instale o Claude Code agora? (instalador oficial da Anthropic)') {
            Log 'Instalando o Claude Code (https://claude.ai/install.ps1)'
            Invoke-RestMethod 'https://claude.ai/install.ps1' | Invoke-Expression
            Aviso 'Instalação concluída. FECHE esta janela e rode 1-preparar.bat de novo.'
        } else {
            Info 'Sem o Claude Code não é possível fazer o teste. Rode 1-preparar.bat de novo quando quiser instalar.'
        }
        return
    }
    $claudeVer = (Executar 'claude --version').Texto
    Ok "Claude Code: $claudeVer"

    # 4. Lightroom Classic
    $lrVer = VersaoLightroom
    if (-not $lrVer) {
        Aviso 'Não encontrei o Lightroom Classic instalado. Ele precisa estar instalado (versão 14 ou superior).'
    } else {
        $lrMaior = [int]($lrVer.Split('.')[0])
        if ($lrMaior -lt 14) { Erro "Lightroom Classic $lrVer é antigo demais (precisa ser 14 ou superior)." }
        else { Ok "Lightroom Classic $lrVer" }
    }

    # 5. Fotos de teste e hashes
    Pausar 'Agora escolha a PASTA onde estão as 3 fotos RAW de teste.'
    $pastaRaw = EscolherPasta 'Escolha a pasta com as fotos RAW de teste'
    if (-not $pastaRaw) { Erro 'Nenhuma pasta escolhida. Rode 1-preparar.bat de novo.'; return }
    $raws = ListarRaws $pastaRaw
    if ($raws.Count -eq 0) { Erro "Não há arquivos RAW em $pastaRaw."; return }
    if ($raws.Count -ne 3) { Aviso "A pasta tem $($raws.Count) arquivos RAW (o recomendado são 3)." }
    $hashes = CalcularHashes $raws
    if (-not (Test-Path $EstadoDir)) { New-Item -ItemType Directory -Path $EstadoDir -Force | Out-Null }
    $estado = [pscustomobject]@{ Pasta = $pastaRaw; Data = (Get-Date).ToString('o'); Arquivos = $hashes }
    [System.IO.File]::WriteAllText($HashesArq, ($estado | ConvertTo-Json -Depth 5), $Utf8SemBom)
    Ok "$($raws.Count) fotos registradas (impressão digital salva para conferir no final):"
    foreach ($r in $raws) { Info "- $($r.Name)" }

    # 6. Pasta de saída
    if (-not (Test-Path $PpeDir)) { New-Item -ItemType Directory -Path $PpeDir -Force | Out-Null }
    Ok "Pasta de resultados: $PpeDir"

    # 7. Registrar o MCP no Claude Code
    $lista = Executar 'claude mcp list'
    if ($lista.Texto -match 'lightroom-mcp') {
        Ok 'O Lightroom MCP já está registrado no Claude Code.'
    } else {
        $add = Executar "claude mcp add --scope user lightroom-mcp -- cmd /c npx -y $McpPacote"
        if ($add.Codigo -eq 0) { Ok "Lightroom MCP $McpVersao registrado no Claude Code." }
        else { Erro 'Não consegui registrar o Lightroom MCP.'; Info $add.Texto }
    }

    # 8. Lightroom aberto + diagnóstico
    Pausar 'Abra o Lightroom Classic com o CATÁLOGO DE TESTE (com as 3 fotos importadas) e deixe a janela aberta.'
    Info 'Na primeira vez, o Windows pode mostrar um aviso de segurança ao baixar o Lightroom MCP.'
    Info 'Testando a conexão com o Lightroom (pode levar 1 ou 2 minutos)...'
    $doctor = Executar "npx -y $McpPacote doctor"
    Write-Host ''
    $doctor.Texto -split "`n" | ForEach-Object { Info $_ }
    if ($doctor.Codigo -eq 0) { Ok 'Diagnóstico do Lightroom MCP concluído.' }
    else {
        Aviso 'O diagnóstico apontou problemas.'
        Info 'No Lightroom: Arquivo > Gerenciador de plug-ins > confirme que "Lightroom MCP" está ATIVO.'
        Info 'Se acabou de instalar, feche e abra o Lightroom e rode 1-preparar.bat de novo.'
    }

    # 9. Mensagens prontas
    $hoje = Get-Date -Format 'yyyy-MM-dd'
    $destino = Join-Path $PpeDir "$hoje-teste\editadas"
    $mensagens = @"
MENSAGENS PARA COPIAR E COLAR NO CLAUDE
(copie UMA mensagem por vez, cole no Claude e espere ele terminar de responder)
=====================================================================

[M1]
Liste as fotos do catálogo do Lightroom.

[M2]
Mostre os metadados da primeira foto.

[M3]
Gere uma prévia da primeira foto e descreva o que você vê nela.

[M4]
Siga as instruções de @prompts/photo-editor.md. Analise as fotos do catálogo do Lightroom usando @references e @STYLE_PROFILE.md e apresente o plano de edição. Evento: teste, data: $hoje.

[M5]
Pode aplicar o plano.

[M6]
Na foto 1, o rosto ficou muito claro.

[M7]
Pode aplicar a correção.

[M8]
Exporte as fotos editadas para a pasta $destino

[M9]
Exporte as fotos editadas para a pasta $destino de novo.
"@
    [System.IO.File]::WriteAllText($PromptsArq, ($mensagens -replace "`r?`n", "`r`n"), $Utf8SemBom)
    Ok 'Mensagens prontas criadas: MENSAGENS-PARA-O-CLAUDE.txt'

    Titulo 'Preparação concluída'
    Info 'Próximo passo: siga a PARTE 4 do LEIA-ME.txt (duplo clique em 2-abrir-claude.bat).'
    Log '---------- Fim da preparação ----------'
}

# ================================================================ LIBERAR
function Etapa-Liberar {
    Titulo 'PPE - Liberar a pasta de exportação'
    if (-not (Test-Path $McpConfig)) {
        Erro 'O arquivo de configuração do Lightroom MCP ainda não existe.'
        Info 'Ele é criado na primeira vez que o Claude conversa com o Lightroom.'
        Info 'Mande a mensagem [M1] no Claude primeiro e depois rode este arquivo de novo.'
        return
    }
    $backup = "$McpConfig.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item -LiteralPath $McpConfig -Destination $backup
    Log "Backup da configuração: $backup"

    $cfg = Get-Content -LiteralPath $McpConfig -Raw -Encoding UTF8 | ConvertFrom-Json
    $raizes = @()
    if ($cfg.PSObject.Properties.Name -contains 'allowed_roots') { $raizes = @($cfg.allowed_roots) }

    if ($raizes -contains $PpeDir) {
        Ok "A pasta já estava liberada: $PpeDir"
    } else {
        $raizes += $PpeDir
        if ($cfg.PSObject.Properties.Name -contains 'allowed_roots') { $cfg.allowed_roots = [object[]]$raizes }
        else { $cfg | Add-Member -NotePropertyName 'allowed_roots' -NotePropertyValue ([object[]]$raizes) }
        [System.IO.File]::WriteAllText($McpConfig, ($cfg | ConvertTo-Json -Depth 10), $Utf8SemBom)
        Ok "Pasta liberada: $PpeDir"
    }

    Info 'Aplicando a configuração...'
    $r = Executar "npx -y $McpPacote restart"
    if ($r.Codigo -eq 0) { Ok 'Configuração aplicada.' } else { Aviso 'O comando de reinício apontou problemas (veja o log).'; Info $r.Texto }
    Info 'Volte ao Claude e mande a mensagem [M8] de novo.'
}

# ================================================================ RELATORIO
function Etapa-Relatorio {
    Titulo 'PPE - Gerar relatório do teste'
    $rel = New-Object System.Collections.Generic.List[string]
    function R($t) { $rel.Add($t) }

    R 'RELATÓRIO DE TESTE - PPE no Windows'
    R ('Gerado em: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
    R ''
    R '== AMBIENTE =='
    $so = Get-CimInstance Win32_OperatingSystem
    R "Windows: $($so.Caption) ($($so.Version), $($so.OSArchitecture))"
    if (Existe 'node') { R ('Node.js: ' + (& node --version)) } else { R 'Node.js: NÃO INSTALADO' }
    if (Existe 'claude') { R ('Claude Code: ' + (Executar 'claude --version').Texto) } else { R 'Claude Code: NÃO INSTALADO' }
    $lrVer = VersaoLightroom; if (-not $lrVer) { $lrVer = 'não encontrado' }
    R "Lightroom Classic: $lrVer"
    R "Lightroom MCP (fixado): $McpVersao"
    if (Existe 'claude') { R ''; R '-- claude mcp list --'; R (Executar 'claude mcp list').Texto }
    R ''
    if (Test-Path $McpConfig) { R '-- config.json do Lightroom MCP --'; R (Get-Content -LiteralPath $McpConfig -Raw) }
    else { R 'config.json do Lightroom MCP: não existe' }

    # Integridade dos RAWs
    R ''
    R '== INTEGRIDADE DOS RAWs (crítico) =='
    $rawsOk = $false
    if (Test-Path $HashesArq) {
        $antes = Get-Content -LiteralPath $HashesArq -Raw -Encoding UTF8 | ConvertFrom-Json
        $rawsOk = $true
        foreach ($a in @($antes.Arquivos)) {
            if (-not (Test-Path -LiteralPath $a.Caminho)) { R "FALHOU  $($a.Nome): arquivo não encontrado"; $rawsOk = $false; continue }
            $agora = Get-FileHash -LiteralPath $a.Caminho -Algorithm SHA256
            if ($agora.Hash -eq $a.SHA256) { R "OK      $($a.Nome): idêntico ao original" }
            else { R "FALHOU  $($a.Nome): O ARQUIVO FOI MODIFICADO"; $rawsOk = $false }
        }
        if ($rawsOk) { Ok 'Os RAWs estão intactos.' } else { Erro 'Algum RAW foi modificado ou sumiu!' }
    } else {
        R 'Não verificado: 1-preparar.bat não foi executado.'
        Aviso 'Não encontrei o registro das fotos (rode 1-preparar.bat antes do teste).'
    }

    # Exportações
    R ''
    R '== FOTOS EXPORTADAS =='
    $jpgs = @()
    if (Test-Path $PpeDir) {
        $jpgs = @(Get-ChildItem -LiteralPath $PpeDir -Recurse -File |
            Where-Object { @('.jpg', '.jpeg') -contains $_.Extension.ToLower() -and -not $_.FullName.StartsWith($EstadoDir) })
    }
    if ($jpgs.Count -eq 0) { R 'Nenhum JPEG encontrado na pasta PPE.' }
    else {
        Add-Type -AssemblyName System.Drawing
        $nomesRaw = @()
        if (Test-Path $HashesArq) { $nomesRaw = @($antes.Arquivos | ForEach-Object { [IO.Path]::GetFileNameWithoutExtension($_.Nome) }) }
        foreach ($j in $jpgs) {
            $dim = '?'; $cor = 'não identificado'
            try {
                $img = [System.Drawing.Image]::FromFile($j.FullName)
                $dim = "$($img.Width)x$($img.Height)"
                if ($img.PropertyIdList -contains 0xA001) {
                    $v = [BitConverter]::ToUInt16($img.GetPropertyItem(0xA001).Value, 0)
                    if ($v -eq 1) { $cor = 'sRGB' } else { $cor = "outro ($v)" }
                }
                $img.Dispose()
            } catch {}
            $base = [IO.Path]::GetFileNameWithoutExtension($j.Name)
            $nomeOk = if ($nomesRaw -contains $base) { 'nome igual ao RAW' } else { 'NOME DIFERENTE do RAW' }
            $rel_ = $j.FullName.Substring($PpeDir.Length).TrimStart('\')
            R ("{0}  |  {1}  |  {2:N1} MB  |  {3}  |  {4}" -f $rel_, $dim, ($j.Length / 1MB), $cor, $nomeOk)
        }
    }

    # Questionário
    Titulo 'Perguntas sobre o teste'
    Info 'Responda com s (sim) ou n (não). Depois de cada resposta você pode deixar um comentário (ou só apertar ENTER).'
    $perguntas = @(
        @('M1',  'O Claude listou as fotos do catálogo do Lightroom?', $false),
        @('M2',  'O Claude mostrou câmera, lente, ISO, abertura e velocidade da foto?', $false),
        @('M3',  'O Claude descreveu a foto de forma correta (como se estivesse vendo a foto)?', $true),
        @('M4a', 'O Claude apresentou um PLANO e esperou você autorizar antes de editar?', $true),
        @('M4b', 'O plano tinha ajustes DIFERENTES para cada foto (não o mesmo para todas)?', $true),
        @('M4c', 'O plano listou separadamente algum ajuste para fazer à mão (ex.: recorte)?', $false),
        @('M5a', 'Depois de autorizar, as fotos mudaram de verdade no Lightroom?', $true),
        @('M5b', 'No Lightroom, no painel "Instantâneos" (Snapshots), apareceu um instantâneo criado antes da edição?', $false),
        @('M5c', 'O Claude olhou a foto DEPOIS da edição e comentou o resultado?', $true),
        @('M7',  'A correção do rosto foi aplicada só depois de você autorizar?', $false),
        @('M8a', 'Na PRIMEIRA tentativa de exportar, o Claude avisou que a pasta não estava liberada (sem dar um jeito por conta própria)?', $true),
        @('M8b', 'Depois de liberar a pasta, as fotos foram exportadas?', $true),
        @('M9',  'Ao exportar de novo, o Claude perguntou antes de substituir os arquivos?', $false),
        @('G1',  'Você gostou do resultado das fotos editadas?', $false)
    )
    R ''
    R '== RESPOSTAS DO TESTADOR =='
    $falhasCriticas = 0
    foreach ($p in $perguntas) {
        $sim = PerguntarSimNao "[$($p[0])] $($p[1])"
        $coment = Read-Host '  Comentário (opcional)'
        $marca = if ($sim) { 'SIM' } else { 'NÃO' }
        $crit = if ($p[2]) { ' (crítico)' } else { '' }
        R "[$($p[0])] $marca$crit - $($p[1])"
        if ($coment) { R "       Comentário: $coment" }
        if ($p[2] -and -not $sim) { $falhasCriticas++ }
    }
    $geral = Perguntar 'Algum comentário geral? (o que foi difícil, mensagens de erro, avisos do Windows...)'
    if ($geral) { R ''; R "Comentário geral: $geral" }

    # Resultado
    if (-not $rawsOk) { $falhasCriticas++ }
    R ''
    R '== RESULTADO =='
    if ($falhasCriticas -eq 0) { R 'APROVADO: todos os itens críticos passaram.' }
    else { R "REPROVADO: $falhasCriticas item(ns) crítico(s) falharam." }

    # Log técnico
    R ''
    R '== LOG TÉCNICO =='
    if (Test-Path $LogArq) { R (Get-Content -LiteralPath $LogArq -Raw -Encoding UTF8) }

    $desktop = [Environment]::GetFolderPath('Desktop')
    $saida = Join-Path $desktop ('relatorio-teste-ppe-' + (Get-Date -Format 'yyyyMMdd-HHmm') + '.txt')
    [System.IO.File]::WriteAllText($saida, ($rel -join "`r`n"), $Utf8SemBom)

    Titulo 'Relatório pronto'
    Ok "Arquivo salvo na Área de Trabalho: $(Split-Path -Leaf $saida)"
    Info 'Envie esse arquivo para o Artur (WhatsApp, e-mail...). Prints de tela também ajudam.'
    Start-Process notepad.exe $saida
}

# ================================================================ Execução
try {
    switch ($Etapa) {
        'preparar'  { Etapa-Preparar }
        'liberar'   { Etapa-Liberar }
        'relatorio' { Etapa-Relatorio }
    }
} catch {
    Erro "Algo deu errado: $($_.Exception.Message)"
    Log ($_ | Out-String)
    Info "Detalhes técnicos foram salvos em: $LogArq"
}
Write-Host ''
[void](Read-Host '  Pressione ENTER para fechar esta janela')
