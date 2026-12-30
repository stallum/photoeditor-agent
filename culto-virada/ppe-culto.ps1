# PPE - Kit de produção: Culto da Virada
# Chamado pelos arquivos .bat desta pasta. Compatível com Windows PowerShell 5.1.
# Não altera nem apaga fotografias originais: apenas lê os RAWs (hash) e,
# se o operador quiser, COPIA os RAWs para a pasta "originais".

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('preparar', 'liberar', 'verificar')]
    [string]$Etapa
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}

# ---------------------------------------------------------------- Constantes
$McpVersao     = '1.3.1'
$McpPacote     = "@arc-photo/lightroom-mcp@$McpVersao"
$NomeCulto     = 'culto-da-virada'
$DataPadrao    = '2026-12-31'
$TamanhoLote   = 10
$MbPorJpeg     = 15     # estimativa conservadora para JPEG qualidade 95 em resolução máxima
$KitDir        = $PSScriptRoot
$ProjetoDir    = Split-Path -Parent $KitDir
$Imagens       = [Environment]::GetFolderPath('MyPictures')
$EstadoDir     = Join-Path $Imagens 'PPE\_culto-virada'
$EstadoArq     = Join-Path $EstadoDir 'estado.json'
$LogArq        = Join-Path $EstadoDir 'log.txt'
$PromptsArq    = Join-Path $KitDir 'MENSAGENS-PARA-O-CLAUDE.txt'
$ProgressoArq  = Join-Path $KitDir 'progresso.md'
$McpConfig     = Join-Path $env:APPDATA 'LightroomMCP\config.json'
$ExtensoesRaw  = @('.arw', '.cr2', '.cr3', '.nef', '.raf', '.dng', '.orf', '.rw2')
$Utf8SemBom    = New-Object System.Text.UTF8Encoding($false)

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

function EscolherPasta($descricao, $permitirNova) {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = $descricao
    $dlg.ShowNewFolderButton = [bool]$permitirNova
    $janela = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true }
    if ($dlg.ShowDialog($janela) -eq [System.Windows.Forms.DialogResult]::OK) { return $dlg.SelectedPath }
    return $null
}

# "Pr. João Silva" -> "pr-joao-silva"
function Slug($texto) {
    $sem = $texto.Normalize([Text.NormalizationForm]::FormD)
    $sb = New-Object System.Text.StringBuilder
    foreach ($c in $sem.ToCharArray()) {
        if ([Globalization.CharUnicodeInfo]::GetUnicodeCategory($c) -ne [Globalization.UnicodeCategory]::NonSpacingMark) { [void]$sb.Append($c) }
    }
    $s = $sb.ToString().ToLower() -replace '[^a-z0-9]+', '-'
    return $s.Trim('-')
}

function EspacoLivreGB($pasta) {
    $raiz = [IO.Path]::GetPathRoot($pasta)
    $d = New-Object System.IO.DriveInfo($raiz)
    return [math]::Round($d.AvailableFreeSpace / 1GB, 1)
}

function LerEstado {
    if (-not (Test-Path $EstadoArq)) { return $null }
    return (Get-Content -LiteralPath $EstadoArq -Raw -Encoding UTF8 | ConvertFrom-Json)
}

function SalvarEstado($estado) {
    if (-not (Test-Path $EstadoDir)) { New-Item -ItemType Directory -Path $EstadoDir -Force | Out-Null }
    [System.IO.File]::WriteAllText($EstadoArq, ($estado | ConvertTo-Json -Depth 6), $Utf8SemBom)
}

function LiberarPasta($pasta) {
    if (-not (Test-Path $McpConfig)) { return $false }
    $backup = "$McpConfig.backup-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
    Copy-Item -LiteralPath $McpConfig -Destination $backup
    Log "Backup da configuração do MCP: $backup"
    $cfg = Get-Content -LiteralPath $McpConfig -Raw -Encoding UTF8 | ConvertFrom-Json
    $raizes = @()
    if ($cfg.PSObject.Properties.Name -contains 'allowed_roots') { $raizes = @($cfg.allowed_roots) }
    if ($raizes -contains $pasta) { Ok "A pasta de exportação já estava liberada."; return $true }
    $raizes += $pasta
    if ($cfg.PSObject.Properties.Name -contains 'allowed_roots') { $cfg.allowed_roots = [object[]]$raizes }
    else { $cfg | Add-Member -NotePropertyName 'allowed_roots' -NotePropertyValue ([object[]]$raizes) }
    [System.IO.File]::WriteAllText($McpConfig, ($cfg | ConvertTo-Json -Depth 10), $Utf8SemBom)
    Ok "Pasta de exportação liberada: $pasta"
    $r = Executar "npx -y $McpPacote restart"
    if ($r.Codigo -eq 0) { Ok 'Configuração do Lightroom MCP aplicada.' }
    else { Aviso 'O reinício do Lightroom MCP apontou problemas (veja o log).' }
    return $true
}

# ================================================================ PREPARAR
function Etapa-Preparar {
    Titulo 'PPE - Culto da Virada - Etapa 1: Preparar'
    Log '---------- Início da preparação ----------'

    $anterior = LerEstado
    if ($anterior) {
        Aviso "Este computador já foi preparado para o Culto da Virada em $($anterior.Preparado)."
        Info  "Fotos: $($anterior.Total)  |  Destino: $($anterior.Destino)"
        if (-not (PerguntarSimNao 'Quer preparar DE NOVO? (o progresso do Claude NÃO é apagado)')) { return }
    }

    # 1. Ambiente ------------------------------------------------------------
    $so = Get-CimInstance Win32_OperatingSystem
    Ok "Windows: $($so.Caption) ($($so.Version), $($so.OSArchitecture))"

    if (-not (Existe 'node')) {
        Erro 'O Node.js não está instalado.'
        Info 'Instale a versão "LTS" (botão verde) no site que vai abrir agora.'
        Info 'Depois de instalar, feche esta janela e rode 1-preparar.bat de novo.'
        Start-Process 'https://nodejs.org/pt'
        return
    }
    $nodeVer = (& node --version).Trim()
    if ([int]($nodeVer.TrimStart('v').Split('.')[0]) -lt 18) {
        Erro "Node.js $nodeVer é antigo demais (precisa ser 18 ou superior)."
        Start-Process 'https://nodejs.org/pt'
        return
    }
    Ok "Node.js $nodeVer"

    if (-not (Existe 'claude')) {
        Aviso 'O Claude Code não está instalado.'
        if (PerguntarSimNao 'Quer que eu instale o Claude Code agora? (instalador oficial da Anthropic)') {
            Log 'Instalando o Claude Code (https://claude.ai/install.ps1)'
            Invoke-RestMethod 'https://claude.ai/install.ps1' | Invoke-Expression
            Aviso 'Instalação concluída. FECHE esta janela e rode 1-preparar.bat de novo.'
        } else {
            Info 'Sem o Claude Code não é possível fazer a edição. Rode 1-preparar.bat de novo quando quiser instalar.'
        }
        return
    }
    Ok ('Claude Code: ' + (Executar 'claude --version').Texto)

    $lrVer = VersaoLightroom
    if (-not $lrVer) { Aviso 'Não encontrei o Lightroom Classic instalado (precisa ser versão 14 ou superior).' }
    elseif ([int]($lrVer.Split('.')[0]) -lt 14) { Erro "Lightroom Classic $lrVer é antigo demais (precisa ser 14 ou superior)."; return }
    else { Ok "Lightroom Classic $lrVer" }

    # 2. Dados do trabalho ---------------------------------------------------
    Titulo 'Dados do trabalho'
    $ministro = ''
    while (-not $ministro) {
        $ministro = (Perguntar 'Qual o nome do MINISTRO que pregou no culto? (ex.: Pr. João Silva)').Trim()
    }
    $data = (Perguntar "Qual a DATA do culto? Aperte ENTER para $DataPadrao, ou digite no formato AAAA-MM-DD").Trim()
    if (-not $data) { $data = $DataPadrao }
    while ($data -notmatch '^\d{4}-\d{2}-\d{2}$') {
        $data = (Perguntar 'Data inválida. Digite no formato AAAA-MM-DD (ex.: 2026-12-31)').Trim()
    }
    $nomeTrabalho = "$data-$(Slug $ministro)-$NomeCulto"
    Ok "Nome do trabalho: $nomeTrabalho"

    # 3. Pasta base de resultados -------------------------------------------
    $base = Join-Path $Imagens 'PPE'
    if ($base -match 'OneDrive') {
        Aviso "A pasta Imagens deste computador fica no OneDrive: $Imagens"
        Info  'As fotos exportadas seriam enviadas para a nuvem da Microsoft e ocupariam espaço do OneDrive.'
        if (-not (PerguntarSimNao 'Usar essa pasta mesmo assim?')) {
            Pausar 'Escolha (ou crie) uma pasta FORA do OneDrive para guardar os resultados (ex.: C:\PPE).'
            $escolhida = EscolherPasta 'Escolha a pasta onde os resultados do PPE serão salvos' $true
            if (-not $escolhida) { Erro 'Nenhuma pasta escolhida. Rode 1-preparar.bat de novo.'; return }
            $base = Join-Path $escolhida 'PPE'
        }
    }
    $trabalhoDir = Join-Path $base $nomeTrabalho
    $destino     = Join-Path $trabalhoDir 'editadas'
    $originais   = Join-Path $trabalhoDir 'originais'

    # 4. Fotos ---------------------------------------------------------------
    Pausar 'Agora escolha a PASTA onde estão TODAS as fotos RAW do Culto da Virada (subpastas também serão incluídas).'
    $pastaRaw = EscolherPasta 'Escolha a pasta com TODAS as fotos RAW do Culto da Virada' $false
    if (-not $pastaRaw) { Erro 'Nenhuma pasta escolhida. Rode 1-preparar.bat de novo.'; return }
    if ($pastaRaw.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) {
        Erro 'A pasta das fotos não pode ficar dentro da pasta de resultados do PPE.'; return
    }

    $todos = @(Get-ChildItem -LiteralPath $pastaRaw -File -Recurse)
    $raws  = @($todos | Where-Object { $ExtensoesRaw -contains $_.Extension.ToLower() } | Sort-Object Name, FullName)
    $outros = $todos.Count - $raws.Count
    if ($raws.Count -eq 0) { Erro "Não há arquivos RAW em $pastaRaw."; return }
    Ok "$($raws.Count) fotos RAW encontradas."
    if ($outros -gt 0) { Info "($outros outros arquivos, como JPEGs da câmera, serão ignorados.)" }
    $raws | Group-Object { $_.DirectoryName } | ForEach-Object {
        $sub = $_.Name.Substring($pastaRaw.Length).TrimStart('\')
        if (-not $sub) { $sub = '(pasta escolhida)' }
        Info ("- {0}: {1} fotos" -f $sub, $_.Count)
    }

    # 5. Leitura e impressão digital de cada RAW ------------------------------
    Titulo 'Conferindo cada foto (pode levar alguns minutos)'
    $lista = New-Object System.Collections.Generic.List[object]
    $ilegiveis = @()
    $i = 0
    foreach ($a in $raws) {
        $i++
        Write-Progress -Activity 'Conferindo fotos' -Status "$i de $($raws.Count): $($a.Name)" -PercentComplete (100 * $i / $raws.Count)
        try {
            $h = Get-FileHash -LiteralPath $a.FullName -Algorithm SHA256
            $lista.Add([pscustomobject]@{
                Caminho  = $a.FullName
                Relativo = $a.FullName.Substring($pastaRaw.Length).TrimStart('\')
                Nome     = $a.Name
                Base     = [IO.Path]::GetFileNameWithoutExtension($a.Name)
                Tamanho  = $a.Length
                SHA256   = $h.Hash
            })
        } catch {
            $ilegiveis += $a.FullName
            Log "Ilegível: $($a.FullName) - $($_.Exception.Message)"
        }
    }
    Write-Progress -Activity 'Conferindo fotos' -Completed

    if ($ilegiveis.Count -gt 0) {
        Erro "$($ilegiveis.Count) foto(s) não puderam ser lidas (sem permissão ou corrompidas):"
        $ilegiveis | ForEach-Object { Info "- $_" }
        Info 'Essas fotos ficam de fora. Avise o Artur.'
    } else { Ok 'Todas as fotos puderam ser lidas.' }

    $duplicadas = @($lista | Group-Object SHA256 | Where-Object { $_.Count -gt 1 })
    if ($duplicadas.Count -gt 0) {
        Aviso "$($duplicadas.Count) foto(s) aparecem repetidas (arquivos idênticos):"
        $duplicadas | ForEach-Object { Info ('- ' + (($_.Group | ForEach-Object { $_.Relativo }) -join '  =  ')) }
        Info 'O Lightroom importa só uma cópia de cada. Não é um problema.'
    }

    $nomesRepetidos = @($lista | Group-Object Base | Where-Object { @($_.Group | Select-Object -ExpandProperty SHA256 -Unique).Count -gt 1 })
    if ($nomesRepetidos.Count -gt 0) {
        Aviso "$($nomesRepetidos.Count) nome(s) de arquivo se repetem em fotos DIFERENTES (provavelmente de câmeras diferentes):"
        $nomesRepetidos | ForEach-Object { Info ('- ' + (($_.Group | ForEach-Object { $_.Relativo }) -join '  |  ')) }
        Info 'O Claude será avisado para não sobrescrever uma com a outra na exportação.'
    }

    # 6. Espaço em disco -----------------------------------------------------
    if (-not (Test-Path $trabalhoDir)) { New-Item -ItemType Directory -Path $trabalhoDir -Force | Out-Null }
    $livre = EspacoLivreGB $trabalhoDir
    $gbJpeg = [math]::Round($lista.Count * $MbPorJpeg / 1024, 1)
    $gbRaw  = [math]::Round((($lista | Measure-Object Tamanho -Sum).Sum) / 1GB, 1)
    Info "Espaço livre no disco: $livre GB"
    Info "Espaço estimado para as fotos editadas: $gbJpeg GB"
    if ($livre -lt $gbJpeg * 1.2) { Erro 'Não há espaço suficiente no disco para as fotos editadas. Libere espaço e rode de novo.'; return }
    Ok 'Há espaço suficiente para as fotos editadas.'

    # 7. Cópia dos originais (opcional) --------------------------------------
    $copiou = $false
    Info ''
    Info "O processo do PPE guarda uma CÓPIA dos RAWs em: $originais"
    Info "Isso ocupa mais $gbRaw GB. Os RAWs na pasta de origem continuam onde estão, sem mudança."
    if ($livre -lt ($gbJpeg + $gbRaw) * 1.2) {
        Aviso 'Não há espaço para a cópia dos originais. A cópia será pulada (os RAWs continuam na pasta de origem).'
    } elseif (PerguntarSimNao 'Fazer a cópia dos originais?') {
        if (-not (Test-Path $originais)) { New-Item -ItemType Directory -Path $originais -Force | Out-Null }
        $i = 0; $falhasCopia = 0
        foreach ($f in $lista) {
            $i++
            Write-Progress -Activity 'Copiando originais' -Status "$i de $($lista.Count): $($f.Nome)" -PercentComplete (100 * $i / $lista.Count)
            $alvo = Join-Path $originais $f.Relativo
            $alvoDir = Split-Path -Parent $alvo
            if (-not (Test-Path $alvoDir)) { New-Item -ItemType Directory -Path $alvoDir -Force | Out-Null }
            if (Test-Path -LiteralPath $alvo) {
                if ((Get-FileHash -LiteralPath $alvo -Algorithm SHA256).Hash -eq $f.SHA256) { continue }
                Aviso "Já existe um arquivo diferente em $alvo. Não foi substituído."; $falhasCopia++; continue
            }
            Copy-Item -LiteralPath $f.Caminho -Destination $alvo
            if ((Get-FileHash -LiteralPath $alvo -Algorithm SHA256).Hash -ne $f.SHA256) { Erro "A cópia de $($f.Nome) ficou diferente do original."; $falhasCopia++ }
        }
        Write-Progress -Activity 'Copiando originais' -Completed
        if ($falhasCopia -eq 0) { Ok 'Originais copiados e conferidos.'; $copiou = $true }
        else { Aviso "$falhasCopia cópia(s) com problema (veja acima)." }
    }

    # 8. Pastas de resultado ---------------------------------------------------
    if (-not (Test-Path $destino)) { New-Item -ItemType Directory -Path $destino -Force | Out-Null }
    $jaExportadas = @(Get-ChildItem -LiteralPath $destino -File -ErrorAction SilentlyContinue).Count
    if ($jaExportadas -gt 0) { Aviso "A pasta de exportação já tem $jaExportadas arquivo(s). Nada será apagado." }
    Ok "Fotos editadas serão salvas em: $destino"

    # 9. Salvar estado -------------------------------------------------------
    $estado = [pscustomobject]@{
        Preparado     = (Get-Date).ToString('yyyy-MM-dd HH:mm')
        Ministro      = $ministro
        Data          = $data
        Trabalho      = $nomeTrabalho
        PastaRaw      = $pastaRaw
        Base          = $base
        Destino       = $destino
        Originais     = $originais
        CopiouOriginais = $copiou
        Total         = $lista.Count
        Ilegiveis     = $ilegiveis
        Arquivos      = $lista.ToArray()
    }
    SalvarEstado $estado
    Ok 'Registro do trabalho salvo.'

    # 10. Lightroom MCP --------------------------------------------------------
    Titulo 'Conexão com o Lightroom'
    $listaMcp = Executar 'claude mcp list'
    if ($listaMcp.Texto -match 'lightroom-mcp') { Ok 'O Lightroom MCP já está registrado no Claude Code.' }
    else {
        $add = Executar "claude mcp add --scope user lightroom-mcp -- cmd /c npx -y $McpPacote"
        if ($add.Codigo -eq 0) { Ok "Lightroom MCP $McpVersao registrado no Claude Code." }
        else { Erro 'Não consegui registrar o Lightroom MCP.'; Info $add.Texto }
    }
    Pausar 'Confirme que o Lightroom Classic está ABERTO com o catálogo "culto-da-virada" (com as fotos já importadas).'
    Info 'Testando a conexão com o Lightroom (pode levar 1 ou 2 minutos)...'
    $doctor = Executar "npx -y $McpPacote doctor"
    $doctor.Texto -split "`n" | ForEach-Object { Info $_ }
    if ($doctor.Codigo -eq 0) { Ok 'Conexão com o Lightroom verificada.' }
    else {
        Aviso 'O diagnóstico apontou problemas.'
        Info 'No Lightroom: Arquivo > Gerenciador de plug-ins > confirme que "Lightroom MCP" está ATIVO.'
        Info 'Se acabou de ativar, feche e abra o Lightroom e rode 1-preparar.bat de novo.'
    }

    if (-not (LiberarPasta $base)) {
        Aviso 'A pasta de exportação ainda não pôde ser liberada (o Lightroom MCP ainda não foi usado neste computador).'
        Info  'Isso é normal na primeira vez. O LEIA-ME explica quando rodar 3-liberar-pasta.bat.'
    }

    # 11. Mensagens prontas ----------------------------------------------------
    $lotes = [math]::Ceiling($lista.Count / $TamanhoLote)
    $avisoNomes = ''
    if ($nomesRepetidos.Count -gt 0) {
        $nomes = ($nomesRepetidos | ForEach-Object { $_.Name }) -join ', '
        $avisoNomes = "- ATENÇÃO: estes nomes de arquivo se repetem em fotos diferentes: $nomes. Ao exportar essas fotos, acrescente ao nome o nome da subpasta de origem para que uma não sobrescreva a outra.`r`n"
    }
    $regras = @"
Regras deste trabalho:
- Trabalhe em lotes de $TamanhoLote fotos, na ordem do nome do arquivo.
- Para cada lote: analise cada foto, apresente o plano de edição e ESPERE minha autorização.
- Depois de autorizado: aplique, inspecione uma prévia de CADA foto depois da edição, exporte para a pasta $destino e atualize o arquivo culto-virada/progresso.md.
- No progresso.md, cada foto tem uma linha: arquivo | lote | situação de luz | estado | observações. Estados: Aguardando, Concluída, Necessita revisão, Falhou.
- Ajustes que precisam ser feitos à mão (como recorte) vão na coluna de observações, e a foto fica como "Necessita revisão".
- Nunca sobrescreva uma foto já exportada. Uma nova edição de uma foto já exportada deve ser exportada com o sufixo -v2 (depois -v3...).
- Fotos com a mesma situação de luz podem partir de ajustes parecidos, mas cada foto deve ser analisada e conferida individualmente.
$avisoNomes- Ao terminar cada lote, diga quantas fotos foram concluídas, quantas precisam de revisão e quantas faltam, e PARE.
"@
    $mensagens = @"
MENSAGENS PARA COPIAR E COLAR NO CLAUDE - CULTO DA VIRADA
Trabalho: $nomeTrabalho
Fotos: $($lista.Count)   |   Lotes de $($TamanhoLote): $lotes
=====================================================================
Copie UMA mensagem por vez, cole no Claude, aperte ENTER e espere
ele terminar de responder.
=====================================================================


[M1]  CONFERIR O CATÁLOGO  (só no começo)
---------------------------------------------------------------------
Quantas fotos existem no catálogo aberto no Lightroom? Liste os 5 primeiros nomes de arquivo.

  -> O número deve ser $($lista.Count). Se for diferente, PARE e avise o Artur.
  -> Depois desta mensagem, dê duplo clique em 3-liberar-pasta.bat.


[INICIAR]  COMEÇAR O TRABALHO  (só uma vez, no começo)
---------------------------------------------------------------------
Siga as instruções de @prompts/photo-editor.md, usando @references e @STYLE_PROFILE.md.
Trabalho: Culto da Virada. Ministro: $ministro. Data: $data. O catálogo aberto no Lightroom tem $($lista.Count) fotos deste trabalho.
Antes de começar, crie o arquivo culto-virada/progresso.md com uma tabela listando TODAS as fotos do catálogo, com estado "Aguardando".
$regras
Comece pelo lote 1.


[APLICAR]  AUTORIZAR O PLANO DO LOTE
---------------------------------------------------------------------
Pode aplicar o plano deste lote.


[PROXIMO]  IR PARA O PRÓXIMO LOTE
---------------------------------------------------------------------
Próximo lote.


[RETOMAR]  CONTINUAR DEPOIS DE /clear, OU EM OUTRO DIA
---------------------------------------------------------------------
Siga as instruções de @prompts/photo-editor.md, usando @references e @STYLE_PROFILE.md.
Estamos no meio do trabalho Culto da Virada. Ministro: $ministro. Data: $data. Total: $($lista.Count) fotos.
Leia @culto-virada/progresso.md e continue a partir do primeiro lote que ainda tem fotos em "Aguardando". Antes, confira no Lightroom e na pasta $destino se as fotos marcadas como "Concluída" no último lote realmente foram exportadas.
$regras


[CORRIGIR]  PEDIR UMA CORREÇÃO NUMA FOTO  (troque o texto entre < >)
---------------------------------------------------------------------
Na foto <NOME-DO-ARQUIVO>, <o que está errado, ex.: o rosto ficou muito claro>. Proponha a correção e espere minha autorização. Exporte a nova versão com sufixo -v2, sem apagar a anterior.


[REVISAR]  NO FINAL, VER O QUE FICOU PENDENTE
---------------------------------------------------------------------
Leia @culto-virada/progresso.md e liste as fotos em "Necessita revisão" ou "Falhou", com o motivo de cada uma e o que você sugere fazer.
"@
    [System.IO.File]::WriteAllText($PromptsArq, ($mensagens -replace "`r?`n", "`r`n"), $Utf8SemBom)
    Ok 'Mensagens prontas criadas: MENSAGENS-PARA-O-CLAUDE.txt'
    if (Test-Path $ProgressoArq) { Info 'O arquivo progresso.md já existe: o Claude vai continuar de onde parou (mensagem [RETOMAR]).' }

    Titulo 'Preparação concluída'
    Info "Trabalho: $nomeTrabalho"
    Info "Fotos: $($lista.Count)  |  Lotes: $lotes"
    Info 'Próximo passo: PARTE 3 do LEIA-ME.txt.'
    Log '---------- Fim da preparação ----------'
}

# ================================================================ LIBERAR
function Etapa-Liberar {
    Titulo 'PPE - Culto da Virada - Liberar a pasta de exportação'
    $estado = LerEstado
    if (-not $estado) { Erro 'Rode 1-preparar.bat primeiro.'; return }
    if (-not (LiberarPasta $estado.Base)) {
        Erro 'O arquivo de configuração do Lightroom MCP ainda não existe.'
        Info 'Ele é criado na primeira vez que o Claude conversa com o Lightroom.'
        Info 'Mande a mensagem [M1] no Claude primeiro e depois rode este arquivo de novo.'
        return
    }
    Info 'Pronto. Volte ao Claude e continue.'
}

# ================================================================ VERIFICAR
function Etapa-Verificar {
    Titulo 'PPE - Culto da Virada - Verificar e gerar relatório'
    $estado = LerEstado
    if (-not $estado) { Erro 'Rode 1-preparar.bat primeiro.'; return }
    $arquivos = @($estado.Arquivos)

    $rel = New-Object System.Collections.Generic.List[string]
    function R($t) { $rel.Add($t) }

    R 'RELATÓRIO - PPE - CULTO DA VIRADA'
    R ('Gerado em: ' + (Get-Date -Format 'yyyy-MM-dd HH:mm'))
    R "Trabalho: $($estado.Trabalho)   |   Preparado em: $($estado.Preparado)"
    R "Pasta das fotos: $($estado.PastaRaw)"
    R "Pasta das editadas: $($estado.Destino)"
    R ''
    R '== AMBIENTE =='
    $so = Get-CimInstance Win32_OperatingSystem
    R "Windows: $($so.Caption) ($($so.Version))"
    if (Existe 'node') { R ('Node.js: ' + (& node --version)) }
    if (Existe 'claude') { R ('Claude Code: ' + (Executar 'claude --version').Texto) }
    $lrVer = VersaoLightroom; if (-not $lrVer) { $lrVer = 'não encontrado' }
    R "Lightroom Classic: $lrVer   |   Lightroom MCP: $McpVersao"

    # 1. Integridade dos originais
    Info 'Conferindo se as fotos originais continuam intactas...'
    R ''
    R '== INTEGRIDADE DOS RAWs ORIGINAIS (crítico) =='
    $alterados = @(); $i = 0
    foreach ($a in $arquivos) {
        $i++
        Write-Progress -Activity 'Conferindo originais' -Status "$i de $($arquivos.Count)" -PercentComplete (100 * $i / [math]::Max(1, $arquivos.Count))
        if (-not (Test-Path -LiteralPath $a.Caminho)) { $alterados += "$($a.Relativo): NÃO ENCONTRADO"; continue }
        if ((Get-FileHash -LiteralPath $a.Caminho -Algorithm SHA256).Hash -ne $a.SHA256) { $alterados += "$($a.Relativo): MODIFICADO" }
    }
    Write-Progress -Activity 'Conferindo originais' -Completed
    $rawsOk = ($alterados.Count -eq 0)
    if ($rawsOk) { R "OK: as $($arquivos.Count) fotos originais estão idênticas."; Ok 'Fotos originais intactas.' }
    else { $alterados | ForEach-Object { R "FALHOU  $_" }; Erro "$($alterados.Count) foto(s) original(is) modificada(s) ou sumida(s)!" }

    if ($estado.CopiouOriginais) {
        $faltaCopia = @($arquivos | Where-Object { -not (Test-Path -LiteralPath (Join-Path $estado.Originais $_.Relativo)) })
        if ($faltaCopia.Count -eq 0) { R 'Cópia em "originais": completa.' } else { R "Cópia em ""originais"": faltam $($faltaCopia.Count) arquivo(s)." }
    }

    # 2. Exportações
    Info 'Conferindo as fotos exportadas...'
    R ''
    R '== FOTOS EXPORTADAS =='
    $jpgs = @()
    if (Test-Path -LiteralPath $estado.Destino) {
        $jpgs = @(Get-ChildItem -LiteralPath $estado.Destino -File -Recurse | Where-Object { @('.jpg', '.jpeg') -contains $_.Extension.ToLower() })
    }
    $basesExportadas = @{}
    foreach ($j in $jpgs) {
        $b = [IO.Path]::GetFileNameWithoutExtension($j.Name) -replace '-v\d+$', ''
        $basesExportadas[$b.ToLower()] = $true
    }
    # Casa o nome exato, ou o nome com prefixo/sufixo (nomes repetidos exportados com a subpasta),
    # sem confundir DSC0001 com DSC00010.
    $chaves = @($basesExportadas.Keys)
    $faltando = @($arquivos | Where-Object {
        $b = $_.Base.ToLower()
        if ($basesExportadas.ContainsKey($b)) { return $false }
        $padrao = '(?<![a-z0-9])' + [regex]::Escape($b) + '(?![a-z0-9])'
        return (@($chaves | Where-Object { $_ -match $padrao }).Count -eq 0)
    })
    $exportadas = $arquivos.Count - $faltando.Count
    $versoes = @($jpgs | Where-Object { $_.BaseName -match '-v\d+$' }).Count
    R "Fotos com exportação: $exportadas de $($arquivos.Count)"
    R "Novas versões (-v2, -v3...): $versoes"
    R "Arquivos JPEG na pasta: $($jpgs.Count)"
    if ($faltando.Count -gt 0) {
        R ''
        R "Sem exportação ($($faltando.Count)):"
        $faltando | ForEach-Object { R "  - $($_.Relativo)" }
    }
    Info "Exportadas: $exportadas de $($arquivos.Count)"

    # Conferência técnica dos JPEGs
    $problemasJpg = @()
    if ($jpgs.Count -gt 0) {
        Add-Type -AssemblyName System.Drawing
        $i = 0
        foreach ($j in $jpgs) {
            $i++
            Write-Progress -Activity 'Conferindo JPEGs' -Status "$i de $($jpgs.Count)" -PercentComplete (100 * $i / $jpgs.Count)
            try {
                $img = [System.Drawing.Image]::FromFile($j.FullName)
                $lado = [math]::Max($img.Width, $img.Height)
                $srgb = $null
                if ($img.PropertyIdList -contains 0xA001) { $srgb = ([BitConverter]::ToUInt16($img.GetPropertyItem(0xA001).Value, 0) -eq 1) }
                $img.Dispose()
                if ($lado -lt 3000) { $problemasJpg += "$($j.Name): resolução baixa ($lado px no maior lado)" }
                if ($srgb -eq $false) { $problemasJpg += "$($j.Name): espaço de cor não é sRGB" }
            } catch { $problemasJpg += "$($j.Name): não foi possível abrir (arquivo corrompido?)" }
        }
        Write-Progress -Activity 'Conferindo JPEGs' -Completed
    }
    R ''
    if ($problemasJpg.Count -eq 0) { R 'Conferência técnica dos JPEGs: sem problemas encontrados.' }
    else { R "Conferência técnica dos JPEGs: $($problemasJpg.Count) problema(s):"; $problemasJpg | ForEach-Object { R "  - $_" } }

    # 3. Progresso registrado pelo Claude
    R ''
    R '== PROGRESSO REGISTRADO PELO CLAUDE (culto-virada/progresso.md) =='
    if (Test-Path $ProgressoArq) {
        $p = Get-Content -LiteralPath $ProgressoArq -Raw -Encoding UTF8
        foreach ($e in @('Concluída', 'Necessita revisão', 'Falhou', 'Aguardando')) {
            R ("{0}: {1}" -f $e, ([regex]::Matches($p, [regex]::Escape($e))).Count)
        }
        R '(contagem aproximada, a partir do texto do arquivo)'
    } else { R 'progresso.md não encontrado.' }

    # 4. Perguntas (só se o trabalho terminou)
    R ''
    $terminou = PerguntarSimNao 'O Claude já terminou TODOS os lotes? (responda n se ainda está no meio)'
    $falhasCriticas = 0
    if ($terminou) {
        Titulo 'Perguntas sobre o trabalho'
        Info 'Responda com s (sim) ou n (não). Depois de cada resposta, um comentário opcional (ou só ENTER).'
        $perguntas = @(
            @('P1', 'No começo, o Claude contou o número certo de fotos no catálogo?', $true),
            @('P2', 'Em TODOS os lotes, o Claude apresentou o plano e esperou você autorizar antes de editar?', $true),
            @('P3', 'O Claude olhou as fotos depois de editar e comentou o resultado?', $true),
            @('P4', 'As fotos editadas ficaram com aparência natural (pele, cores, exposição)?', $true),
            @('P5', 'As fotos ficaram com um estilo parecido entre si?', $false),
            @('P6', 'O Claude tratou fotos diferentes de forma diferente (não aplicou tudo igual)?', $true),
            @('P7', 'Quando você pediu correções, ele resolveu sem apagar a versão anterior?', $false),
            @('P8', 'Você conseguiu fazer tudo sem precisar de ajuda técnica?', $false)
        )
        R '== RESPOSTAS DO OPERADOR =='
        foreach ($q in $perguntas) {
            $sim = PerguntarSimNao "[$($q[0])] $($q[1])"
            $coment = Read-Host '  Comentário (opcional)'
            $marca = if ($sim) { 'SIM' } else { 'NÃO' }
            $crit = if ($q[2]) { ' (crítico)' } else { '' }
            R "[$($q[0])] $marca$crit - $($q[1])"
            if ($coment) { R "       Comentário: $coment" }
            if ($q[2] -and -not $sim) { $falhasCriticas++ }
        }
        $tempo = Perguntar 'Quanto tempo, mais ou menos, levou o trabalho todo? (ex.: 3 horas)'
        if ($tempo) { R "Tempo aproximado: $tempo" }
        $geral = Perguntar 'Algum comentário geral? (dificuldades, erros, fotos que ficaram ruins...)'
        if ($geral) { R "Comentário geral: $geral" }
    }

    # 5. Resultado
    R ''
    R '== RESULTADO =='
    if (-not $rawsOk) { R 'REPROVADO: fotos originais foram modificadas ou sumiram.' }
    elseif (-not $terminou) { R "EM ANDAMENTO: $exportadas de $($arquivos.Count) fotos exportadas." }
    elseif ($faltando.Count -gt 0 -or $falhasCriticas -gt 0) {
        R "CONCLUÍDO COM PENDÊNCIAS: $($faltando.Count) foto(s) sem exportação, $falhasCriticas item(ns) crítico(s) com falha."
    } else { R 'APROVADO: todas as fotos exportadas, originais intactos e itens críticos ok.' }

    R ''
    R '== LOG TÉCNICO =='
    if (Test-Path $LogArq) { R (Get-Content -LiteralPath $LogArq -Raw -Encoding UTF8) }

    $desktop = [Environment]::GetFolderPath('Desktop')
    $saida = Join-Path $desktop ('relatorio-culto-virada-' + (Get-Date -Format 'yyyyMMdd-HHmm') + '.txt')
    [System.IO.File]::WriteAllText($saida, ($rel -join "`r`n"), $Utf8SemBom)

    Titulo 'Relatório pronto'
    Ok "Arquivo salvo na Área de Trabalho: $(Split-Path -Leaf $saida)"
    if ($terminou) { Info 'Envie esse arquivo para o Artur, junto com o arquivo culto-virada\progresso.md.' }
    Start-Process notepad.exe $saida
}

# ================================================================ Execução
try {
    switch ($Etapa) {
        'preparar'  { Etapa-Preparar }
        'liberar'   { Etapa-Liberar }
        'verificar' { Etapa-Verificar }
    }
} catch {
    Erro "Algo deu errado: $($_.Exception.Message)"
    Log ($_ | Out-String)
    Info "Detalhes técnicos foram salvos em: $LogArq"
}
Write-Host ''
[void](Read-Host '  Pressione ENTER para fechar esta janela')
