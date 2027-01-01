#Requires -Version 5.1
param(
    [string]$Carpeta,
    [switch]$Profundo,
    [switch]$SinInternet,
    [switch]$Megabase,
    [string]$Exportar,
    [string]$Firmas,
    [switch]$NoPause
)

$script:SupportsVT = $false
$script:CompactConsole = $true
try { $script:SupportsVT = [bool]($Host.UI.SupportsVirtualTerminal) } catch {}
try {
    if ($Host.UI.RawUI.WindowSize.Width -lt 120) {
        $size = $Host.UI.RawUI.WindowSize
        $size.Width = 120
        $Host.UI.RawUI.WindowSize = $size
    }
}
catch {}

$script:Art = @(
    '..............c.....................................................................................................',
    '......ccc....cr.....................................cccccccc........................................cc..............',
    '...cccrrrrcccr...................................cccrrrrrrr........................................crr..............',
    '.ccr...rrr..r...................................crr..rr.............................................r...............',
    '.rr....rrr......................................rr...rr.............................................................',
    'cr.....rr.....c..c....ccc......c......c........cr...crr........c.....c..c....c.....c...c......c...........cc.....cc.',
    'rrr....rr...ccrrcr..ccrrrr...ccrr...ccrr.......rr...rr.......ccrr..ccrrcrr.ccrr..ccr.ccrr...ccrr..ccc....crr....crrr',
    'rrr....rr..crrrrrr.cr..rr...cr.rr..cr.rr.......rrr..rr.....ccr.rrrcrrrrrr.rr.rr.crrrrrrr...cr.rrrcrrr..ccrrrr..cr.r.',
    'rr....crr....rr...rrr..rr..cr..r...rr.rr.......rrr.crrrcc..rr..rrr..rr...rr..rr..rrrr.rr...rr...r.rr...rr..r..cr....',
    '......rr....crr...rr...rr..rr.....cr.rr............rrrrr..cr...rrr.crr...rr.cr...rrr..rr...rrr....rr..crr.....rrr...',
    '......rr....rr....rr..crr..rr.....rrrr.............rr.....rr...rr..rr....rrrr....rr..cr....rrrr...rr..rr.......rrr..',
    '......rr....rr...crr..rr..crr.....rrr..............rr....crr...rr..rr...crrr.....rr..rr.....rrr..crr..rr........rrr.',
    '.....cr.....rr...rrr.crr.crrr...ccrr...cc..........rr....rrr..crr..rr...rrr...c..rr..rr.ccc..rr..rr..crr...ccc...rr.',
    '....crr..c.crr...rrrrrrrrrrrr.ccr.rrr.cr..........crr....rrr..rr..crr...rrr.ccr.cr...rrrrrr..rr..rrrcrrrr.crrr..cr..',
    '..ccrrrrcr.rr....rrrr.rrr.rrrrrr..rrrrr...........rr......rrrcr...rr.....rrrrr..rr...rrr.rrrcr...rrr..rrrrr.rrrcr...',
    '...........r......r...r....rrr.....rr............cr.......rrr.....r.......rr....r....r....rr.....rr....rr....rrr....',
    '..............................................cccr..................................................................',
    '.............................................crrr...................................................................'
)

function Show-Banner {
    try { Clear-Host } catch {}
    $e = [char]27; $up = [string][char]0x2580; $down = [string][char]0x2584
    $rgb = @{ r = '35;75;180'; c = '140;205;255' }
    $art = $script:Art
    $ancho = 0
    try { $ancho = $Host.UI.RawUI.WindowSize.Width } catch {}
    if (-not $script:SupportsVT -or $ancho -le $art[0].Length + 2) {
        Write-Host "`n  TRACE FORENSICS" -ForegroundColor Blue
    }
    else {
        Write-Host ''
        for ($y = 0; $y -lt $art.Count; $y += 2) {
            $line = '  '
            for ($x = 0; $x -lt $art[0].Length; $x++) {
                $t = [string]$art[$y][$x]; $b = [string]$art[$y + 1][$x]
                if ($t -eq '.' -and $b -eq '.') { $line += ' ' }
                elseif ($t -eq '.') { $line += "$e[38;2;$($rgb[$b])m$down$e[0m" }
                elseif ($b -eq '.') { $line += "$e[38;2;$($rgb[$t])m$up$e[0m" }
                elseif ($t -eq $b) { $line += "$e[38;2;$($rgb[$t])m$([char]0x2588)$e[0m" }
                else { $line += "$e[38;2;$($rgb[$t]);48;2;$($rgb[$b])m$up$e[0m" }
            }
            Write-Host $line
        }
    }
    Write-Host 'Made by @308' -ForegroundColor Cyan
}
function Show-Header([string]$Num, [string]$Titulo, [string]$Sub = '') {
    $l = [string][char]0x2500
    Write-Host ''
    Write-Host "  $([char]0x250C)$l " -NoNewline -ForegroundColor DarkBlue
    Write-Host "$Num  $Titulo " -NoNewline -ForegroundColor Cyan
    Write-Host ($l * [Math]::Max(1, 66 - $Titulo.Length)) -ForegroundColor DarkBlue
    if ($Sub) { Write-Bar $Sub 'Gray' }
}
function Write-Bar([string]$Texto, [string]$Color = 'Gray', [switch]$Always) {
    if ($script:CompactConsole -and -not $Always) { return }
    Write-Host "  $([char]0x2502) " -NoNewline -ForegroundColor DarkBlue
    Write-Host $Texto -ForegroundColor $Color
}
function Write-Field([string]$Label, $Valor, [string]$Color = 'White', [string]$Detail = '') {
    if ($script:CompactConsole) { return }
    $valueColor = switch ($Color.ToLowerInvariant()) {
        'ok' { 'Green' } 'green' { 'Green' }
        'warn' { 'Yellow' } 'yellow' { 'Yellow' }
        'bad' { 'Red' } 'red' { 'Red' }
        'info' { 'Cyan' } 'cyan' { 'Cyan' }
        default { 'White' }
    }
    Write-Host "  $([char]0x2502) " -NoNewline -ForegroundColor DarkBlue
    Write-Host "$([char]0x25A0) " -NoNewline -ForegroundColor $valueColor
    Write-Host ('{0,-22} = ' -f $Label) -NoNewline -ForegroundColor White
    Write-Host ('{0,-14}' -f $Valor) -NoNewline -ForegroundColor $valueColor
    if ($Detail) { Write-Host $Detail -ForegroundColor Gray } else { Write-Host '' }
}

$script:Hallazgos = New-Object System.Collections.Generic.List[object]
$script:Omitido = New-Object System.Collections.Generic.List[string]
$script:WindowsClientEvidence = New-Object System.Collections.Generic.List[object]
$script:Omitido.Add('Not reviewed in this build: USN Journal, BAM, UserAssist, Amcache, Recycle Bin $I metadata, Defender logs, forensic-service/time-change tampering, DcomLaunch traces, autoclicker profiles, and full launcher versions/libraries/config trees beyond artifacts directly referenced by JVM or Prefetch.')
$script:Omitido.Add('Manual mapping, kernel-level or external cheats, erased traces, and classes no longer present in readable process memory may not be detected.')
$script:InjectionEvidenceByPid = @{}
$script:MemoryBytesByPid = @{}
$script:ParentProcessInfo = New-Object System.Collections.Generic.List[object]
function Get-HallazgoSection([string]$Categoria) {
    switch ($Categoria) {
        { $_ -in 'JVM', 'LOG' } { return 'Minecraft' }
        { $_ -in 'MODULOS_MULTIPLES_AMARILLO', 'CIFRADO', 'REVISAR', 'SOSPECHOSO', 'HASH_VERIFICADO_MODRINTH' } { return 'Mods' }
        { $_ -in 'PROCESO', 'ACCESO_A_JAVAW', 'CARGADO_EN_JAVAW' } { return 'Processes' }
        { $_ -in 'EN_MEMORIA', 'INYECCION', 'CORRELACION_ARCHIVO' } { return 'Memory' }
        { $_ -in 'ARCHIVO', 'ADS', 'PREFETCH_JAVA' } { return 'Files' }
        default { return 'Other Indicators' }
    }
}
function Get-FindingDisplayName([string]$Objeto) {
    if ([string]::IsNullOrWhiteSpace($Objeto)) { return 'Elemento sin nombre disponible' }
    $pathValue = ''
    if ($Objeto -match '(?i)^-javaagent:(.+)$') {
        $pathValue = ($Matches[1] -split '=', 2)[0]
    }
    elseif ($Objeto -match '^(?:[A-Za-z]:[\\/]|\\\\)') {
        $pathValue = ($Objeto -split '\s+\|\s+', 2)[0]
    }
    if ($pathValue) {
        $parts = @($pathValue -split '[\\/]')
        for ($i = $parts.Count - 1; $i -ge 0; $i--) {
            if ($parts[$i]) { return $parts[$i] }
        }
    }
    $Objeto
}
function Get-FindingBadge([string]$Nivel, [string]$Categoria = '') {
    if ($Nivel -eq 'ROJO') { return '[RED]' }
    if ($Nivel -eq 'AMARILLO') { return '[YELLOW]' }
    if ($Categoria -eq 'HASH_VERIFICADO_MODRINTH') { return '[GREEN]' }
    '[INFO]'
}
function Get-UIEvidenceWeight([object]$Card) {
    if ($Card.Level -eq 'ROJO') { return 1000 }
    $weight = 0
    foreach ($finding in @($Card.Findings)) {
        switch ([string]$finding.Categoria) {
            'INYECCION' { $weight = [Math]::Max($weight, 950) }
            'EN_MEMORIA' { $weight = [Math]::Max($weight, 900) }
            'CARGADO_EN_JAVAW' { $weight = [Math]::Max($weight, 850) }
            'ACCESO_A_JAVAW' { $weight = [Math]::Max($weight, 700) }
        }
        if ([string]$finding.Motivo -match '(?i)nombre de cliente reconocido|firma especifica|cliente conocido') {
            $weight = [Math]::Max($weight, 800)
        }
    }
    if ($Card.Record -and @($Card.Record.ModulosCheat).Count) { $weight = [Math]::Max($weight, 800) }
    if (@($Card.Code | Where-Object { $_.Tipo -in 'CHEATCLIENT', 'CHEATMODULE' }).Count) {
        $weight = [Math]::Max($weight, 800)
    }
    $weight
}
function Get-ClientKey([string]$Client) {
    $key = ($Client.ToLowerInvariant() -replace '[^a-z0-9]', '')
    if ($key.EndsWith('client')) { $key = $key.Substring(0, $key.Length - 6) }
    $key
}
function Get-UIFindingDescription([string]$Categoria, [string]$Nivel) {
    if ($Nivel -eq 'ROJO') { return 'Existing high-confidence detection criteria were met. Review the corroborating evidence.' }
    switch ($Categoria) {
        'JVM' { return 'A Java startup argument or classpath reference needs context; it does not prove that code ran.' }
        'EN_MEMORIA' { return 'A known client or module string was found in readable Java memory; this alone does not prove active code.' }
        'INYECCION' { return 'Memory inspection found an indicator that needs review; it is not proof by itself.' }
        'CARGADO_EN_JAVAW' { return 'A module was present in javaw; its origin and context need review.' }
        'ACCESO_A_JAVAW' { return 'A process had access to javaw; this can have legitimate uses.' }
        'PROCESO' { return 'A process related to javaw was observed; review its name and origin.' }
        'PREFETCH_JAVA' { return 'A historical Java file reference was found; it is not tied to this game session.' }
        'LOG' { return 'A game log mentions this Mod ID; it does not identify an exact file or hash.' }
        'ARCHIVO' { return 'A file characteristic needs context; it does not establish malicious behavior.' }
        'ADS' { return 'An alternate data stream was found; review its details and source.' }
        'CIFRADO' { return 'Opaque or high-entropy content needs review; it is not proof of a cheat.' }
        'MODULOS_MULTIPLES_AMARILLO' { return 'Several game-function names were found; review their context before drawing conclusions.' }
        default { return 'An indicator needs manual review; it is not proof by itself.' }
    }
}
function Get-UILimitationDescription([string]$Original) {
    if ($Original -match '(?i)sin privilegios de administrador|requiere administrador') {
        return 'Administrator access was unavailable; some process, memory, or access checks may be incomplete.'
    }
    if ($Original -match '(?i)no se identifico proceso Minecraft|no se detecto proceso Java|no se eligio una instancia Minecraft') {
        return 'No Minecraft process was selected; live process, module, and memory checks were skipped.'
    }
    if ($Original -match '(?i)no se pudo leer|no se pudo abrir|acceso denegado') {
        return 'A file or process area could not be read; that evidence remains unreviewed.'
    }
    if ($Original -match '(?i)modulos del PID') { return 'Loaded modules could not be enumerated for this process.' }
    if ($Original -match '(?i)memoria del PID|busqueda en memoria') { return 'The process memory scan did not complete.' }
    'This source or check could not be fully reviewed; see the original reason below.'
}
function Get-UILimitationTitle([string]$Original) {
    if ($Original -match '(?i)sin privilegios de administrador|requiere administrador') { return 'Administrator access unavailable' }
    if ($Original -match '(?i)no se identifico proceso Minecraft|no se detecto proceso Java|no se eligio una instancia Minecraft') {
        return 'Minecraft process unavailable'
    }
    if ($Original -match '(?i)no se pudo leer|no se pudo abrir|acceso denegado') { return 'File or process access denied' }
    if ($Original -match '(?i)modulos del PID') { return 'Process modules not reviewed' }
    if ($Original -match '(?i)memoria del PID|busqueda en memoria') { return 'Memory scan not completed' }
    'Source or check not reviewed'
}
function Test-ObjectReferencesFile([string]$ObjectText, [string]$FilePath) {
    if ([string]::IsNullOrWhiteSpace($ObjectText) -or [string]::IsNullOrWhiteSpace($FilePath)) { return $false }
    $startAt = 0
    while ($startAt -lt $ObjectText.Length) {
        $position = $ObjectText.IndexOf($FilePath, $startAt, [StringComparison]::OrdinalIgnoreCase)
        if ($position -lt 0) { return $false }
        $after = $position + $FilePath.Length
        if ($after -ge $ObjectText.Length -or $ObjectText[$after] -notmatch '[\p{L}\p{N}._-]') { return $true }
        $startAt = $position + 1
    }
    return $false
}
function ConvertTo-HtmlText([object]$Value) {
    [Net.WebUtility]::HtmlEncode([string]$Value)
}
function Add-UIHtmlCard([System.Collections.Generic.List[string]]$Lines, [object]$Card) {
    $badgeClass = switch ($Card.Flag) {
        '[RED]' { 'red' }
        '[YELLOW]' { 'yellow' }
        '[GREEN]' { 'green' }
        default { 'info' }
    }
    $Lines.Add('<article class="result"><div class="result-heading"><span class="badge ' + $badgeClass + '">' +
        (ConvertTo-HtmlText $Card.Flag) + '</span><strong>' + (ConvertTo-HtmlText $Card.Name) +
        '</strong></div><p>' + (ConvertTo-HtmlText $Card.Description) + '</p><p class="muted">' +
        (ConvertTo-HtmlText $Card.NextStep) + '</p><details><summary>Technical details</summary><div class="detail-body">')
    if ($Card.Record) {
        $record = $Card.Record
        $Lines.Add('<p><strong>Full path:</strong> ' + (ConvertTo-HtmlText $record.Ruta) + '</p>')
        $Lines.Add('<p><strong>SHA-256:</strong> ' + (ConvertTo-HtmlText $record.SHA256) + '</p>')
        $Lines.Add('<p><strong>SHA-1:</strong> ' + (ConvertTo-HtmlText $record.SHA1) + '</p>')
        $Lines.Add('<p><strong>Mod ID:</strong> ' + (ConvertTo-HtmlText $record.ModId) + '</p>')
        $Lines.Add('<p><strong>Java association:</strong> ' + (ConvertTo-HtmlText $record.VinculoJava) + '</p>')
        $Lines.Add('<p><strong>Evidence sources:</strong> ' + (ConvertTo-HtmlText ($record.FuentesVinculo -join '; ')) + '</p>')
        $Lines.Add('<p><strong>File analysis:</strong> ' + (ConvertTo-HtmlText $record.ModTraceExplicacion) + '</p>')
        if ($record.ManagedRuntimePath) {
            $Lines.Add('<p><strong>File classification:</strong> ' + (ConvertTo-HtmlText $record.ManagedPathKind) +
                '; not counted as an installed mod. Content and hashes were still analyzed.</p>')
        }
        if ($record.ManifestProperties.Count) {
            $Lines.Add('<p><strong>Manifest agent attributes:</strong> ' + (ConvertTo-HtmlText ($record.ManifestProperties -join '; ')) + '</p>')
        }
        if ($record.MixinFiles.Count) {
            $Lines.Add('<p><strong>Mixin/refmap files:</strong> ' + (ConvertTo-HtmlText ($record.MixinFiles -join '; ')) + '</p>')
        }
        if ($record.MixinReferences.Count) {
            $Lines.Add('<p><strong>Mixin class references:</strong> ' + (ConvertTo-HtmlText ($record.MixinReferences -join '; ')) + '</p>')
        }
        if ($record.MetadataNotes.Count) {
            $Lines.Add('<p><strong>Metadata comparison:</strong> ' + (ConvertTo-HtmlText ($record.MetadataNotes -join '; ')) + '</p>')
        }
        if ($record.AnalisisIncompleto) {
            $Lines.Add('<p><strong>Analysis limitation:</strong> Full file analysis did not complete.</p>')
        }
    }
    foreach ($finding in @($Card.Findings)) {
        $findingFlag = Get-FindingBadge $finding.Nivel $finding.Categoria
        $Lines.Add('<p><strong>Original detection:</strong> ' + (ConvertTo-HtmlText $findingFlag) + ' ' +
            (ConvertTo-HtmlText $finding.Categoria) + ' | ' + (ConvertTo-HtmlText $finding.Motivo) + '</p>')
        $Lines.Add('<p><strong>Evidence:</strong> ' + (ConvertTo-HtmlText $finding.Objeto) +
            $(if ($finding.Hora) { ' | ' + (ConvertTo-HtmlText $finding.Hora) } else { '' }) + '</p>')
    }
    foreach ($code in @($Card.Code)) {
        $Lines.Add('<p><strong>Code indicator:</strong> ' + (ConvertTo-HtmlText $code.Indicador) +
            ' | ' + (ConvertTo-HtmlText $code.Tipo) + ' | ' + (ConvertTo-HtmlText $code.Ubicacion) + '</p>')
        $Lines.Add('<p><strong>Code source:</strong> ' + (ConvertTo-HtmlText $code.OrigenCoincidencia) +
            ' | ' + (ConvertTo-HtmlText $code.Ruta) + '</p>')
    }
    $Lines.Add('</div></details></article>')
}
function Add-Hallazgo([string]$Nivel, [string]$Categoria, [string]$Objeto, [string]$Motivo, $Hora = $null) {
    $script:Hallazgos.Add([pscustomobject]@{
            Nivel = $Nivel; Categoria = $Categoria; Seccion = (Get-HallazgoSection $Categoria)
            Objeto = $Objeto; Motivo = $Motivo; Hora = $Hora
        })
}
function Protect-Texto([string]$t) {
    $t -replace '(?i)(--(accessToken|session|uuid|xuid|clientId)\s+)\S+', '$1<oculto>' `
        -replace '(?i)((token|password|secret|session)[^=\s]*=)\S+', '$1<oculto>'
}
function Get-MinecraftCandidate($Proceso) {
    $cmd = [string]$Proceso.CommandLine
    if ([string]::IsNullOrWhiteSpace($cmd)) { return $null }
    $minecraftClassMarker = $cmd -match '(?i)net\.minecraft\.(client\.main\.Main|launchwrapper\.Launch)'
    $loaderMarker = $cmd -match '(?i)(net\.fabricmc\.loader\.impl\.launch\.knot\.KnotClient|org\.quiltmc\.loader\.impl\.launch\.knot\.KnotClient|cpw\.mods\.(bootstraplauncher\.BootstrapLauncher|modlauncher\.Launcher))'
    $gameMatch = [regex]::Match($cmd, '(?i)(?:^|\s)--gameDir(?:=|\s+)(?:"([^"]+)"|([^\s"]+))')
    $gameDir = ''
    if ($gameMatch.Success) {
        $rawGameDir = if ($gameMatch.Groups[1].Success) { $gameMatch.Groups[1].Value } else { $gameMatch.Groups[2].Value }
        try {
            $rawGameDir = [Environment]::ExpandEnvironmentVariables($rawGameDir)
            if (Test-Path -LiteralPath $rawGameDir -PathType Container) { $gameDir = [IO.Path]::GetFullPath($rawGameDir) }
        }
        catch {}
    }
    $hasAssets = $cmd -match '(?i)(?:^|\s)--(?:assetsDir|assetIndex)(?:=|\s)'
    $hasVersionAndUser = $cmd -match '(?i)(?:^|\s)--version(?:=|\s)' -and $cmd -match '(?i)(?:^|\s)--(?:username|uuid)(?:=|\s)'
    $launcherPath = $cmd -match '(?i)(\.minecraft|lunarclient|badlion|feather|labymod|curseforge|modrinth|prismlauncher|multimc|atlauncher|tlauncher|technic)'
    $identified = $minecraftClassMarker -or ($loaderMarker -and $gameDir -and $hasAssets) -or ($gameDir -and $hasVersionAndUser -and $launcherPath)
    if (-not $identified) { return $null }
    $workingSetBytes = [long]0
    try { $workingSetBytes = [long](Get-Process -Id ([int]$Proceso.ProcessId) -ErrorAction Stop).WorkingSet64 } catch {}
    $versionMatch = [regex]::Match($cmd, '(?i)(?:^|\s)--version(?:=|\s+)(?:"([^"]+)"|([^\s"]+))')
    $version = if ($versionMatch.Groups[1].Success) { $versionMatch.Groups[1].Value } elseif ($versionMatch.Groups[2].Success) { $versionMatch.Groups[2].Value } else { '' }
    [pscustomobject]@{
        Name            = [string]$Proceso.Name
        ProcessId       = [int]$Proceso.ProcessId
        ParentProcessId = if ($Proceso.ParentProcessId) { [int]$Proceso.ParentProcessId } else { 0 }
        CreationDate    = $Proceso.CreationDate
        WorkingSetBytes = $workingSetBytes
        ExecutablePath  = [string]$Proceso.ExecutablePath
        CommandLine     = $cmd
        GameDir         = $gameDir
        Version         = $version
        IdentificadoPor = if ($minecraftClassMarker) { 'clase principal de Minecraft' } elseif ($loaderMarker) { 'loader junto con --gameDir y assets' } elseif ($hasAssets) { '--gameDir junto con argumentos de assets' } else { 'argumentos del juego y ruta de launcher' }
    }
}
function Select-MinecraftProcess($Candidatos) {
    $items = @($Candidatos)
    if ($items.Count -eq 0) { return $null }
    if ($items.Count -eq 1) { return $items[0] }
    $ordenados = @($items | Sort-Object @{ Expression = 'WorkingSetBytes'; Descending = $true }, @{ Expression = 'ProcessId'; Ascending = $true })
    Write-Host ''
    for ($i = 0; $i -lt $ordenados.Count; $i++) {
        $g = if ($ordenados[$i].GameDir) { $ordenados[$i].GameDir } else { 'directorio no disponible' }
        $memoria = if ($ordenados[$i].WorkingSetBytes) { '{0:N0} MB' -f ($ordenados[$i].WorkingSetBytes / 1MB) } else { 'memoria no disponible' }
        Write-Host ('  [{0}] {1} PID {2} | {3} | {4} | {5}' -f ($i + 1), $ordenados[$i].Name, $ordenados[$i].ProcessId, $ordenados[$i].Version, $g, $memoria) -ForegroundColor Cyan
    }
    $seleccionado = $ordenados[0]
    $memoriaSeleccionada = if ($seleccionado.WorkingSetBytes) { '{0:N0} MB' -f ($seleccionado.WorkingSetBytes / 1MB) } else { 'memoria no disponible; desempate por PID' }
    Write-Bar "Selected Minecraft instance: PID $($seleccionado.ProcessId), $memoriaSeleccionada" 'Cyan'
    return $seleccionado
}
function Test-KnownMinecraftLauncher($Proceso) {
    if (-not $Proceso) { return $false }
    $name = [IO.Path]::GetFileName([string]$Proceso.ExecutablePath)
    if (-not $name) { $name = [string]$Proceso.Name }
    $knownNames = @('MinecraftLauncher.exe', 'Minecraft.exe', 'PrismLauncher.exe', 'ModrinthApp.exe',
        'CurseForge.exe', 'MultiMC.exe', 'ATLauncher.exe', 'LunarClient.exe', 'Lunar Client.exe',
        'Badlion Client.exe', 'Feather.exe', 'Feather Client.exe', 'LabyMod.exe', 'TLauncher.exe',
        'TechnicLauncher.exe')
    if ($knownNames -notcontains $name) { return $false }
    $path = [string]$Proceso.ExecutablePath
    return [bool]($path -and $path -notmatch '(?i)\\(Downloads|Desktop|Temp)\\')
}
function Get-ManagedRuntimePathKind([string]$Path, [object[]]$GameProcesses) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
    try { $fullPath = [IO.Path]::GetFullPath($Path) } catch { return '' }
    $launcherSegment = '(?i)(?:^|\\)(?:minecraftlauncher|minecraft launcher|modrinthapp|prismlauncher|multimc|atlauncher|curseforge|lunar|lunarclient|lunar client|badlionclient|badlion client|featherclient|feather client|labymod|tlauncher|techniclauncher|technic|gdlauncher)(?:\\|$)'
    if ($fullPath -match $launcherSegment -and $fullPath -match '(?i)\\meta\\') {
        return 'launcher metadata'
    }
    foreach ($process in @($GameProcesses)) {
        $javaPath = [string]$process.ExecutablePath
        if ([string]::IsNullOrWhiteSpace($javaPath)) { continue }
        try {
            $javaBin = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($javaPath))
            if ([IO.Path]::GetFileName($javaBin) -ine 'bin') { continue }
            $javaHome = [IO.Directory]::GetParent($javaBin).FullName
            $libraryRoot = [IO.Path]::GetFullPath((Join-Path $javaHome 'lib')).TrimEnd('\') + '\'
            if ($fullPath.StartsWith($libraryRoot, [StringComparison]::OrdinalIgnoreCase)) {
                return 'active Java runtime library'
            }
        }
        catch { continue }
    }
    return ''
}
function Register-ProcessEvidence([int]$TargetPid, [string]$Grupo, [string]$Detalle) {
    $key = [string]$TargetPid
    if (-not $script:InjectionEvidenceByPid.ContainsKey($key)) {
        $script:InjectionEvidenceByPid[$key] = [pscustomobject]@{
            Grupos   = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
            Detalles = New-Object 'System.Collections.Generic.List[string]'
        }
    }
    $entry = $script:InjectionEvidenceByPid[$key]
    [void]$entry.Grupos.Add($Grupo)
    if ($Detalle -and -not $entry.Detalles.Contains($Detalle)) { $entry.Detalles.Add($Detalle) }
}
function Test-StrongInjectionCorroboration($Evidence) {
    return [bool]($Evidence -and $Evidence.Grupos.Contains('PrivateExecutablePE') -and $Evidence.Grupos.Contains('ExternalStrongWriteAccess'))
}
function Get-ClassInternalName([string]$Location) {
    if ($Location -notmatch '(?i)\.class\s+\[nombre de clase/paquete\]$') { return '' }
    return [regex]::Replace($Location, '(?i)\.class\s+\[nombre de clase/paquete\]$', '')
}
function ConvertTo-ClassIdentifier([string]$Value) {
    return [regex]::Replace($Value, '[^a-z0-9]', '', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase).ToLowerInvariant()
}
function Test-ExactClassToken([string]$Location, [string]$Marker) {
    $internal = Get-ClassInternalName $Location
    if (-not $internal) { return $false }
    $expected = ConvertTo-ClassIdentifier $Marker
    foreach ($segment in ($internal -split '[/.$]')) {
        $actual = ConvertTo-ClassIdentifier $segment
        if ($actual -eq $expected -or $actual -eq ($expected + 'client')) { return $true }
    }
    return $false
}
function Test-ExactClassPackage([string]$Location, [string]$Marker) {
    $internal = Get-ClassInternalName $Location
    if (-not $internal -or $Marker -notmatch '/') { return $false }
    $parts = @($internal -split '/' | ForEach-Object { ConvertTo-ClassIdentifier $_ })
    $expected = @($Marker -split '/' | ForEach-Object { ConvertTo-ClassIdentifier $_ })
    if ($expected.Count -gt $parts.Count - 1) { return $false }
    for ($i = 0; $i -le $parts.Count - $expected.Count - 1; $i++) {
        $match = $true
        for ($j = 0; $j -lt $expected.Count; $j++) {
            if ($parts[$i + $j] -ne $expected[$j]) { $match = $false; break }
        }
        if ($match) { return $true }
    }
    return $false
}
function Test-ExactModuleClass([string]$Location, [string]$Marker) {
    $internal = Get-ClassInternalName $Location
    if (-not $internal) { return $false }
    $parts = @($internal -split '/')
    if (-not $parts.Count) { return $false }
    $leaf = ConvertTo-ClassIdentifier $parts[-1]
    $expected = ConvertTo-ClassIdentifier $Marker
    $inModulePackage = $internal -match '(?i)(?:^|/)(?:modules?|features?)(?:/|$)'
    return [bool](($leaf -eq $expected -and $inModulePackage) -or $leaf -eq ($expected + 'module') -or $leaf -eq ($expected + 'feature'))
}
function Test-StrongJarCorroboration($ClassNameHits) {
    $strongClassPaths = @(
        foreach ($h in $ClassNameHits) {
            $p = $h.Split([char[]]'|', 3)
            if ($p.Count -ge 3 -and $p[0] -eq 'FUERTE' -and (Test-ExactClassPackage $p[2] $p[1])) {
                [regex]::Replace($p[2], '(?i)\s+\[nombre de clase/paquete\]$', '')
            }
        }
    ) | Select-Object -Unique
    $moduleClassPaths = @(
        foreach ($h in $ClassNameHits) {
            $p = $h.Split([char[]]'|', 3)
            if ($p.Count -ge 3 -and $p[0] -in 'MODULO', 'CHEATMODULE' -and
                (Test-ExactModuleClass $p[2] $p[1])) {
                $path = [regex]::Replace($p[2], '(?i)\s+\[nombre de clase/paquete\]$', '')
                $path
            }
        }
    ) | Select-Object -Unique
    return [bool]($strongClassPaths.Count -gt 0 -and $moduleClassPaths.Count -ge 2)
}

$externalSignatures = New-Object System.Collections.Generic.List[object]
$externalSignatureMap = @{}
$signaturePath = $Firmas
if (-not $signaturePath -and $PSScriptRoot) {
    $defaultSignaturePath = Join-Path $PSScriptRoot 'ModTrace.signatures.json'
    if (Test-Path -LiteralPath $defaultSignaturePath -PathType Leaf) { $signaturePath = $defaultSignaturePath }
}
if ($signaturePath) {
    try {
        if (-not (Test-Path -LiteralPath $signaturePath -PathType Leaf)) { throw "File not found: $signaturePath" }
        if ([IO.Path]::GetExtension($signaturePath) -ieq '.json') {
            $signatureDocument = Get-Content -LiteralPath $signaturePath -Raw -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            if ($signatureDocument.version -ne 1 -or $null -eq $signatureDocument.signatures) {
                throw 'Expected JSON version 1 with a signatures array.'
            }
            $signatureIndex = 0
            foreach ($signature in @($signatureDocument.signatures)) {
                $type = ([string]$signature.type).ToLowerInvariant()
                $client = [string]$signature.client
                $value = [string]$signature.value
                $source = [string]$signature.source
                $testedProperty = $signature.PSObject.Properties['tested']
                $weightProperty = $signature.PSObject.Properties['weight']
                if ($type -notin 'class', 'text', 'hex', 'file', 'folder', 'domain', 'hash' -or
                    [string]::IsNullOrWhiteSpace($client) -or [string]::IsNullOrWhiteSpace($value) -or
                    [string]::IsNullOrWhiteSpace($source) -or -not $testedProperty -or
                    $testedProperty.Value -isnot [bool] -or -not $weightProperty) {
                    throw "Invalid signature entry at index $signatureIndex."
                }
                $weight = 0
                if (-not [int]::TryParse([string]$weightProperty.Value, [ref]$weight) -or $weight -lt 0 -or $weight -gt 100) {
                    throw "Signature weight must be an integer from 0 to 100 (entry $signatureIndex)."
                }
                if ($value.Contains('|')) { throw "Signature values cannot contain '|'; entry $signatureIndex." }
                if ($type -eq 'hex' -and ($value -notmatch '^(?:[0-9a-fA-F]{2})+$')) {
                    throw "Hex signature must contain complete byte pairs (entry $signatureIndex)."
                }
                if ($type -eq 'hash' -and $value -notmatch '^(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})$') {
                    throw "Hash signature must be SHA-1 or SHA-256 hex (entry $signatureIndex)."
                }
                $ruleId = switch ($type) {
                    'class' { "CUSTOMCLASS_$signatureIndex" }
                    'text' { "CUSTOMTEXT_$signatureIndex" }
                    'domain' { "CUSTOMTEXT_$signatureIndex" }
                    'hex' { "CUSTOMHEX_$signatureIndex" }
                    default { "CUSTOMPATH_$signatureIndex" }
                }
                $item = [pscustomobject]@{
                    RuleId = $ruleId; Client = $client; Type = $type; Value = $value
                    Source = $source; Tested = [bool]$testedProperty.Value; Weight = $weight
                }
                $externalSignatures.Add($item)
                $externalSignatureMap[$ruleId] = $item
                $signatureIndex++
            }
        }
        else {
            $lineNumber = 0
            foreach ($line in (Get-Content -LiteralPath $signaturePath -ErrorAction Stop)) {
                $lineNumber++
                $value = ([string]$line).Trim()
                if (-not $value -or $value.StartsWith('#')) { continue }
                if ($value -match '^hex:(.+)$') { $type = 'hex'; $value = $Matches[1] }
                else { $type = 'text' }
                $ruleId = if ($type -eq 'hex') { "CUSTOMHEX_$lineNumber" } else { "CUSTOMTEXT_$lineNumber" }
                if ($type -eq 'hex' -and $value -notmatch '^(?:[0-9a-fA-F]{2})+$') { throw "Invalid hex signature at line $lineNumber." }
                $item = [pscustomobject]@{
                    RuleId = $ruleId; Client = 'Custom'; Type = $type; Value = $value
                    Source = "$signaturePath (line $lineNumber; legacy TXT)"; Tested = $false; Weight = 10
                }
                $externalSignatures.Add($item)
                $externalSignatureMap[$ruleId] = $item
            }
        }
    }
    catch {
        Write-Host "Could not load signature rules: $($_.Exception.Message)" -ForegroundColor Red
        return
    }
}

$Codigo = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;

public class MtJar {
    public string Ruta, Sha1 = "", Sha256 = "", ModId = "", ModName = "", Contenedor = "";
    public bool EsZip, Incompleto, EsAnidado;
    public int Clases, Cortas, Raras, NumericClasses, JapaneseClasses, SimplePackageClasses, FullwidthNames, ClasesCifradas, Opacos, Nativos, Base64, ZipClave;
    public long Sobrante;
    public List<string> Hits = new List<string>();   // "regla|cadena|ubicacion"
    public List<string> PathHits = new List<string>(); // coincidencias del nombre de entrada ZIP, no del contenido
    public List<string> ClassNameHits = new List<string>();
    public List<string> MethodHits = new List<string>();
    public List<string> StringHits = new List<string>();
    public List<string> SignatureHits = new List<string>();
    public List<string> ManifestProperties = new List<string>();
    public List<string> MixinFiles = new List<string>();
    public List<string> MixinReferences = new List<string>();
    public List<string> ClassEntries = new List<string>();
    public List<string> Entrypoints = new List<string>();
    public List<string> MetadataNotes = new List<string>();
    public List<MtJar> Dependencias = new List<MtJar>();
    public List<string> Notas = new List<string>();
}

public static class MtMotor {
    class Nodo { public Dictionary<byte, Nodo> H = new Dictionary<byte, Nodo>(); public Nodo F; public List<string> S = new List<string>(); }
    static Nodo raiz = new Nodo();
    static Dictionary<string, byte[]> HexClassRules = new Dictionary<string, byte[]>();

    public static void Compilar(string[] reglas) {          // "TIPO|cadena"
        raiz = new Nodo();
        HexClassRules.Clear();
        foreach (string r in reglas) {
            int separador = r.IndexOf('|');
            if (separador < 1) continue;
            string tipo = r.Substring(0, separador);
            string v = r.Substring(separador + 1);
            byte[] patron;
            if (tipo.StartsWith("CUSTOMHEX_", StringComparison.Ordinal)) {
                if (!v.StartsWith("hex:", StringComparison.Ordinal) || (v.Length - 4) % 2 != 0)
                    throw new InvalidDataException("Firma hex externa invalida: " + tipo);
                patron = new byte[(v.Length - 4) / 2];
                for (int i = 0; i < patron.Length; i++) patron[i] = Convert.ToByte(v.Substring(4 + i * 2, 2), 16);
                if (patron.Length == 0) throw new InvalidDataException("Firma hex externa vacia: " + tipo);
                HexClassRules[tipo] = patron;
                continue;
            }
            if (v.StartsWith("hex:") && !tipo.StartsWith("CUSTOMTEXT_", StringComparison.Ordinal)) {
                patron = new byte[(v.Length - 4) / 2];
                for (int i = 0; i < patron.Length; i++) patron[i] = Convert.ToByte(v.Substring(4 + i * 2, 2), 16);
            } else patron = Encoding.UTF8.GetBytes(v);
            Nodo x = raiz;
            foreach (byte original in patron) {
                byte b = original >= 65 && original <= 90 ? (byte)(original + 32) : original;
                Nodo h; if (!x.H.TryGetValue(b, out h)) { h = new Nodo(); x.H[b] = h; } x = h;
            }
            x.S.Add(r);
        }
        Queue<Nodo> q = new Queue<Nodo>();
        foreach (Nodo h in raiz.H.Values) { h.F = raiz; q.Enqueue(h); }
        while (q.Count > 0) {
            Nodo x = q.Dequeue();
            foreach (KeyValuePair<byte, Nodo> kv in x.H) {
                Nodo f = x.F; while (f != raiz && !f.H.ContainsKey(kv.Key)) f = f.F;
                Nodo d; kv.Value.F = f.H.TryGetValue(kv.Key, out d) ? d : raiz;
                kv.Value.S.AddRange(kv.Value.F.S); q.Enqueue(kv.Value);
            }
        }
    }

    static bool ContieneBytes(byte[] datos, byte[] patron) {
        if (patron.Length == 0 || datos.Length < patron.Length) return false;
        for (int i = 0; i <= datos.Length - patron.Length; i++) {
            int j = 0;
            while (j < patron.Length && datos[i + j] == patron[j]) j++;
            if (j == patron.Length) return true;
        }
        return false;
    }

    static void Buscar(byte[] d, string donde, Dictionary<string, string> hits) {
        Nodo x = raiz;
        for (int i = 0; i < d.Length; i++) {
            byte k = d[i]; if (k >= 65 && k <= 90) k += 32;
            Nodo h;
            while (x != raiz && !x.H.ContainsKey(k)) x = x.F;
            if (x.H.TryGetValue(k, out h)) x = h;
            foreach (string r in x.S) if (!hits.ContainsKey(r)) hits[r] = donde;
        }
    }

    static void BuscarTodo(byte[] d, string donde, Dictionary<string, string> hits) {
        Buscar(d, donde, hits);
        for (int i = 0; i + 1 < d.Length; i++)
            if (d[i] == 0xEF && (d[i + 1] == 0xBC || d[i + 1] == 0xBD)) {
                try { Buscar(Encoding.UTF8.GetBytes(Encoding.UTF8.GetString(d).Normalize(NormalizationForm.FormKC)), donde + " (fullwidth)", hits); }
                catch (ArgumentException) { }
                break;
            }
    }

    static void BuscarUtf16LE(byte[] d, string donde, Dictionary<string, string> hits) {
        for (int inicio = 0; inicio < 2; inicio++) {
            List<byte> ascii = new List<byte>();
            for (int i = inicio; i + 1 < d.Length; i += 2) {
                if (d[i] != 0 && d[i + 1] == 0) ascii.Add(d[i]);
                else {
                    if (ascii.Count > 0) Buscar(ascii.ToArray(), donde + " [UTF-16LE]", hits);
                    ascii.Clear();
                }
            }
            if (ascii.Count > 0) Buscar(ascii.ToArray(), donde + " [UTF-16LE]", hits);
        }
    }

    static ushort ReadU2(byte[] d, ref int p) {
            if (p < 0 || p + 2 > d.Length) throw new InvalidDataException("constant pool truncado");
            ushort v = (ushort)((d[p] << 8) | d[p + 1]); p += 2; return v;
    }

    static uint ReadU4(byte[] d, ref int p) {
            if (p < 0 || p + 4 > d.Length) throw new InvalidDataException("atributo truncado");
            uint v = ((uint)d[p] << 24) | ((uint)d[p + 1] << 16) | ((uint)d[p + 2] << 8) | d[p + 3]; p += 4; return v;
    }

    static void SkipAttributes(byte[] d, ref int p, int count) {
            for (int i = 0; i < count; i++) {
                ReadU2(d, ref p);
                uint len = ReadU4(d, ref p);
                if (len > Int32.MaxValue || p + (long)len > d.Length) throw new InvalidDataException("atributo fuera del archivo");
                p += (int)len;
            }
    }

    static void SkipMembers(byte[] d, ref int p, int count) {
            for (int i = 0; i < count; i++) {
                ReadU2(d, ref p); ReadU2(d, ref p); ReadU2(d, ref p);
                int attributes = ReadU2(d, ref p);
                SkipAttributes(d, ref p, attributes);
            }
    }

    static void BuscarContexto(string texto, string ubicacion, List<string> destino) {
            if (String.IsNullOrEmpty(texto)) return;
            Dictionary<string, string> encontrados = new Dictionary<string, string>();
            Buscar(Encoding.UTF8.GetBytes(texto), ubicacion, encontrados);
            foreach (KeyValuePair<string, string> h in encontrados) destino.Add(h.Key + "|" + h.Value);
    }

    static void ParseClass(byte[] d, string ubicacion, MtJar r) {
            if (d.Length < 10 || d[0] != 0xCA || d[1] != 0xFE || d[2] != 0xBA || d[3] != 0xBE) return;
            try {
                int p = 8, cpCount = ReadU2(d, ref p);
                string[] utf8 = new string[cpCount];
                ushort[] classNames = new ushort[cpCount];
                List<ushort> stringConstants = new List<ushort>();
                for (int i = 1; i < cpCount; i++) {
                    byte tag = d[p++];
                    switch (tag) {
                        case 1:
                            int size = ReadU2(d, ref p);
                            if (p + size > d.Length) throw new InvalidDataException("UTF8 truncado");
                            utf8[i] = Encoding.UTF8.GetString(d, p, size); p += size; break;
                        case 3: case 4: p += 4; break;
                        case 5: case 6: p += 8; i++; break;
                        case 7: classNames[i] = ReadU2(d, ref p); break;
                        case 8: stringConstants.Add(ReadU2(d, ref p)); break;
                        case 9: case 10: case 11: case 12: case 17: case 18: p += 4; break;
                        case 15: p += 3; break;
                        case 16: case 19: case 20: p += 2; break;
                        default: throw new InvalidDataException("tag constant pool no soportado: " + tag);
                    }
                    if (p < 0 || p > d.Length) throw new InvalidDataException("constant pool fuera del archivo");
                }
                ReadU2(d, ref p);
                ushort thisClass = ReadU2(d, ref p);
                ReadU2(d, ref p);
                if (thisClass > 0 && thisClass < classNames.Length) {
                    ushort nameIndex = classNames[thisClass];
                    if (nameIndex > 0 && nameIndex < utf8.Length)
                        BuscarContexto(utf8[nameIndex], ubicacion + " [nombre de clase/paquete]", r.ClassNameHits);
                }
                int interfaces = ReadU2(d, ref p);
                p += interfaces * 2;
                int fields = ReadU2(d, ref p);
                SkipMembers(d, ref p, fields);
                int methods = ReadU2(d, ref p);
                for (int i = 0; i < methods; i++) {
                    ReadU2(d, ref p);
                    ushort nameIndex = ReadU2(d, ref p);
                    ReadU2(d, ref p);
                    if (nameIndex > 0 && nameIndex < utf8.Length)
                        BuscarContexto(utf8[nameIndex], ubicacion + " [nombre de metodo]", r.MethodHits);
                    int attributes = ReadU2(d, ref p);
                    SkipAttributes(d, ref p, attributes);
                }
                foreach (ushort index in stringConstants) {
                    if (index > 0 && index < utf8.Length)
                        BuscarContexto(utf8[index], ubicacion + " [constante de texto]", r.StringHits);
                }
            }
            catch (Exception ex) {
                r.Incompleto = true;
                r.Notas.Add("no se pudo interpretar el constant pool de " + ubicacion + ": " + ex.Message);
            }
    }

    static double Entropia(byte[] d) {
        long[] f = new long[256]; foreach (byte b in d) f[b]++;
        double e = 0;
        foreach (long n in f) if (n > 0) { double p = (double)n / d.Length; e -= p * Math.Log(p, 2); }
        return e;
    }

    static void RevisarZip(byte[] d, MtJar r) {
        for (int i = 0; i + 10 < d.Length; i++)
            if (d[i] == 'P' && d[i + 1] == 'K' && d[i + 2] == 1 && d[i + 3] == 2 && (d[i + 8] & 1) != 0) r.ZipClave++;
        for (int i = d.Length - 22; i >= 0; i--)
            if (d[i] == 'P' && d[i + 1] == 'K' && d[i + 2] == 5 && d[i + 3] == 6) {
                long extra = d.Length - (i + 22L + BitConverter.ToUInt16(d, i + 20));
                if (extra > 1024) r.Sobrante += extra;
                break;
            }
    }

    static void Zip(byte[] datos, string prefijo, int nivel, MtJar r, Dictionary<string, string> hits, Dictionary<string, string> pathHits, ref long total) {
        RevisarZip(datos, r);
        using (ZipArchive z = new ZipArchive(new MemoryStream(datos), ZipArchiveMode.Read)) {
            foreach (ZipArchiveEntry e in z.Entries) {
                string n = prefijo + e.FullName;
                Buscar(Encoding.UTF8.GetBytes(e.FullName), n, hits);
                Buscar(Encoding.UTF8.GetBytes(e.FullName), n, pathHits);
                if (e.Length == 0) continue;
                if (e.Length > 20L * 1024 * 1024 || total + e.Length > 300L * 1024 * 1024) { r.Incompleto = true; r.Notas.Add("no analizado por tamano: " + n); continue; }
                try {
                    byte[] c;
                    using (Stream s = e.Open()) {
                        MemoryStream m = new MemoryStream(); byte[] buf = new byte[65536]; int leidos;
                        while ((leidos = s.Read(buf, 0, buf.Length)) > 0) {
                            m.Write(buf, 0, leidos);
                            if (m.Length > 20L * 1024 * 1024) throw new InvalidDataException("tamano real mayor al declarado");
                        }
                        c = m.ToArray();
                    }
                    total += c.Length;
                    bool esZip = c.Length > 4 && c[0] == 'P' && c[1] == 'K' && c[2] == 3 && c[3] == 4;
                    if (esZip) {
                        bool esDependencia = Regex.IsMatch(e.FullName, @"(?i)^META-INF/jars/[^/]+\.(jar|zip)$");
                        if (nivel >= 3) { r.Incompleto = true; r.Notas.Add("demasiados niveles: " + n); }
                        else if (esDependencia) {
                            MtJar dependencia = new MtJar();
                            dependencia.Ruta = r.Ruta + " > " + e.FullName;
                            dependencia.Contenedor = r.Ruta;
                            dependencia.EsAnidado = true;
                            dependencia.EsZip = true;
                            using (SHA1 h = SHA1.Create()) dependencia.Sha1 = BitConverter.ToString(h.ComputeHash(c)).Replace("-", "").ToLowerInvariant();
                            using (SHA256 h = SHA256.Create()) dependencia.Sha256 = BitConverter.ToString(h.ComputeHash(c)).Replace("-", "").ToLowerInvariant();
                            Dictionary<string, string> dependencyHits = new Dictionary<string, string>();
                            Dictionary<string, string> dependencyPathHits = new Dictionary<string, string>();
                            Zip(c, "", nivel + 1, dependencia, dependencyHits, dependencyPathHits, ref total);
                            dependencia.Hits.AddRange(ToHitList(dependencyHits));
                            dependencia.PathHits.AddRange(ToHitList(dependencyPathHits));
                            r.Dependencias.Add(dependencia);
                        }
                        else Zip(c, n + " > ", nivel + 1, r, hits, pathHits, ref total);
                        continue;
                    }
                    if (e.FullName.EndsWith(".class", StringComparison.OrdinalIgnoreCase)) {
                        r.Clases++;
                        string corto = Path.GetFileNameWithoutExtension(e.Name);
                        if (corto.Length <= 2) r.Cortas++;
                        if (Regex.IsMatch(corto, @"[^\x00-\x7F]|^[Il1O0]{5,}$")) r.Raras++;
                        if (Regex.IsMatch(corto, @"^\d+$")) r.NumericClasses++;
                        if (Regex.IsMatch(corto, @"[\u3040-\u30FF\u3400-\u9FFF]")) r.JapaneseClasses++;
                        if (Regex.IsMatch(corto, @"[\uFF00-\uFFEF]")) r.FullwidthNames++;
                        string[] packageParts = e.FullName.Substring(0, e.FullName.Length - 6).Split('/');
                        if (packageParts.Length > 1 && (packageParts[0] == "a" || packageParts[0] == "b" || packageParts[0] == "c")) r.SimplePackageClasses++;
                        if (c.Length < 4 || c[0] != 0xCA || c[1] != 0xFE || c[2] != 0xBA || c[3] != 0xBE) r.ClasesCifradas++;
                        if (Regex.IsMatch(Encoding.ASCII.GetString(c), "[A-Za-z0-9+/]{200,}")) r.Base64++;
                        r.ClassEntries.Add(e.FullName);
                        ParseClass(c, n, r);
                        foreach (KeyValuePair<string, byte[]> firma in HexClassRules)
                            if (ContieneBytes(c, firma.Value)) r.SignatureHits.Add(firma.Key + "|" + n + " [raw .class bytes]");
                    }
                    else if (c.Length > 4096 && !Regex.IsMatch(e.FullName, @"(?i)\.(png|jpe?g|gif|webp|ogg|mp3|wav|ttf|otf|woff2?|gz|xz|zst|nbt|mca|dll|so|dylib)$") && Entropia(c) >= 7.6) r.Opacos++;
                    if (c.Length > 2 && c[0] == 'M' && c[1] == 'Z') r.Nativos++;
                    string metadata = Encoding.UTF8.GetString(c);
                    if (Regex.IsMatch(e.FullName, @"(?i)^(fabric|quilt)\.mod\.json$")) {
                        Match id = Regex.Match(metadata, "\"id\"\\s*:\\s*\"([^\"]+)\"");
                        Match name = Regex.Match(metadata, "\"name\"\\s*:\\s*\"([^\"]+)\"");
                        if (id.Success) r.ModId = id.Groups[1].Value;
                        if (name.Success) r.ModName = name.Groups[1].Value;
                        Match entrypoints = Regex.Match(metadata, "\"entrypoints\"\\s*:\\s*\\{(.*?)\\}", RegexOptions.Singleline);
                        if (entrypoints.Success) {
                            foreach (Match target in Regex.Matches(entrypoints.Groups[1].Value, "\"[^\"]+\"\\s*:\\s*\"([^\"]+)\"")) {
                                string className = target.Groups[1].Value.Split(new string[] { "::" }, StringSplitOptions.None)[0];
                                if (className.IndexOf('.') >= 0 || className.IndexOf('/') >= 0) r.Entrypoints.Add(className);
                            }
                            foreach (Match array in Regex.Matches(entrypoints.Groups[1].Value, "\"[^\"]+\"\\s*:\\s*\\[([^\\]]*)\\]")) {
                                foreach (Match target in Regex.Matches(array.Groups[1].Value, "\"([^\"]+)\"")) {
                                    string className = target.Groups[1].Value.Split(new string[] { "::" }, StringSplitOptions.None)[0];
                                    if (className.IndexOf('.') >= 0 || className.IndexOf('/') >= 0) r.Entrypoints.Add(className);
                                }
                            }
                        }
                    }
                    else if (Regex.IsMatch(e.FullName, @"(?i)^META-INF/mods\.toml$")) {
                        Match id = Regex.Match(metadata, @"(?im)^\s*modId\s*=\s*""([^""]+)""");
                        Match name = Regex.Match(metadata, @"(?im)^\s*displayName\s*=\s*""([^""]+)""");
                        if (id.Success) r.ModId = id.Groups[1].Value;
                        if (name.Success) r.ModName = name.Groups[1].Value;
                    }
                    else if (String.Equals(e.FullName, "mcmod.info", StringComparison.OrdinalIgnoreCase)) {
                        Match id = Regex.Match(metadata, "\"modid\"\\s*:\\s*\"([^\"]+)\"");
                        Match name = Regex.Match(metadata, "\"name\"\\s*:\\s*\"([^\"]+)\"");
                        if (id.Success) r.ModId = id.Groups[1].Value;
                        if (name.Success) r.ModName = name.Groups[1].Value;
                    }
                    else if (String.Equals(e.FullName, "META-INF/MANIFEST.MF", StringComparison.OrdinalIgnoreCase)) {
                        foreach (string property in new string[] { "Premain-Class", "Agent-Class", "Can-Retransform-Classes" }) {
                            Match value = Regex.Match(metadata, @"(?im)^" + Regex.Escape(property) + @":\s*(\S.*)$");
                            if (value.Success) r.ManifestProperties.Add(property + "=" + value.Groups[1].Value.Trim());
                        }
                    }
                    if (Regex.IsMatch(e.FullName, @"(?i)(?:^|/)(?:[^/]*refmap|[^/]*mixins?[^/]*)\.json$")) {
                        r.MixinFiles.Add(e.FullName);
                        Match mixinPackage = Regex.Match(metadata, "\"package\"\\s*:\\s*\"([^\"]+)\"");
                        if (mixinPackage.Success) {
                            foreach (string key in new string[] { "mixins", "client", "server" }) {
                                Match array = Regex.Match(metadata, "\"" + key + "\"\\s*:\\s*\\[([^\\]]*)\\]", RegexOptions.Singleline);
                                if (!array.Success) continue;
                                foreach (Match target in Regex.Matches(array.Groups[1].Value, "\"([^\"]+)\"")) {
                                    string className = target.Groups[1].Value.Split(new string[] { "::" }, StringSplitOptions.None)[0];
                                    if (className.IndexOf('.') < 0 && className.IndexOf('/') < 0) className = mixinPackage.Groups[1].Value + "." + className;
                                    r.MixinReferences.Add(className);
                                }
                            }
                        }
                    }
                    BuscarTodo(c, n + " [raw bytes]", hits);
                } catch (Exception ex) { r.Incompleto = true; r.Notas.Add("error en " + n + ": " + ex.Message); }
            }
        }

    }

    static List<string> ToHitList(Dictionary<string, string> hits) {
        List<string> result = new List<string>();
        foreach (KeyValuePair<string, string> kv in hits) result.Add(kv.Key + "|" + kv.Value);
        return result;
    }

    static MtJar Uno(string ruta) {
        MtJar r = new MtJar(); r.Ruta = ruta;
        Dictionary<string, string> hits = new Dictionary<string, string>();
        Dictionary<string, string> pathHits = new Dictionary<string, string>();
        try {
            if (new FileInfo(ruta).Length > 200L * 1024 * 1024) { r.Incompleto = true; r.Notas.Add("archivo de mas de 200 MB"); return r; }
            byte[] d;
            using (FileStream s = new FileStream(ruta, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete)) {
                MemoryStream m = new MemoryStream(); s.CopyTo(m); d = m.ToArray();
            }
            using (SHA1 h = SHA1.Create()) r.Sha1 = BitConverter.ToString(h.ComputeHash(d)).Replace("-", "").ToLowerInvariant();
            using (SHA256 h = SHA256.Create()) r.Sha256 = BitConverter.ToString(h.ComputeHash(d)).Replace("-", "").ToLowerInvariant();
            r.EsZip = d.Length > 4 && d[0] == 'P' && d[1] == 'K';
            if (r.EsZip) { long total = 0; Zip(d, "", 0, r, hits, pathHits, ref total); }
            else BuscarTodo(d, "(archivo)", hits);
        } catch (Exception ex) { r.Incompleto = true; r.Notas.Add(ex.Message); }
        foreach (KeyValuePair<string, string> kv in hits) r.Hits.Add(kv.Key + "|" + kv.Value);
        foreach (KeyValuePair<string, string> kv in pathHits) r.PathHits.Add(kv.Key + "|" + kv.Value);
        return r;
    }

    public static MtJar[] Escanear(string[] rutas) {
        MtJar[] res = new MtJar[rutas.Length];
        Parallel.For(0, rutas.Length, new ParallelOptions { MaxDegreeOfParallelism = Math.Max(1, Math.Min(4, Environment.ProcessorCount)) },
            delegate(int i) { res[i] = Uno(rutas[i]); });
        return res;
    }

    public static void ValidarMetadatos(MtJar jar) {
        foreach (string entrypoint in jar.Entrypoints) {
            string classPath = entrypoint.Replace('.', '/') + ".class";
            bool found = false;
            foreach (string entry in jar.ClassEntries) {
                if (String.Equals(entry, classPath, StringComparison.OrdinalIgnoreCase) ||
                    entry.StartsWith(classPath.Substring(0, classPath.Length - 6) + "$", StringComparison.OrdinalIgnoreCase)) {
                    found = true; break;
                }
            }
            if (!found) jar.MetadataNotes.Add("Entrypoint class not found in this JAR: " + entrypoint);
        }
        int mixinMatches = 0;
        foreach (string reference in jar.MixinReferences) {
            string classPath = reference.Replace('.', '/') + ".class";
            foreach (string entry in jar.ClassEntries) {
                if (String.Equals(entry, classPath, StringComparison.OrdinalIgnoreCase) ||
                    entry.StartsWith(classPath.Substring(0, classPath.Length - 6) + "$", StringComparison.OrdinalIgnoreCase)) {
                    mixinMatches++; break;
                }
            }
        }
        if (jar.MixinFiles.Count > 0) jar.MetadataNotes.Add("Mixin/refmap files: " + jar.MixinFiles.Count + "; references matching this JAR: " + mixinMatches + ".");
    }

    [StructLayout(LayoutKind.Sequential)] struct MBI { public IntPtr Base, AllocBase; public uint AllocProtect; public IntPtr Size; public uint State, Protect, Type; }
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(uint a, bool h, int id);
    [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenThread(uint a, bool h, int id);
    [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll")] static extern IntPtr VirtualQueryEx(IntPtr p, IntPtr dir, out MBI m, IntPtr len);
    [DllImport("kernel32.dll")] static extern bool ReadProcessMemory(IntPtr p, IntPtr dir, byte[] buf, IntPtr len, out IntPtr leidos);
    [DllImport("ntdll.dll")] static extern int NtQueryInformationThread(IntPtr h, int clase, out IntPtr info, int len, IntPtr ret);

    public static string[] PeOcultos(int id) {
        List<string> r = new List<string>();
        IntPtr p = OpenProcess(0x0410, false, id);
        if (p == IntPtr.Zero) throw new IOException("No se pudo abrir el proceso");
        try {
            long dir = 0; MBI m; byte[] buf = new byte[1024]; IntPtr n;
            while (VirtualQueryEx(p, new IntPtr(dir), out m, new IntPtr(Marshal.SizeOf(typeof(MBI)))) != IntPtr.Zero) {
                if (m.State == 0x1000 && m.Type == 0x20000 && (m.Protect & 0xF0) != 0 && (m.Protect & 0x100) == 0 &&
                    ReadProcessMemory(p, m.Base, buf, new IntPtr(buf.Length), out n) && buf[0] == 'M' && buf[1] == 'Z') {
                    int pe = BitConverter.ToInt32(buf, 0x3C);
                    if (pe > 0 && pe < buf.Length - 4 && buf[pe] == 'P' && buf[pe + 1] == 'E') r.Add("0x" + m.Base.ToInt64().ToString("X"));
                }
                long sig = m.Base.ToInt64() + m.Size.ToInt64();
                if (sig <= dir) break;
                dir = sig;
            }
        } finally { CloseHandle(p); }
        return r.ToArray();
    }

    public static long InicioHilo(int tid) {
        IntPtr h = OpenThread(0x0040, false, tid);
        if (h == IntPtr.Zero) return 0;
        try { IntPtr a; return NtQueryInformationThread(h, 9, out a, IntPtr.Size, IntPtr.Zero) == 0 ? a.ToInt64() : 0; }
        finally { CloseHandle(h); }
    }

    public static string[] Memoria(int id, out long leido) {
        leido = 0;
        Dictionary<string, string> hits = new Dictionary<string, string>();
        IntPtr p = OpenProcess(0x0410, false, id);
        if (p == IntPtr.Zero) throw new IOException("No se pudo abrir el proceso");
        try {
            long dir = 0; MBI m; byte[] bloque = new byte[4 << 20]; IntPtr n;
            while (leido < (8L << 30) && VirtualQueryEx(p, new IntPtr(dir), out m, new IntPtr(Marshal.SizeOf(typeof(MBI)))) != IntPtr.Zero) {
                long ini = m.Base.ToInt64(), tam = m.Size.ToInt64();
                if (m.State == 0x1000 && m.Type != 0x1000000 && (m.Protect & 0xEE) != 0 && (m.Protect & 0x100) == 0)
                    for (long o = 0; o < tam; o += bloque.Length - 256) {
                        int pedir = (int)Math.Min(bloque.Length, tam - o);
                        if (!ReadProcessMemory(p, new IntPtr(ini + o), bloque, new IntPtr(pedir), out n)) break;
                        byte[] d = bloque;
                        if (pedir < bloque.Length) { d = new byte[pedir]; Array.Copy(bloque, d, pedir); }
                        string ubicacion = "0x" + (ini + o).ToString("X");
                        Buscar(d, ubicacion, hits);
                        BuscarUtf16LE(d, ubicacion, hits);
                        leido += pedir;
                        if (pedir < bloque.Length) break;
                    }
                if (ini + tam <= dir) break;
                dir = ini + tam;
            }
        } finally { CloseHandle(p); }
        List<string> r = new List<string>();
        foreach (KeyValuePair<string, string> kv in hits) {
            string[] partes = kv.Key.Split(new char[] { '|' }, 2);
            if (partes.Length == 2 && (partes[0] == "FUERTE" || partes[0] == "MODULO" || partes[0] == "TECNICA" ||
                partes[0] == "CHEATCLIENT" || partes[0] == "CHEATMODULE" ||
                partes[0].StartsWith("CUSTOMTEXT_", StringComparison.Ordinal) ||
                partes[0].StartsWith("CUSTOMCLASS_", StringComparison.Ordinal)))
                r.Add(partes[0] + ": " + partes[1] + " en " + kv.Value);
        }
        return r.ToArray();
    }

    [DllImport("ntdll.dll")] static extern int RtlGetCompressionWorkSpaceSize(ushort f, out uint a, out uint b);
    [DllImport("ntdll.dll")] static extern int RtlDecompressBufferEx(ushort f, byte[] o, int ol, byte[] i, int il, out int final, byte[] ws);

    public static byte[] Prefetch(string ruta) {
        byte[] d = File.ReadAllBytes(ruta);
        if (d.Length < 12 || d[0] != 'M' || d[1] != 'A' || d[2] != 'M') return d;
        int ini = (d[3] & 0x80) != 0 ? 12 : 8, tam = BitConverter.ToInt32(d, 4), final;
        if (tam <= 0 || tam > (64 << 20)) throw new InvalidDataException("Tamano MAM invalido");
        uint a, b; ushort formato = (ushort)(d[3] & 0x0F);
        if (RtlGetCompressionWorkSpaceSize(formato, out a, out b) != 0) throw new InvalidDataException("Formato MAM no soportado");
        byte[] comp = new byte[d.Length - ini]; Array.Copy(d, ini, comp, 0, comp.Length);
        byte[] sal = new byte[tam];
        if (RtlDecompressBufferEx(formato, sal, tam, comp, comp.Length, out final, new byte[a]) != 0 || final != tam) throw new InvalidDataException("Fallo al descomprimir");
        return sal;
    }

    [DllImport("ntdll.dll")] static extern int NtQuerySystemInformation(int clase, IntPtr buf, int len, out int ret);
    [DllImport("kernel32.dll", SetLastError = true)] static extern bool DuplicateHandle(IntPtr po, IntPtr h, IntPtr pd, out IntPtr copia, uint acc, bool her, uint opc);
    [DllImport("kernel32.dll")] static extern int GetProcessId(IntPtr h);
    [DllImport("kernel32.dll")] static extern IntPtr GetCurrentProcess();

    public static string[] ConAcceso(int juego) {            // "pid|acceso"
        Dictionary<int, uint> res = new Dictionary<int, uint>();
        Dictionary<int, IntPtr> procesos = new Dictionary<int, IntPtr>();
        int yo = System.Diagnostics.Process.GetCurrentProcess().Id;
        IntPtr propio = OpenProcess(0x1000, false, yo);
        int len = 1 << 20, ret, estado; IntPtr buf = Marshal.AllocHGlobal(len);
        try {
            while ((estado = NtQuerySystemInformation(64, buf, len, out ret)) == unchecked((int)0xC0000004) && len < (1 << 28)) {
                Marshal.FreeHGlobal(buf); buf = IntPtr.Zero; len *= 2; buf = Marshal.AllocHGlobal(len);
            }
            if (estado != 0) throw new IOException("No se pudo listar los handles");
            long total = Marshal.ReadIntPtr(buf).ToInt64(); int tipo = -1;
            for (long i = 0; i < total; i++) {
                IntPtr e = new IntPtr(buf.ToInt64() + 16 + i * 40);
                if (Marshal.ReadIntPtr(e, 8).ToInt64() == yo && Marshal.ReadIntPtr(e, 16) == propio) { tipo = Marshal.ReadInt16(e, 30); break; }
            }
            if (tipo < 0) throw new IOException("No se identifico el tipo de handle de proceso");
            for (long i = 0; i < total; i++) {
                IntPtr e = new IntPtr(buf.ToInt64() + 16 + i * 40);
                if (Marshal.ReadInt16(e, 30) != tipo) continue;
                uint acc = (uint)Marshal.ReadInt32(e, 24);
                int pid = (int)Marshal.ReadIntPtr(e, 8).ToInt64();
                if ((acc & 0x2A) == 0 || pid == yo || pid == juego || pid <= 4) continue;   // VM_OPERATION, VM_WRITE o CREATE_THREAD
                IntPtr origen;
                if (!procesos.TryGetValue(pid, out origen)) { origen = OpenProcess(0x0040, false, pid); procesos[pid] = origen; }
                if (origen == IntPtr.Zero) continue;
                IntPtr copia;
                if (!DuplicateHandle(origen, Marshal.ReadIntPtr(e, 16), GetCurrentProcess(), out copia, 0x1000, false, 0)) continue;
                if (GetProcessId(copia) == juego) { uint previo; res.TryGetValue(pid, out previo); res[pid] = previo | acc; }
                CloseHandle(copia);
            }
        } finally {
            if (buf != IntPtr.Zero) Marshal.FreeHGlobal(buf);
            foreach (IntPtr h in procesos.Values) if (h != IntPtr.Zero) CloseHandle(h);
            CloseHandle(propio);
        }
        List<string> r = new List<string>();
        foreach (KeyValuePair<int, uint> kv in res) r.Add(kv.Key + "|0x" + kv.Value.ToString("X"));
        return r.ToArray();
    }
}
'@

$md5 = [Security.Cryptography.MD5]::Create()
$huella = [BitConverter]::ToString($md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($Codigo))).Replace('-', '').Substring(0, 8)
$md5.Dispose()
$Codigo = $Codigo.Replace('MtMotor', "MtMotor_$huella").Replace('MtJar', "MtJar_$huella")
try {
    if (-not ("MtMotor_$huella" -as [type])) {
        if ($PSVersionTable.PSEdition -eq 'Core') { Add-Type -TypeDefinition $Codigo -ErrorAction Stop }
        else {
            $netfx = [Runtime.InteropServices.RuntimeEnvironment]::GetRuntimeDirectory()
            $refs = 'mscorlib.dll', 'System.dll', 'System.Core.dll', 'System.IO.Compression.dll' | ForEach-Object { Join-Path $netfx $_ }
            Add-Type -TypeDefinition $Codigo -ReferencedAssemblies $refs -ErrorAction Stop
        }
    }
}
catch { Write-Host "No se pudo compilar el motor: $($_.Exception.Message)" -ForegroundColor Red; return }
$Motor = "MtMotor_$huella" -as [type]

$Fuerte = 'net/ccbluex/liquidbounce', 'meteordevelopment/meteorclient', 'net/wurstclient', 'dev/krypton', 'skid/krypton',
'org/chainlibs/module/impl/modules', 'me/zeroeightsix/kami', 'today/opai', 'wtf/moonlight', 'com/alan/clients',
'doomsdayclient', 'vape.gg', 'dqrkis.xyz', 'prestigeclient.vip', 'api.novaclient.lol', 'erouax/instavape'
$CheatClient = 'DoomsdayClient', 'Doomsday Client', 'Doomsday-Client', 'LiquidBounce', 'WurstClient',
'VapeClient', 'MeteorClient', 'RusherHack', 'RavenB4', 'RavenClient', 'RiseClient', 'TenacityClient',
'AstolfoClient', 'AugustusClient', 'NovolineClient', 'SigmaClient', 'FDPClient', 'BleachHack',
'Aristois', 'ImpactClient', 'FutureClient', 'PhobosClient', 'KonasClient', 'InertiaClient',
'ExhibitionClient', 'MoonClient', 'OpalClient', 'DripClient', 'SlinkyClient', 'BlackOutClient',
'ThunderHack', 'EarthHack', 'OringoClient', 'JigsawClient', 'AsteriaClient', 'PyroClient',
'AresClient', 'NightXClient', 'vape.gg', 'dqrkis.xyz', 'prestigeclient.vip', 'api.novaclient.lol',
'erouax/instavape'
$CheatClientMemoryStrong = @(
    'DoomsdayClient', 'Doomsday Client', 'Doomsday-Client', 'LiquidBounce', 'WurstClient',
    'VapeClient', 'MeteorClient', 'RusherHack', 'RavenB4', 'RavenClient',
    'RiseClient', 'TenacityClient', 'AstolfoClient', 'AugustusClient', 'NovolineClient', 'SigmaClient',
    'FDPClient', 'BleachHack', 'Aristois', 'ImpactClient', 'FutureClient', 'PhobosClient', 'KonasClient',
    'InertiaClient', 'ExhibitionClient', 'OpalClient', 'DripClient', 'SlinkyClient', 'BlackOutClient',
    'ThunderHack', 'EarthHack', 'OringoClient', 'JigsawClient', 'AsteriaClient', 'PyroClient', 'AresClient',
    'NightXClient', 'vape.gg', 'dqrkis.xyz', 'prestigeclient.vip', 'api.novaclient.lol', 'erouax/instavape'
)
$CheatModulo = 'KillAura', 'AimAssist', 'AimBot', 'SilentAim', 'TriggerBot', 'AutoClicker',
'AntiKnockback', 'NoKnockback', 'Hitbox', 'Backtrack', 'AutoCrystal', 'CrystalAura', 'AutoAnchor',
'AnchorAura', 'AutoTotem', 'TotemSwap', 'AutoArmor', 'AutoEat', 'AutoGapple', 'AutoPotion', 'AutoMace',
'MaceSwap', 'AutoBridge', 'SpeedHack', 'NoFall', 'NoSlow', 'Freecam', 'NoClip', 'ElytraFly',
'AutoElytra', 'InventoryMove', 'ChestStealer', 'XRay', 'PlayerESP', 'EntityESP', 'Tracers',
'StorageESP', 'FastPlace', 'FastMine', 'SpeedMine', 'FastUse', 'AntiBot', 'Disabler', 'FakeLag',
'PingSpoof', 'AutoLog', 'AutoRespawn', 'AutoFish', 'AutoRefill', 'FastBreak', 'AutoSoup',
'AutoWeapon', 'HitSelect', 'JumpReset', 'LegitAura', 'TargetStrafe', 'NoRotate', 'AntiVoid',
'BowAimbot', 'FastBow', 'AutoPearl', 'AutoWeb', 'AutoTrap', 'HoleFiller'
$Modulo = 'KillAura', 'AimAssist', 'AimBot', 'SilentAim', 'TriggerBot', 'AutoClicker', 'AutoCrystal', 'CrystalAura',
'AutoAnchor', 'AnchorMacro', 'AutoTotem', 'InventoryTotem', 'HoverTotem', 'AutoPot', 'AutoDoubleHand', 'MaceSwap',
'ShieldBreaker', 'ChestStealer', 'FakeLag', 'SelfDestruct', 'AutoHitCrystal', 'WalksyOptimizer', 'AutoDtap',
'AutoNethPot', 'AutoWeb', 'AnchorTweaks', 'AutoMace', 'StunSlam', 'PingSpoof', 'LegitTotem', 'SafeAnchor',
'DoubleAnchor', 'AutoBreach', 'BowAimbot', 'JumpReset', 'ScaffoldWalk'
$Tecnica = 'jnativehook', 'discord.com/api/webhooks', 'java/lang/ProcessBuilder', 'defineClass', 'java/net/URLClassLoader',
'deleteOnExit', 'getProtectionDomain', 'javax/crypto/Cipher', 'javax/crypto/spec/SecretKeySpec',
'dev/skidfuscator', 'me/itzsomebody/radon', 'com/licel/stringer', 'paramorphism', 'caesium', 'bozar',
'branchlock', 'zelix', 'stringer', 'jnic', 'ZKMFLOW', 'hwid', 'keyauth', 'license key'
$reglas = @($Fuerte | ForEach-Object { "FUERTE|$_" }) + @($Modulo | ForEach-Object { "MODULO|$_" }) +
@($CheatClient | ForEach-Object { "CHEATCLIENT|$_" }) + @($CheatModulo | ForEach-Object { "CHEATMODULE|$_" }) +
@($Tecnica | ForEach-Object { "TECNICA|$_" })
foreach ($signature in $externalSignatures) {
    if ($signature.Type -eq 'class') { $reglas += "$($signature.RuleId)|$($signature.Value)" }
    elseif ($signature.Type -in 'text', 'domain') { $reglas += "$($signature.RuleId)|$($signature.Value)" }
    elseif ($signature.Type -eq 'hex') { $reglas += "$($signature.RuleId)|hex:$($signature.Value)" }
}
$Motor::Compilar([string[]]$reglas)

$reloj = [Diagnostics.Stopwatch]::StartNew()
Show-Banner
$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) {
    Write-Bar '[!] Sin administrador: modulos, memoria y accesos pueden quedar sin revisar' 'Yellow'
    $script:Omitido.Add('Sin privilegios de administrador: modulos, memoria y accesos pueden quedar sin revisar')
}

$carpetas = New-Object System.Collections.Generic.List[string]
$extra = New-Object System.Collections.Generic.List[object]
$gameDirs = New-Object System.Collections.Generic.List[string]

Show-Header '01' 'MINECRAFT PROCESS'
$interactive = $false
try { $null = $Host.UI.RawUI; $interactive = $true } catch {}
$javaProcesos = @()
try { $javaProcesos = @(Get-CimInstance Win32_Process -Filter "Name='javaw.exe' OR Name='java.exe'" -ErrorAction Stop) }
catch { $script:Omitido.Add('No se pudo consultar Win32_Process; no se analizaron procesos JVM') }
$candidatosMinecraft = @(
    foreach ($proceso in $javaProcesos) {
        $candidato = Get-MinecraftCandidate $proceso
        if ($candidato) { $candidato }
    }
)
$modoAuto = -not [bool]$Carpeta
if (-not $Carpeta -and $interactive) {
    $modo = (Read-Host '  [A] Auto-detect Minecraft  [M] Enter a folder path (Enter = A)').Trim().ToUpperInvariant()
    if ($modo -eq 'M') {
        $entrada = (Read-Host '  Mods folder path').Trim().Trim('"')
        if ($entrada) {
            $Carpeta = $entrada
            $modoAuto = $false
        }
    }
    elseif ($modo -and $modo -ne 'A') {
        Write-Bar 'Option not recognized; automatic detection will be used.' 'Yellow'
    }
}
if ($Carpeta) {
    $carpetas.Add($Carpeta)
    try {
        $carpetaCompleta = [IO.Path]::GetFullPath($Carpeta).TrimEnd('\', '/')
        if ([IO.Path]::GetFileName($carpetaCompleta) -ieq 'mods') {
            $gameDirs.Add([IO.Path]::GetDirectoryName($carpetaCompleta))
        }
    }
    catch {}
}

$javas = @()
if ($modoAuto -and $candidatosMinecraft.Count -eq 0 -and $interactive) {
    Write-Bar 'No running Minecraft instance was identified.' 'Yellow'
    $entrada = (Read-Host '  Enter a mods folder path (Enter = search known profiles)').Trim().Trim('"')
    if ($entrada) { $Carpeta = $entrada; $carpetas.Add($Carpeta); $modoAuto = $false }
}

if ($candidatosMinecraft.Count) {
    $candidatoElegido = $null
    if ($Carpeta -and $candidatosMinecraft.Count -gt 1) {
        $folderFull = ''
        try {
            $folderFull = [IO.Path]::GetFullPath($Carpeta).TrimEnd('\', '/')
            if ([IO.Path]::GetFileName($folderFull) -ieq 'mods') { $folderFull = [IO.Path]::GetDirectoryName($folderFull).TrimEnd('\', '/') }
        }
        catch {}
        $coincidentes = @($candidatosMinecraft | Where-Object { $_.GameDir -and $_.GameDir.TrimEnd('\', '/') -ieq $folderFull })
        if ($coincidentes.Count -eq 1) { $candidatoElegido = $coincidentes[0] }
    }
    if (-not $candidatoElegido) { $candidatoElegido = Select-MinecraftProcess $candidatosMinecraft }
    if ($candidatoElegido) {
        $javas = @($candidatoElegido)
        if (-not $Carpeta -and $candidatoElegido.GameDir) { $carpetas.Add((Join-Path $candidatoElegido.GameDir 'mods')) }
        if ($candidatoElegido.GameDir) { $gameDirs.Add($candidatoElegido.GameDir) }
        Write-Field 'Minecraft seleccionado' "$($candidatoElegido.Name) PID $($candidatoElegido.ProcessId)"
        Write-Bar "Identificado por: $($candidatoElegido.IdentificadoPor)" 'Gray'
    }
    else { $script:Omitido.Add('No se eligio una instancia Minecraft; JVM, modulos y memoria no se analizaron') }
}
elseif ($javaProcesos.Count) {
    Write-Bar 'Java processes were found, but none had sufficient Minecraft indicators; they will not be inspected.' 'Yellow'
    $script:Omitido.Add('No se identifico proceso Minecraft; JVM, modulos y memoria no analizados')
}
else {
    Write-Bar 'No accessible Java process was found; process, module, and memory checks are unavailable.' 'Yellow'
    $script:Omitido.Add('No se detecto proceso Java accesible')
}

$inicio = if ($javas.Count) { $javas[0].CreationDate } else { $null }
$patronJvm = '(?i)"?-(javaagent:|agentpath:|agentlib:|Xbootclasspath|XX:VMOptionsFile|Dfabric\.addMods|Dfabric\.modsFolder|Dloader\.addMods|XX:\+EnableDynamicAgentLoading)(?:"[^"]*"|[^\s"])*"?'
foreach ($j in $javas) {
    $cmd = [string]$j.CommandLine
    Write-Field "$($j.Name) PID $($j.ProcessId)" "inicio $($j.CreationDate)"
    if (-not $cmd) { $script:Omitido.Add("Linea de comandos del PID $($j.ProcessId)"); continue }
    if ($j.GameDir) { $gameDirs.Add($j.GameDir) }
    $textos = @($cmd)
    foreach ($m in [regex]::Matches($cmd, '(?<=\s)"?@([^"\s]+)')) {
        $af = $m.Groups[1].Value
        if (Test-Path -LiteralPath $af -PathType Leaf) { $textos += (Get-Content -LiteralPath $af -Raw); Add-Hallazgo AMARILLO JVM $af 'argumentos cargados desde un @argfile' }
        else { $script:Omitido.Add("argfile no encontrado: $af") }
    }
    foreach ($t in $textos) {
        foreach ($m in [regex]::Matches([string]$t, $patronJvm)) {
            $a = $m.Value.Replace('"', '')
            $nivel = if ($a -match '(?i)javaagent|agentpath|addMods|Xbootclasspath') { 'AMARILLO' } else { 'INFO' }
            Add-Hallazgo $nivel JVM (Protect-Texto $a) 'argumento que agrega o permite codigo; verificar que sea del launcher' $j.CreationDate
            if ($a -match '(?i)^-javaagent:([^=]+)') {
                $extra.Add([pscustomobject]@{ Path = $Matches[1]; Source = 'Referencia JVM: -javaagent' })
            }
            if ($a -match '(?i)addMods[^=]*=(.+)$') {
                $Matches[1] -split ';' | ForEach-Object {
                    $extra.Add([pscustomobject]@{ Path = $_.Trim().Trim('"').TrimStart('@'); Source = 'Referencia JVM: addMods' })
                }
            }
        }
    }
    if ($cmd -match '(?:-cp|-classpath)\s+(?:"([^"]+)"|(\S+))') {
        "$($Matches[1])$($Matches[2])" -split ';' | Where-Object { $_ -like '*.jar' } |
        ForEach-Object {
            $cpJar = $_.Trim().Trim('"')
            $managedPathKind = Get-ManagedRuntimePathKind $cpJar $javas
            $classpathSource = if ($managedPathKind) {
                "Referencia JVM: classpath; managed path: $managedPathKind"
            }
            else { 'Referencia JVM: classpath' }
            $extra.Add([pscustomobject]@{ Path = $cpJar; Source = $classpathSource })
            if (-not $managedPathKind -and $cpJar -notmatch '(?i)\\(libraries|versions)\\') {
                Add-Hallazgo AMARILLO JVM $cpJar 'jar en el classpath fuera de libraries y versions; referenciado no significa que todas sus clases se cargaron'
            }
        }
    }
}
foreach ($v in 'JAVA_TOOL_OPTIONS', '_JAVA_OPTIONS', 'JDK_JAVA_OPTIONS') {
    foreach ($ambito in 'Process', 'User', 'Machine') {
        $val = [Environment]::GetEnvironmentVariable($v, $ambito)
        if ($val) { Add-Hallazgo AMARILLO JVM "$v ($ambito)" (Protect-Texto $val); break }
    }
}

if (-not $Carpeta) {
    foreach ($g in $gameDirs) { $carpetas.Add((Join-Path $g 'mods')) }
    if (-not $carpetas.Count) {
        "$env:APPDATA\.minecraft\mods", "$env:USERPROFILE\curseforge\minecraft\Instances\*\mods",
        "$env:APPDATA\ModrinthApp\profiles\*\mods", "$env:APPDATA\PrismLauncher\instances\*\*minecraft\mods",
        "$env:APPDATA\ATLauncher\instances\*\mods" | ForEach-Object {
            Get-Item -Path $_ -Force -ErrorAction SilentlyContinue | ForEach-Object { $carpetas.Add($_.FullName) }
        }
    }
}

Show-Header '02' 'INSTALLED MODS'
$lista = New-Object System.Collections.Generic.List[string]
$enMods = @{}
$script:JarSources = @{}
function Add-JarCandidate([string]$Path, [string]$Source) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return }
    try {
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
        if ($item.PSIsContainer) { return }
        $fullPath = $item.FullName
        if (-not $script:JarSources.ContainsKey($fullPath)) {
            $script:JarSources[$fullPath] = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        }
        [void]$script:JarSources[$fullPath].Add($Source)
        $lista.Add($fullPath)
    }
    catch {
        $script:Omitido.Add("No se pudo agregar al analisis $Path ($Source): $($_.Exception.GetBaseException().Message)")
    }
}
foreach ($c in ($carpetas | Select-Object -Unique)) {
    if (-not (Test-Path -LiteralPath $c -PathType Container)) { Write-Bar "Folder not found: $c" 'Yellow'; continue }
    Write-Bar "Folder: $c" 'Cyan'
    foreach ($f in (Get-ChildItem -LiteralPath $c -File -Recurse -Force -ErrorAction SilentlyContinue)) {
        $cab = $false
        if ($f.Extension -notin '.jar', '.disabled', '.zip') {
            try {
                $s = [IO.File]::Open($f.FullName, 'Open', 'Read', 'ReadWrite')
                try { $cab = ($s.ReadByte() -eq 0x50 -and $s.ReadByte() -eq 0x4B) } finally { $s.Dispose() }
            }
            catch { $script:Omitido.Add($f.FullName) }
            if (-not $cab) { continue }
            Add-Hallazgo AMARILLO ARCHIVO $f.FullName 'es un ZIP/JAR con otra extension'
        }
        $managedPathKind = Get-ManagedRuntimePathKind $f.FullName $javas
        if ($managedPathKind) {
            Add-JarCandidate $f.FullName "Launcher/runtime-managed path: $managedPathKind (not an installed mod)"
        }
        else {
            Add-JarCandidate $f.FullName 'Presente en carpeta mods (carga no confirmada)'
            $enMods[$f.FullName] = $true
        }
        if ($f.Attributes -match 'Hidden|System') { Add-Hallazgo AMARILLO ARCHIVO $f.FullName "atributos: $($f.Attributes)" }
        Get-Item -LiteralPath $f.FullName -Stream * -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Stream -notin ':$DATA', 'Zone.Identifier' } |
        ForEach-Object { Add-Hallazgo AMARILLO ADS "$($f.FullName):$($_.Stream)" "flujo alternativo de $($_.Length) bytes" }
    }
}
foreach ($e in $extra) {
    $managedPathKind = Get-ManagedRuntimePathKind ([string]$e.Path) $javas
    $source = if ($managedPathKind -and $e.Source -notmatch 'managed path:') {
        "$($e.Source); managed path: $managedPathKind"
    }
    else { $e.Source }
    if (Test-Path -LiteralPath $e.Path -PathType Leaf) { Add-JarCandidate $e.Path $source }
    else { $script:Omitido.Add("Referenciado por Java y no encontrado como archivo: $($e.Path) [$($e.Source)]") }
}
if ($Profundo) {
    $deepRoots = New-Object System.Collections.Generic.List[string]
    foreach ($root in @($env:USERPROFILE, (Join-Path $env:SystemDrive '$Recycle.Bin'))) {
        if ($root -and (Test-Path -LiteralPath $root -PathType Container)) { $deepRoots.Add($root) }
    }
    try {
        Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2' -ErrorAction Stop |
        Where-Object DeviceID | ForEach-Object {
            if (Test-Path -LiteralPath $_.DeviceID -PathType Container) { $deepRoots.Add($_.DeviceID) }
        }
    }
    catch { $script:Omitido.Add("Removable drives could not be enumerated: $($_.Exception.GetBaseException().Message)") }
    foreach ($root in @($deepRoots | Select-Object -Unique)) {
        try {
            $scanErrors = @()
            $deepFiles = @(Get-ChildItem -LiteralPath $root -File -Recurse -Force -ErrorAction SilentlyContinue -ErrorVariable scanErrors)
            foreach ($scanError in $scanErrors) {
                $script:Omitido.Add("Deep scan could not enumerate a location under $root`: $($scanError.Exception.GetBaseException().Message)")
            }
            for ($fileIndex = 0; $fileIndex -lt $deepFiles.Count; $fileIndex++) {
                $file = $deepFiles[$fileIndex]
                if ($deepFiles.Count) {
                    $percent = [int](100 * ($fileIndex + 1) / $deepFiles.Count)
                    Write-Progress -Activity 'Deep archive discovery' -Status $file.FullName -PercentComplete $percent
                }
                $candidate = $file.Extension -in '.jar', '.zip', '.disabled'
                if (-not $candidate -and $file.Length -ge 4) {
                    try {
                        $stream = [IO.File]::Open($file.FullName, 'Open', 'Read', 'ReadWrite')
                        try {
                            $header = New-Object byte[] 4
                            $read = $stream.Read($header, 0, $header.Length)
                            $candidate = $read -eq 4 -and $header[0] -eq 0x50 -and $header[1] -eq 0x4B
                        }
                        finally { $stream.Dispose() }
                    }
                    catch { $script:Omitido.Add("Deep scan could not read header: $($file.FullName)") }
                }
                if ($candidate) {
                    if ($file.Extension -notin '.jar', '.zip', '.disabled') {
                        Add-Hallazgo AMARILLO ARCHIVO $file.FullName 'ZIP signature PK found under an unexpected extension'
                    }
                    Add-JarCandidate $file.FullName 'Deep scan by location or PK archive header (presence, not confirmed loading)'
                }
            }
            Write-Progress -Activity 'Deep archive discovery' -Completed
        }
        catch { $script:Omitido.Add("Deep scan could not enumerate $root`: $($_.Exception.GetBaseException().Message)") }
    }
}
try {
    $volumenes = @{}
    Get-CimInstance Win32_Volume -ErrorAction Stop | Where-Object DriveLetter | ForEach-Object { $volumenes['{0:x8}' -f [uint32]$_.SerialNumber] = $_.DriveLetter }
    $rutasJVM = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($e in $extra) {
        try { [void]$rutasJVM.Add([IO.Path]::GetFullPath($e.Path)) } catch {}
    }
    $rutasPrefetchVistas = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    $disfrazados = 0
    $prefetchDuplicados = 0
    $allPrefetchFiles = @(Get-ChildItem "$env:SystemRoot\Prefetch\*.pf" -Force -ErrorAction Stop)
    $prefetchRuleSignatures = @($externalSignatures | Where-Object Type -in 'file', 'folder')
    if (-not $prefetchRuleSignatures.Count) {
        $script:Omitido.Add('Non-Java Prefetch history was not matched: no sourced file/folder indicators were configured')
        $prefetchFiles = @($allPrefetchFiles | Where-Object Name -match '(?i)^JAVA(?:W)?\.EXE-')
    }
    else {
        $prefetchFiles = $allPrefetchFiles
    }
    foreach ($pf in $prefetchFiles) {
        try {
            $isJavaPrefetch = $pf.Name -match '(?i)^JAVA(?:W)?\.EXE-'
            $d = $Motor::Prefetch($pf.FullName)
            $off = [BitConverter]::ToInt32($d, 100); $len = [BitConverter]::ToInt32($d, 104)
            foreach ($ref in [Text.Encoding]::Unicode.GetString($d, $off, $len).Split([char]0)) {
                if ($ref -notmatch '^\\VOLUME\{[0-9a-f]+-([0-9a-f]{8})\}(\\.+)$') { continue }
                $unidad = $volumenes[$Matches[1].ToLower()]; $resto = $Matches[2]
                if (-not $unidad -or ($isJavaPrefetch -and $resto -like '\WINDOWS\*')) { continue }
                $ruta = $unidad + $resto
                try { $rutaNormalizada = [IO.Path]::GetFullPath($ruta) } catch { $rutaNormalizada = $ruta }
                if ($isJavaPrefetch) {
                    if (-not $rutasPrefetchVistas.Add($rutaNormalizada)) { $prefetchDuplicados++; continue }
                    if ($rutasJVM.Contains($rutaNormalizada)) { $prefetchDuplicados++; continue }
                    if (-not $rutaNormalizada.EndsWith('.jar', [StringComparison]::OrdinalIgnoreCase)) { continue }
                    $info = Get-Item -LiteralPath $ruta -Force -ErrorAction SilentlyContinue
                    if (-not $info) {
                        Add-Hallazgo AMARILLO PREFETCH_JAVA $ruta "Java Prefetch retains a historical reference to a missing JAR; it does not confirm Minecraft instance or class loading ($($pf.Name))" $pf.LastWriteTime
                        continue
                    }
                    if ($info.PSIsContainer -or $info.Length -gt 200MB -or $info.Length -lt 4) { continue }
                    try {
                        $fs = [IO.File]::Open($info.FullName, 'Open', 'Read', 'ReadWrite')
                        try { $esZip = ($fs.ReadByte() -eq 0x50 -and $fs.ReadByte() -eq 0x4B) } finally { $fs.Dispose() }
                        if ($esZip) {
                            Add-JarCandidate $info.FullName 'Java Prefetch (historical path reference; PID not confirmed)'
                            $disfrazados++
                        }
                    }
                    catch { $script:Omitido.Add("Could not read Prefetch-referenced path: $ruta") }
                    continue
                }
                if (-not $prefetchRuleSignatures.Count) { continue }
                foreach ($signature in $prefetchRuleSignatures) {
                    $matchesRule = if ($signature.Type -eq 'file') {
                        [IO.Path]::GetFileName($ruta) -ieq [string]$signature.Value
                    }
                    else {
                        $folder = ([string]$signature.Value).TrimEnd('\', '/')
                        $rutaNormalizada.Equals($folder, [StringComparison]::OrdinalIgnoreCase) -or
                        $rutaNormalizada.StartsWith($folder + '\', [StringComparison]::OrdinalIgnoreCase)
                    }
                    if (-not $matchesRule) { continue }
                    $sourceText = "Prefetch $($pf.Name); historical path reference; rule source: $($signature.Source)"
                    $evidenceText = "Path $ruta matched the $($signature.Type) indicator for $($signature.Client)"
                    Add-Hallazgo AMARILLO WINDOWS_TRACE $ruta "$evidenceText; $sourceText" $pf.LastWriteTime
                    $script:WindowsClientEvidence.Add([pscustomobject]@{
                            Client = [string]$signature.Client; Evidence = $evidenceText; Source = $sourceText
                            Tested = [bool]$signature.Tested; Weight = [int]$signature.Weight; Level = 'AMARILLO'
                        })
                }
            }
        }
        catch { $script:Omitido.Add("Prefetch $($pf.Name): $($_.Exception.GetBaseException().Message)") }
    }
    Write-Bar "Prefetch: scanned $($prefetchFiles.Count) entries; $disfrazados Java ZIP/JAR references added; $prefetchDuplicados duplicates or JVM-referenced files skipped" 'Gray' -Always
}
catch { $script:Omitido.Add('Prefetch de Java (requiere administrador)') }

$rutas = [string[]]@($lista | Select-Object -Unique)
Write-Bar "Analyzing $($rutas.Count) files..." 'Cyan' -Always
$jars = @(); if ($rutas.Count) { $jars = @($Motor::Escanear($rutas)) }
$arbolJars = New-Object System.Collections.Generic.List[object]
function Add-JarTree($Jar, $Destination) {
    $Destination.Add($Jar)
    foreach ($dependencia in $Jar.Dependencias) { Add-JarTree $dependencia $Destination }
}
foreach ($jarRaiz in $jars) { Add-JarTree $jarRaiz $arbolJars }
$jars = @($arbolJars.ToArray())
foreach ($jar in $jars) { $Motor::ValidarMetadatos($jar) }

$script:LoggedModIds = @{}
$script:LogEvents = New-Object System.Collections.Generic.List[object]
$logSeen = @{}
if (-not $gameDirs.Count) { $gameDirs.Add("$env:APPDATA\.minecraft") }
foreach ($g in ($gameDirs | Select-Object -Unique)) {
    $log = Join-Path $g 'logs\latest.log'
    if (-not (Test-Path -LiteralPath $log -PathType Leaf)) { continue }
    try {
        $logTime = (Get-Item -LiteralPath $log -ErrorAction Stop).LastWriteTime
        foreach ($line in (Get-Content -LiteralPath $log -ErrorAction Stop)) {
            if ($line -match '^\t- ([a-z0-9_\-]+) ') {
                $id = $Matches[1]
                $key = $id.ToLowerInvariant()
                if (-not $script:LoggedModIds.ContainsKey($key)) {
                    $script:LoggedModIds[$key] = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
                }
                [void]$script:LoggedModIds[$key].Add($log)
                if (-not $logSeen.ContainsKey("$key|$log")) {
                    $logSeen["$key|$log"] = $true
                    $script:LogEvents.Add([pscustomobject]@{ ModId = $id; Ruta = $log; Hora = $logTime })
                }
            }
        }
    }
    catch { $script:Omitido.Add("No se pudo revisar latest.log $log ($($_.Exception.GetBaseException().Message))") }
}

$verificados = @{}; $consultaOk = $false
if (-not $SinInternet -and $jars.Count) {
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $hashes = @($jars | Where-Object { $_.Sha1 } | ForEach-Object { $_.Sha1 } | Select-Object -Unique)
        for ($i = 0; $i -lt $hashes.Count; $i += 100) {
            $lote = @($hashes[$i..([Math]::Min($i + 99, $hashes.Count - 1))])
            $body = @{ hashes = $lote; algorithm = 'sha1' } | ConvertTo-Json
            $resp = Invoke-RestMethod -Method Post -Uri 'https://api.modrinth.com/v2/version_files' -Body $body -ContentType 'application/json' -UserAgent 'TraceForensics/ModTrace' -TimeoutSec 30
            foreach ($p in $resp.PSObject.Properties) { $verificados[$p.Name] = "Modrinth proyecto $($p.Value.project_id)" }
        }
        $consultaOk = $true
    }
    catch { $script:Omitido.Add("Modrinth: $($_.Exception.Message)"); Write-Bar '[!] No se pudo consultar Modrinth' 'Yellow' }
    if ($Megabase) {
        foreach ($h in ($jars | Where-Object { $_.Sha1 -and -not $verificados.ContainsKey($_.Sha1) } | ForEach-Object { $_.Sha1 })) {
            try {
                $x = Invoke-RestMethod -Uri "https://megabase.vercel.app/api/query?hash=$h" -TimeoutSec 15
                if (-not $x.error -and $x.data.name) { $verificados[$h] = "Megabase (terceros): $($x.data.name)" }
            }
            catch { $script:Omitido.Add("Megabase: $h") }
        }
    }
}

$conocidos = 'sodium', 'lithium', 'iris', 'fabric-api', 'modmenu', 'entityculling', 'ferritecore', 'immediatelyfast'
$resumen = @{
    VerificadosModrinth = 0; ReferenciasTerceros = 0; Desconocidos = 0; Sospechosos = 0
    ModulosMultiple = 0; NoAnalizados = 0; Cifrados = 0
    ReferenciadosJVM = 0; MencionadosEnLog = 0; PrefetchHistorico = 0; SoloPresentesEnMods = 0
}
$tabla = New-Object System.Collections.Generic.List[object]
$script:CodigoDetectado = New-Object System.Collections.Generic.List[object]
$script:JarEvidence = New-Object System.Collections.Generic.List[object]
$script:MemoryClientMarkers = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
foreach ($r in $jars) {
    $sourceRoot = $r.Ruta
    if ($r.EsAnidado) { $sourceRoot = $r.Contenedor }
    while ($sourceRoot -and -not $script:JarSources.ContainsKey($sourceRoot) -and $sourceRoot.Contains(' > ')) {
        $sourceRoot = $sourceRoot.Substring(0, $sourceRoot.LastIndexOf(' > '))
    }
    $sourceEvidence = New-Object System.Collections.Generic.List[string]
    $managedPathKind = Get-ManagedRuntimePathKind $sourceRoot $javas
    if ($managedPathKind) {
        $sourceEvidence.Add("Launcher/runtime-managed path: $managedPathKind; not counted as an installed mod; content and hashes are still analyzed")
    }
    if ($sourceRoot -and $script:JarSources.ContainsKey($sourceRoot)) {
        foreach ($source in $script:JarSources[$sourceRoot]) { $sourceEvidence.Add($source) }
    }
    if ($r.EsAnidado) { $sourceEvidence.Add("Dependencia incrustada dentro de $($r.Contenedor)") }
    $loggedAt = @()
    if ($r.ModId -and $script:LoggedModIds.ContainsKey($r.ModId.ToLowerInvariant())) {
        foreach ($logPath in $script:LoggedModIds[$r.ModId.ToLowerInvariant()]) {
            $sourceEvidence.Add("latest.log menciona Mod ID '$($r.ModId)' en $logPath; no confirma que este JAR exacto se cargo")
            $loggedAt += $logPath
        }
    }
    $sourceEvidence = @($sourceEvidence | Select-Object -Unique)
    $hasJvmReference = @($sourceEvidence | Where-Object { $_ -like 'Referencia JVM:*' }).Count -gt 0
    $hasPrefetchReference = @($sourceEvidence | Where-Object { $_ -like 'Prefetch Java*' }).Count -gt 0
    $hasModsPresence = @($sourceEvidence | Where-Object { $_ -like 'Presente en carpeta mods*' }).Count -gt 0
    $hasDeepPresence = @($sourceEvidence | Where-Object { $_ -like 'Busqueda profunda*' }).Count -gt 0
    if ($hasJvmReference) {
        $vinculoJava = 'REFERENCIADO_POR_ARGUMENTOS_JVM (no confirma carga de clases)'
        $resumen.ReferenciadosJVM++
    }
    elseif ($loggedAt.Count) {
        $vinculoJava = 'MENCIONADO_EN_LATEST_LOG (Mod ID; ruta/hash no confirmados)'
        $resumen.MencionadosEnLog++
    }
    elseif ($hasPrefetchReference) {
        $vinculoJava = 'PREFETCH_JAVA_HISTORICO (PID/instancia no confirmados)'
        $resumen.PrefetchHistorico++
    }
    elseif ($hasModsPresence) {
        $vinculoJava = 'PRESENTE_EN_MODS (carga no confirmada)'
        $resumen.SoloPresentesEnMods++
    }
    elseif ($hasDeepPresence) { $vinculoJava = 'ENCONTRADO_POR_BUSQUEDA_PROFUNDA (carga no confirmada)' }
    else { $vinculoJava = 'SIN_VINCULO_DE_CARGA_CONFIRMADO' }

    $ver = $r.Sha1 -and $verificados.ContainsKey($r.Sha1)
    $verificador = if ($ver) { [string]$verificados[$r.Sha1] } else { '' }
    $verificadoModrinth = $verificador -like 'Modrinth proyecto *'
    $referenciaTerceros = $verificador -like 'Megabase (terceros): *'
    $fuertes = @(); $mods = @(); $modNames = @(); $tec = @{}
    $cheatHits = New-Object System.Collections.Generic.List[string]
    $clientHints = New-Object System.Collections.Generic.List[string]
    $clientNameOnlyHints = New-Object System.Collections.Generic.List[string]
    $pathRules = @{}
    foreach ($h in $r.PathHits) {
        $p = $h.Split([char[]]'|', 3)
        if ($p.Count -ge 2) { $pathRules["$($p[0])|$($p[1])"] = $true }
    }
    $hitsParaClasificar = @(
        foreach ($h in $r.Hits) {
            $p = $h.Split([char[]]'|', 3)
            if ($p.Count -ge 3 -and $p[2] -notmatch '(?i)\.class(?:$|\s)') { $h }
        }
    ) + @($r.ClassNameHits) + @($r.MethodHits) + @($r.StringHits)
    $strongSignatureCorroborated = Test-StrongJarCorroboration $r.ClassNameHits
    $independentModulePaths = @(
        foreach ($h in $r.ClassNameHits) {
            $p = $h.Split([char[]]'|', 3)
            if ($p.Count -ge 3 -and $p[0] -in 'MODULO', 'CHEATMODULE' -and
                (Test-ExactModuleClass $p[2] $p[1])) {
                [regex]::Replace($p[2], '(?i)\s+\[nombre de clase/paquete\]$', '')
            }
        }
    ) | Select-Object -Unique
    $independentModulePaths = @($independentModulePaths | Select-Object -Unique)
    foreach ($h in $hitsParaClasificar) {
        $p = $h.Split([char[]]'|', 3)
        $esNombreClase = $p.Count -ge 3 -and $p[2] -match '(?i)\.class\s+\[nombre de clase/paquete\]$'
        $esManifiesto = $p.Count -ge 3 -and $p[2] -match '(?i)(?:^| > )(?:fabric\.mod\.json|quilt\.mod\.json|META-INF/mods\.toml|mcmod\.info)$'
        if ($verificadoModrinth -and $p[0] -notin 'CHEATCLIENT', 'CHEATMODULE') { continue }
        if ($p[0] -eq 'CHEATCLIENT') {
            if (($esNombreClase -and (Test-ExactClassToken $p[2] $p[1])) -or $esManifiesto) {
                $clientHints.Add("$($p[1]) en $($p[2])")
            }
        }
        elseif ($p[0] -eq 'CHEATMODULE') {
            if (Test-ExactModuleClass $p[2] $p[1]) {
                $mods += "$($p[1]) en $($p[2])"
                $modNames += $p[1]
            }
        }
        elseif ($p[0] -eq 'FUERTE' -and (Test-ExactClassPackage $p[2] $p[1])) { $fuertes += "$($p[1]) en $($p[2])" }
        elseif ($p[0] -eq 'MODULO' -and (Test-ExactModuleClass $p[2] $p[1])) {
            $mods += "$($p[1]) en $($p[2])"; $modNames += $p[1]
        }
        elseif ($p[0] -eq 'TECNICA') { $tec[$p[1]] = $p[2] }
        if ($p.Count -ge 3 -and $p[0] -in 'FUERTE', 'MODULO', 'TECNICA', 'CHEATCLIENT', 'CHEATMODULE') {
            if ($esNombreClase -and (
                    ($p[0] -eq 'FUERTE' -and -not (Test-ExactClassPackage $p[2] $p[1])) -or
                    ($p[0] -in 'MODULO', 'CHEATMODULE' -and -not (Test-ExactModuleClass $p[2] $p[1])) -or
                    ($p[0] -eq 'CHEATCLIENT' -and -not (Test-ExactClassToken $p[2] $p[1]))
                )) { continue }
            $extensionEntrada = ''
            if ([string]$p[2] -match '(?i)(\.[a-z0-9]{1,12})(?:\s+\(fullwidth\))?$') {
                $extensionEntrada = $Matches[1].ToLowerInvariant()
            }
            if ($p[2] -match '(?i)\[nombre de clase/paquete\]$') { $origenCoincidencia = 'nombre interno de clase/paquete (constant pool)' }
            elseif ($p[2] -match '(?i)\[nombre de metodo\]$') { $origenCoincidencia = 'nombre de metodo (constant pool)' }
            elseif ($p[2] -match '(?i)\[constante de texto\]$') { $origenCoincidencia = 'constante de texto (constant pool)' }
            elseif ($pathRules.ContainsKey("$($p[0])|$($p[1])")) { $origenCoincidencia = 'nombre de entrada ZIP' }
            elseif ($extensionEntrada -eq '.class') { $origenCoincidencia = 'bytes de .class (constant pool/bytecode; sin descompilar)' }
            elseif ($extensionEntrada -in '.java', '.kt', '.scala', '.groovy', '.json', '.toml', '.properties', '.xml', '.txt', '.yml', '.yaml') {
                $origenCoincidencia = "contenido del archivo $extensionEntrada"
            }
            else { $origenCoincidencia = if ($extensionEntrada) { "bytes del recurso $extensionEntrada" } else { 'bytes del recurso sin extension' } }
            $script:CodigoDetectado.Add([pscustomobject]@{
                    Ruta               = $r.Ruta
                    ModId              = $r.ModId
                    Tipo               = $p[0]
                    Indicador          = $p[1]
                    Ubicacion          = $p[2]
                    OrigenCoincidencia = $origenCoincidencia
                    HashModrinth       = [bool]$verificadoModrinth
                    ReferenciaTerceros = [bool]$referenciaTerceros
                })
        }
    }
    $rutaParaNombre = if ($r.EsAnidado) { ($r.Ruta -split ' > ')[-1] } else { $r.Ruta }
    $nombreExterno = [IO.Path]::GetFileNameWithoutExtension($rutaParaNombre)
    foreach ($clienteCheat in $CheatClient) {
        if ($clienteCheat -match '(?i)^Doomsday') { continue }
        if ([regex]::IsMatch($nombreExterno, '(?i)(?<![\p{L}\p{N}])' + [regex]::Escape($clienteCheat) + '(?![\p{L}\p{N}])')) {
            $clientNameOnlyHints.Add("$clienteCheat en nombre del archivo")
        }
    }
    $customSignatureMatches = New-Object System.Collections.Generic.List[object]
    $customMatchKeys = @{}
    foreach ($h in @($r.Hits) + @($r.ClassNameHits)) {
        $p = $h.Split([char[]]'|', 3)
        if ($p.Count -lt 3 -or -not $externalSignatureMap.ContainsKey($p[0])) { continue }
        $signature = $externalSignatureMap[$p[0]]
        if ($signature.Type -notin 'text', 'domain', 'class') { continue }
        if ($signature.Type -eq 'class' -and $p[2] -notmatch '(?i)\.class\s+\[nombre de clase/paquete\]$') { continue }
        if ($signature.Type -eq 'text' -and $p[2] -notmatch '(?i)\.class\s+\[raw bytes\]$') { continue }
        if ($signature.Type -in 'text', 'domain' -and $p[2] -notmatch '(?i)\[raw bytes\]$') { continue }
        $matchKey = "$($signature.RuleId)|$($p[2])"
        if (-not $customMatchKeys.ContainsKey($matchKey)) {
            $customMatchKeys[$matchKey] = $true
            $customSignatureMatches.Add([pscustomobject]@{ Signature = $signature; Location = $p[2] })
        }
    }
    foreach ($h in $r.SignatureHits) {
        $p = $h.Split([char[]]'|', 2)
        if ($p.Count -lt 2 -or -not $externalSignatureMap.ContainsKey($p[0])) { continue }
        $signature = $externalSignatureMap[$p[0]]
        $matchKey = "$($signature.RuleId)|$($p[1])"
        if (-not $customMatchKeys.ContainsKey($matchKey)) {
            $customMatchKeys[$matchKey] = $true
            $customSignatureMatches.Add([pscustomobject]@{ Signature = $signature; Location = $p[1] })
        }
    }
    foreach ($signature in $externalSignatures) {
        $matched = $false
        $location = ''
        switch ($signature.Type) {
            'file' {
                $leafPath = [string](($r.Ruta -split ' > ')[-1])
                $matched = [IO.Path]::GetFileName($leafPath) -ieq $signature.Value
                $location = $r.Ruta
            }
            'folder' {
                $folderValue = [string]$signature.Value
                $fullPath = [string]$r.Ruta
                $matched = $fullPath.Equals($folderValue, [StringComparison]::OrdinalIgnoreCase) -or
                $fullPath.StartsWith($folderValue.TrimEnd('\', '/') + '\', [StringComparison]::OrdinalIgnoreCase)
                $location = $r.Ruta
            }
            'hash' {
                $matched = $r.Sha1 -ieq $signature.Value -or $r.Sha256 -ieq $signature.Value
                $location = $r.Ruta
            }
        }
        if ($matched) {
            $matchKey = "$($signature.RuleId)|$location"
            if (-not $customMatchKeys.ContainsKey($matchKey)) {
                $customMatchKeys[$matchKey] = $true
                $customSignatureMatches.Add([pscustomobject]@{ Signature = $signature; Location = $location })
            }
        }
    }
    $clientHints = @($clientHints | Select-Object -Unique)
    $clientNameOnlyHints = @($clientNameOnlyHints | Select-Object -Unique)
    $mods = @($mods | Select-Object -Unique)
    $modNames = @($modNames | Select-Object -Unique)
    $modulosMultiples = $modNames.Count -ge 3
    $zona = $null
    $z = Get-Content -LiteralPath $r.Ruta -Stream Zone.Identifier -ErrorAction SilentlyContinue
    if (($z -join "`n") -match '(?m)^HostUrl=(\S+)') { $zona = $Matches[1] -replace '\?.*$', '' }

    $motivos = @(); $nivel = $null; $hashNoVerificadoAislado = $false
    if ($fuertes.Count) {
        $nivel = if ($strongSignatureCorroborated) { 'ROJO' } else { 'AMARILLO' }
        $motivos += "namespace asociado a cliente en nombres de clase: $($fuertes[0..([Math]::Min(4,$fuertes.Count-1))] -join '; ')"
        if ($strongSignatureCorroborated) {
            $corroboratingPaths = @($independentModulePaths | Select-Object -First 2) -join '; '
            $motivos += "corroboracion independiente: namespace conocido y nombres de modulos en clases distintas ($corroboratingPaths)"
            $cheatHits.AddRange([string[]]@($fuertes | Select-Object -First 3))
        }
    }
    if ($mods.Count) {
        if (-not $nivel) { $nivel = 'AMARILLO' }
        $motivos += "funciones ($($mods.Count)): $($mods[0..([Math]::Min(5,$mods.Count-1))] -join '; ')"
    }
    if ($modulosMultiples) {
        $resumen.ModulosMultiple++
        $motivos += "varios indicadores distintos de funciones de juego ($($modNames.Count)): $($modNames -join ', '); sospecha prioritaria AMARILLO, no prueba por si sola"
    }
    if ($clientHints.Count) {
        if (-not $nivel) { $nivel = 'AMARILLO' }
        $motivos += "nombre de cliente reconocido en contexto de clase o metadatos ($($clientHints -join '; ')); requiere corroboracion"
    }
    if ($clientNameOnlyHints.Count) {
        if (-not $nivel) { $nivel = 'AMARILLO' }
        $motivos += "nombre del archivo coincide con un cliente conocido ($($clientNameOnlyHints -join ', ')); el nombre por si solo no prueba su contenido"
    }
    $clientEvidence = New-Object System.Collections.Generic.List[object]
    foreach ($hint in @($clientHints) + @($clientNameOnlyHints)) {
        $clientEvidence.Add([pscustomobject]@{
                Client   = ([string]$hint -split '\s+en\s+', 2)[0]
                Evidence = [string]$hint
                Source   = 'Legacy ModTrace rule list; original source not recorded'
                Tested   = $false
                Weight   = 10
                Level    = 'AMARILLO'
            })
    }
    $customRedClients = @(
        foreach ($clientGroup in @($customSignatureMatches | Where-Object { $_.Signature.Tested -and $_.Signature.Weight -ge 50 -and $_.Signature.Type -in 'class', 'text', 'hex' } | Group-Object { $_.Signature.Client })) {
            $independentRules = @($clientGroup.Group | Select-Object -ExpandProperty Signature | Select-Object -ExpandProperty RuleId -Unique)
            $independentClasses = @($clientGroup.Group | ForEach-Object {
                    [regex]::Replace([string]$_.Location, '\s+\[raw \.class bytes\]$|\s+\[raw bytes\]$|\s+\[nombre de clase/paquete\]$', '')
                } | Select-Object -Unique)
            if ($independentRules.Count -ge 2 -and $independentClasses.Count -ge 2) { [string]$clientGroup.Name }
        }
    )
    foreach ($match in $customSignatureMatches) {
        $signature = $match.Signature
        $isCorroborated = $customRedClients -contains $signature.Client
        $testedLabel = if ($signature.Tested) { 'yes' } else { 'no' }
        $motivos += "external $($signature.Type) signature for $($signature.Client) at $($match.Location); source: $($signature.Source); tested: $testedLabel; weight: $($signature.Weight)"
        if ($isCorroborated) {
            $nivel = 'ROJO'
        }
        elseif (-not $nivel -or $nivel -eq 'INFO') {
            $nivel = 'AMARILLO'
        }
        $clientEvidence.Add([pscustomobject]@{
                Client   = [string]$signature.Client
                Evidence = "$($signature.Type): $($signature.Value) at $($match.Location)"
                Source   = [string]$signature.Source
                Tested   = [bool]$signature.Tested
                Weight   = [int]$signature.Weight
                Level    = if ($isCorroborated) { 'ROJO' } else { 'AMARILLO' }
            })
        $script:CodigoDetectado.Add([pscustomobject]@{
                Ruta = $r.Ruta; ModId = $r.ModId
                Tipo = "CUSTOM_$($signature.Type.ToUpperInvariant())"
                Indicador = "$($signature.Client): $($signature.Value)"
                Ubicacion = [string]$match.Location
                OrigenCoincidencia = "External signature; source: $($signature.Source); tested: $testedLabel; weight: $($signature.Weight)"
                HashModrinth = [bool]$verificadoModrinth
                ReferenciaTerceros = [bool]$referenciaTerceros
                Source = [string]$signature.Source; Tested = [bool]$signature.Tested; Weight = [int]$signature.Weight
            })
    }
    if ($r.ManifestProperties.Count) {
        $motivos += "Java agent manifest attributes: $($r.ManifestProperties -join '; ')"
        if (-not $nivel -or $nivel -eq 'INFO') { $nivel = 'AMARILLO' }
    }
    $missingEntrypoints = @($r.MetadataNotes | Where-Object { $_ -like 'Entrypoint class not found*' })
    if ($missingEntrypoints.Count) {
        $motivos += $missingEntrypoints
        if (-not $nivel -or $nivel -eq 'INFO') { $nivel = 'AMARILLO' }
    }
    $cheatHits = @($cheatHits | Select-Object -Unique)

    $tecnicas = @()
    $cif = @()
    $encriptacionIntensa = $false
    if (-not $verificadoModrinth) {
        if ($tec.ContainsKey('jnativehook')) { $tecnicas += 'JNativeHook (captura teclado y raton)' }
        if ($tec.ContainsKey('discord.com/api/webhooks')) { $tecnicas += 'webhook de Discord' }
        if ($tec.ContainsKey('java/lang/ProcessBuilder')) { $tecnicas += 'usa ProcessBuilder (puede ejecutar programas)' }
        if ($tec.ContainsKey('defineClass') -and $tec.ContainsKey('java/net/URLClassLoader')) { $tecnicas += 'puede cargar codigo externo' }
        if ($tec.ContainsKey('deleteOnExit') -and $tec.ContainsKey('getProtectionDomain')) { $tecnicas += 'posible autoborrado' }
        foreach ($o in 'dev/skidfuscator', 'me/itzsomebody/radon', 'com/licel/stringer', 'paramorphism', 'caesium', 'bozar', 'branchlock', 'zelix', 'stringer', 'jnic', 'ZKMFLOW') {
            if ($tec.ContainsKey($o)) { $tecnicas += "ofuscador: $o; marcador por si solo no prueba cheat" }
        }
        if ($r.SimplePackageClasses) { $tecnicas += "$($r.SimplePackageClasses) clases en paquetes a/b/c; posible ofuscacion, no prueba de cheat" }
        if ($r.NumericClasses) { $tecnicas += "$($r.NumericClasses) nombres de clase numericos; posible ofuscacion, no prueba de cheat" }
        if ($r.JapaneseClasses) { $tecnicas += "$($r.JapaneseClasses) nombres de clase japoneses; revisar contexto" }
        if ($r.FullwidthNames) { $tecnicas += "$($r.FullwidthNames) nombres de clase en caracteres de ancho completo; revisar contexto" }
        if ($r.Clases -ge 20 -and $r.Cortas * 2 -ge $r.Clases) { $tecnicas += "nombres cortos en $($r.Cortas) de $($r.Clases) clases" }
        if ($r.Raras -ge 5) { $tecnicas += "$($r.Raras) clases con nombres Unicode o confusos" }
        if ($r.ZipClave) { $cif += "$($r.ZipClave) entradas ZIP protegidas con clave" }
        if ($r.ClasesCifradas) { $cif += "$($r.ClasesCifradas) clases cifradas o danadas (sin cabecera CAFEBABE)" }
        if ($r.Opacos) { $cif += "$($r.Opacos) recursos de alta entropia (cifrados o comprimidos)" }
        if ($r.Sobrante) { $cif += "$($r.Sobrante) bytes pegados despues del final del ZIP" }
        if ($tec.ContainsKey('javax/crypto/Cipher') -and $tec.ContainsKey('defineClass')) { $cif += 'descifra y carga clases en memoria' }
        if ($r.Base64) { $cif += "$($r.Base64) clases con bloques largos en Base64" }
        if ($r.Nativos) { $tecnicas += "contiene $($r.Nativos) ejecutables o DLL" }
        $encriptacionIntensa = ($r.Clases -ge 5 -and $r.ClasesCifradas -ge 5 -and $r.ClasesCifradas * 2 -ge $r.Clases) -or
        $r.Opacos -ge 4 -or ($tec.ContainsKey('javax/crypto/Cipher') -and $tec.ContainsKey('defineClass'))
        if ($cif.Count) { $resumen.Cifrados++; $motivos += "cifrado: $($cif -join '; ')" }
        if ($encriptacionIntensa) { $motivos += 'cifrado u ofuscacion extendidos: varias clases sin cabecera Java valida, varios recursos opacos o descifrado seguido de carga de clases; requiere revision, no prueba de cheat' }
    }
    $motivos += $tecnicas
    if (-not $nivel -and $enMods.ContainsKey($r.Ruta) -and -not $verificadoModrinth) {
        $motivos += 'Hash no verificado en Modrinth; el desconocimiento no demuestra que sea cheat'
        $hashNoVerificadoAislado = $true
    }
    $ext = [IO.Path]::GetExtension($rutaParaNombre).ToLower()
    if ($r.Clases -gt 0 -and $ext -notin '.jar', '.zip', '.disabled') { $motivos += "contiene $($r.Clases) clases Java con extension '$ext'"; if (-not $nivel) { $nivel = 'AMARILLO' } }
    if (-not $ver -and $consultaOk -and $conocidos -contains $r.ModId) { $motivos += "dice ser '$($r.ModId)' pero su hash no esta en Modrinth" }

    if ($motivos -and -not $nivel) {
        $nivel = if ($verificadoModrinth -or ($hashNoVerificadoAislado -and $motivos.Count -eq 1)) { 'INFO' } else { 'AMARILLO' }
    }
    if ($r.Incompleto) {
        $resumen.NoAnalizados++
        $motivos += "NO ANALIZADO completo: $(($r.Notas | Select-Object -First 3) -join '; ')"
        if (-not $nivel -or $nivel -eq 'INFO') { $nivel = 'AMARILLO' }
    }
    if ($zona) { $motivos += "origen: $zona" }

    if ($verificadoModrinth) { $resumen.VerificadosModrinth++ }
    elseif ($referenciaTerceros) { $resumen.ReferenciasTerceros++ }
    elseif ($enMods.ContainsKey($r.Ruta)) { $resumen.Desconocidos++ }
    if ($nivel) {
        if ($nivel -eq 'ROJO') { $resumen.Sospechosos++ }
        $cat = if ($nivel -eq 'ROJO') { 'SOSPECHOSO' } elseif ($nivel -eq 'INFO') { 'HASH_VERIFICADO_MODRINTH' } elseif ($modulosMultiples) { 'MODULOS_MULTIPLES_AMARILLO' } elseif ($cif.Count) { 'CIFRADO' } else { 'REVISAR' }
        $motivoFinal = @($motivos)
        $motivoFinal += "vinculo con Java: $vinculoJava"
        if ($sourceEvidence.Count) { $motivoFinal += "fuentes: $($sourceEvidence -join '; ')" }
        if ($verificadoModrinth) { $motivoFinal += 'SHA-1 coincide con un archivo registrado en Modrinth; esto no es una firma digital' }
        elseif ($referenciaTerceros) { $motivoFinal += 'hash encontrado en Megabase (terceros); referencia auxiliar, no firma digital' }
        Add-Hallazgo $nivel $cat $r.Ruta ($motivoFinal -join ' | ')
    }
    elseif ($verificadoModrinth) { Write-Bar "[HASH VERIFICADO EN MODRINTH] $(Split-Path $r.Ruta -Leaf)  ($verificador) | $vinculoJava" 'Green' }
    elseif ($referenciaTerceros) { Write-Bar "[REFERENCIA DE TERCEROS] $(Split-Path $r.Ruta -Leaf)  ($verificador)" 'Yellow' }
    elseif ($enMods.ContainsKey($r.Ruta)) { $o = if ($zona) { $zona } else { 'sin dato de origen' }; Write-Bar "[INFO] $(Split-Path $r.Ruta -Leaf): hash sin coincidencia en Modrinth; desconocido no significa cheat ($o)" 'Gray' }
    elseif ($hasJvmReference -or $loggedAt.Count -or $hasPrefetchReference) { Write-Bar "[JAR ASOCIADO A JAVA] $(Split-Path $r.Ruta -Leaf) | $vinculoJava" 'Cyan' }
    $clasificacionInforme = if ($nivel) { $nivel } elseif ($verificadoModrinth) { 'INFO' } else { 'SIN_ALERTA_LOCAL' }
    $explicacionBase = if ($motivos.Count) { $motivos -join ' | ' } elseif ($verificadoModrinth) { 'Coincidencia exacta en Modrinth; no equivale a firma ni certificacion de seguridad' } else { 'Sin indicadores locales concluyentes; no significa que el archivo sea seguro' }
    $fuentesTexto = if ($sourceEvidence.Count) { $sourceEvidence -join '; ' } else { 'sin fuente de carga identificada' }
    $explicacionInforme = "$explicacionBase | Vinculo Java: $vinculoJava | Fuentes: $fuentesTexto"
    $tabla.Add([pscustomobject]@{
            Ruta = $r.Ruta; SHA1 = $r.Sha1; SHA256 = $r.Sha256; ModId = $r.ModId
            VinculoJava = $vinculoJava; FuentesVinculo = @($sourceEvidence); MencionadoEnLatestLog = [bool]($loggedAt.Count -gt 0)
            Verificado = [bool]$ver; VerificadoModrinth = [bool]$verificadoModrinth
            ReferenciaTerceros = [bool]$referenciaTerceros; ProveedorHash = $verificador; Origen = $zona
            ModulosCheat = @($cheatHits)
            ModulosMultiples = [bool]$modulosMultiples
            AnalisisIncompleto = [bool]$r.Incompleto
            EncriptacionIntensa = [bool]$encriptacionIntensa
            ModTraceNivel = $clasificacionInforme
            ModTraceExplicacion = $explicacionInforme
            ClientEvidence = @($clientEvidence.ToArray())
            ManifestProperties = @($r.ManifestProperties.ToArray())
            MixinFiles = @($r.MixinFiles.ToArray())
            MixinReferences = @($r.MixinReferences.ToArray())
            MetadataNotes = @($r.MetadataNotes.ToArray())
            ManagedRuntimePath = [bool]$managedPathKind
            ManagedPathKind = [string]$managedPathKind
        })
    if ($cheatHits.Count) {
        Write-Bar "[CHEAT] $(Split-Path $r.Ruta -Leaf) | $($cheatHits -join '; ')" 'Red'
    }
    elseif ($encriptacionIntensa) {
        Write-Bar "[AMARILLO] $(Split-Path $r.Ruta -Leaf) | indicios de cifrado/ofuscacion extendidos; no es prueba de cheat" 'Yellow'
    }
    $script:JarEvidence.Add([pscustomobject]@{
            Ruta               = $r.Ruta
            Origen             = $zona
            TieneCargaDinamica = [bool]($tec.ContainsKey('java/lang/ProcessBuilder') -or $tec.ContainsKey('defineClass') -or $tec.ContainsKey('java/net/URLClassLoader'))
            RecursosOpacos     = [int]$r.Opacos
        })
}
$requestedClients = 'Doomsday', 'Vape', 'Drip', 'Slinky', 'Prestige', 'Argon', 'Krypton',
'Meteor', 'Wurst', 'LiquidBounce', 'Sigma', 'Aristois', 'RusherHack', 'ThunderHack'
$domainSignatures = @($externalSignatures | Where-Object Type -eq 'domain')
if (-not $domainSignatures.Count) {
    $script:Omitido.Add('DNS cache and hosts were not checked: no domain indicators with traceable sources were configured')
}
else {
    $hostsPath = Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'
    try {
        $hostsText = Get-Content -LiteralPath $hostsPath -Raw -ErrorAction Stop
        $hostsTime = (Get-Item -LiteralPath $hostsPath -ErrorAction Stop).LastWriteTime
        foreach ($signature in $domainSignatures) {
            $domainPattern = '(?i)(?<![\w.-])' + [regex]::Escape([string]$signature.Value) + '(?![\w.-])'
            if ($hostsText -match $domainPattern) {
                $evidenceText = "Domain $($signature.Value) appears in the hosts file"
                Add-Hallazgo AMARILLO WINDOWS_TRACE $hostsPath "$evidenceText; rule source: $($signature.Source)" $hostsTime
                $script:WindowsClientEvidence.Add([pscustomobject]@{
                        Client = [string]$signature.Client; Evidence = $evidenceText; Source = "hosts file: $hostsPath; rule source: $($signature.Source)"
                        Tested = [bool]$signature.Tested; Weight = [int]$signature.Weight; Level = 'AMARILLO'
                    })
            }
        }
    }
    catch { $script:Omitido.Add("Hosts file was not reviewed: $($_.Exception.GetBaseException().Message)") }
    try {
        if (-not (Get-Command Get-DnsClientCache -ErrorAction SilentlyContinue)) { throw 'Get-DnsClientCache is unavailable' }
        $dnsEntries = @(Get-DnsClientCache -ErrorAction Stop)
        foreach ($entry in $dnsEntries) {
            $entryText = @($entry.PSObject.Properties | Where-Object { $_.Value -is [string] } | ForEach-Object { [string]$_.Value }) -join ' '
            foreach ($signature in $domainSignatures) {
                $domainPattern = '(?i)(?<![\w.-])' + [regex]::Escape([string]$signature.Value) + '(?![\w.-])'
                if ($entryText -match $domainPattern) {
                    $evidenceText = "Domain $($signature.Value) appears in the DNS client cache"
                    $sourceText = "DNS client cache; rule source: $($signature.Source)"
                    Add-Hallazgo AMARILLO WINDOWS_TRACE ([string]$signature.Value) "$evidenceText; $sourceText"
                    $script:WindowsClientEvidence.Add([pscustomobject]@{
                            Client = [string]$signature.Client; Evidence = $evidenceText; Source = $sourceText
                            Tested = [bool]$signature.Tested; Weight = [int]$signature.Weight; Level = 'AMARILLO'
                        })
                }
            }
        }
    }
    catch { $script:Omitido.Add("DNS cache was not reviewed: $($_.Exception.GetBaseException().Message)") }
}
$allClientEvidence = @($tabla | ForEach-Object { $_.ClientEvidence }) + @($script:WindowsClientEvidence.ToArray())
$clientSummary = New-Object System.Collections.Generic.List[object]
foreach ($client in $requestedClients) {
    $evidence = @($allClientEvidence | Where-Object { (Get-ClientKey ([string]$_.Client)) -eq (Get-ClientKey $client) })
    $clientSummary.Add([pscustomobject]@{
            Client   = $client
            Flag     = if (@($evidence | Where-Object Level -eq 'ROJO').Count) { '[RED]' }
            elseif ($evidence.Count) { '[YELLOW]' } else { '[INFO]' }
            Status   = if ($evidence.Count) { 'Evidence recorded; review context; not a confirmation.' } else { 'No matching signature observed; coverage is limited and this is not a clean result.' }
            Evidence = @($evidence | ForEach-Object { $_.Evidence })
            Sources  = @($evidence | ForEach-Object { $_.Source } | Select-Object -Unique)
            Tested   = @($evidence | ForEach-Object { $_.Tested })
        })
}

Show-Header '02B' 'CODE ANALYSIS' 'Static matches; JAR files are not executed or decompiled'
if (-not $script:CodigoDetectado.Count) {
    Write-Bar 'No hubo coincidencias con las reglas estaticas; esto no demuestra que el archivo sea seguro.' 'Gray'
}
else {
    foreach ($grupo in ($script:CodigoDetectado | Group-Object Ruta)) {
        $modId = @($grupo.Group | Where-Object { $_.ModId } | Select-Object -First 1 | ForEach-Object { $_.ModId }) -join ''
        $etiqueta = if ($modId) { "Mod ID '$modId'" } else { 'Mod ID no identificado' }
        $moduleCount = @($grupo.Group | Where-Object { $_.Tipo -eq 'MODULO' } | Select-Object -ExpandProperty Indicador -Unique).Count
        $grupoVerificadoModrinth = [bool]$grupo.Group[0].HashModrinth
        $grupoReferenciaTerceros = [bool]$grupo.Group[0].ReferenciaTerceros
        if ($moduleCount -ge 5) { $estadoGrupo = '[SOSPECHA PRIORITARIA AMARILLA]' }
        elseif ($grupoVerificadoModrinth) { $estadoGrupo = '[HASH MODRINTH; INDICADORES A CONTEXTUALIZAR]' }
        elseif ($grupoReferenciaTerceros) { $estadoGrupo = '[REFERENCIA DE TERCEROS; REVISAR]' }
        else { $estadoGrupo = '[REVISAR]' }
        Write-Bar "$estadoGrupo $($grupo.Name) | $etiqueta" 'Yellow'
        foreach ($hallazgoCodigo in $grupo.Group) {
            $colorIndicador = if ($hallazgoCodigo.Tipo -in 'CHEATCLIENT', 'CHEATMODULE', 'FUERTE', 'MODULO') { 'Yellow' } else { 'Cyan' }
            Write-Bar ("    {0}: {1} | {2} | {3}" -f $hallazgoCodigo.Tipo, $hallazgoCodigo.Indicador, $hallazgoCodigo.Ubicacion, $hallazgoCodigo.OrigenCoincidencia) $colorIndicador
        }
    }
}

$presentes = @{}; $jars | ForEach-Object { if ($_.ModId) { $presentes[$_.ModId] = 1 } }
foreach ($eventoLog in $script:LogEvents) {
    $id = $eventoLog.ModId
    if ($id -notin 'minecraft', 'java', 'fabricloader', 'mixinextras' -and -not $presentes.ContainsKey($id)) {
        Add-Hallazgo AMARILLO LOG $id "latest.log menciona este Mod ID en $($eventoLog.Ruta), pero no hay un archivo con ese ID entre los analizados; puede ser un archivo borrado, otra version o un log anterior" $eventoLog.Hora
    }
}

Show-Header '03' 'PROCESSES AND MEMORY' 'Indicators only; external, kernel-level, or unloaded cheats may not be visible'
$script:ModuleSignatureCache = @{}
function Test-Firma([string]$p) {
    if (-not $script:ModuleSignatureCache.ContainsKey($p)) {
        try { $script:ModuleSignatureCache[$p] = "$((Get-AuthenticodeSignature -LiteralPath $p -ErrorAction Stop).Status)" } catch { $script:ModuleSignatureCache[$p] = 'Desconocida' }
    }
    $script:ModuleSignatureCache[$p]
}
foreach ($j in $javas) {
    $procId = [int]$j.ProcessId
    try { $proc = Get-Process -Id $procId -ErrorAction Stop; $modulos = @($proc.Modules) } catch { $script:Omitido.Add("Modulos del PID $procId"); continue }
    if (-not $modulos.Count) { $script:Omitido.Add("Modulos del PID $procId"); continue }
    foreach ($m in $modulos) {
        $p = $m.FileName
        if ($m.ModuleName -eq 'jdwp.dll') { Add-Hallazgo AMARILLO INYECCION $p 'depurador Java cargado' }
        if ($m.ModuleName -eq 'instrument.dll' -and $j.CommandLine -notmatch '-javaagent') {
            Register-ProcessEvidence $procId 'JvmInstrumentation' $p
            Add-Hallazgo AMARILLO INYECCION $p 'soporte de agentes Java presente sin -javaagent visible; puede tener origen legitimo y requiere contexto'
        }
        if (-not (Test-Path -LiteralPath $p)) {
            Register-ProcessEvidence $procId 'MissingModuleFile' $p
            Add-Hallazgo AMARILLO CARGADO_EN_JAVAW $p 'DLL cargada cuyo archivo original ya no existe; indicador sospechoso, no prueba definitiva'
            continue
        }
        if ($p -like "$env:SystemRoot\*") { continue }
        $estado = Test-Firma $p
        if ($estado -ne 'Valid') {
            try {
                $fs = [IO.File]::Open($p, 'Open', 'Read', 'ReadWrite')
                try { $cab = New-Object byte[] 4096; $null = $fs.Read($cab, 0, 4096) } finally { $fs.Dispose() }
                if ([Text.Encoding]::ASCII.GetString($cab) -cmatch 'UPX0|\.vmp0|\.themida|\.winlice|\.enigma1') {
                    Register-ProcessEvidence $procId 'ProtectedModule' $p
                    Add-Hallazgo AMARILLO CARGADO_EN_JAVAW $p "DLL con marcador de empaquetado/proteccion, firma '$estado'; esto no demuestra actividad maliciosa"
                }
            }
            catch { $script:Omitido.Add("No se pudo leer $p") }
            if ($p -match '(?i)\\(Downloads|Desktop|AppData|Temp)\\') {
                Register-ProcessEvidence $procId 'UnsignedUserModule' $p
                Add-Hallazgo AMARILLO CARGADO_EN_JAVAW $p "DLL con firma '$estado' en ruta de usuario; Java y componentes legitimos tambien pueden cargar o extraer DLL aqui"
            }
        }
    }
    if ([Environment]::Is64BitProcess) {
        try {
            $peEncontrados = @($Motor::PeOcultos($procId))
            foreach ($pe in $peEncontrados) {
                Register-ProcessEvidence $procId 'PrivateExecutablePE' ([string]$pe)
                Add-Hallazgo AMARILLO INYECCION "PID $procId $pe" 'cabecera PE en memoria privada ejecutable; indicio que necesita corroboracion independiente'
            }
        }
        catch { $script:Omitido.Add("Memoria del PID $procId") }
        try {
            Write-Bar "Scanning readable memory for PID $procId (may take time)..." 'Cyan' -Always
            $bytes = [long]0
            $enMemoria = @($Motor::Memoria($procId, [ref]$bytes))
            $script:MemoryBytesByPid[[string]$procId] = $bytes
            Write-Field 'Memoria leida' ('{0:N0} MB' -f ($bytes / 1MB))
            foreach ($x in $enMemoria) {
                Register-ProcessEvidence $procId 'MemorySignature' ([string]$x)
                if ($x -match '^FUERTE:\s+(.+?)\s+en\s+0x[0-9a-fA-F]+(?:\s+\[UTF-16LE\])?$') { [void]$script:MemoryClientMarkers.Add($Matches[1]) }
                $detalleMemoria = if ($x -match '^CHEATCLIENT:\s+(.+?)\s+en\s+0x[0-9a-fA-F]+(?:\s+\[UTF-16LE\])?$' -and $CheatClientMemoryStrong -contains $Matches[1]) {
                    'cadena de nombre de cliente conocido; una coincidencia en memoria no demuestra que este activo'
                }
                else {
                    'cadena de nombre de cliente o modulo; una coincidencia en memoria no demuestra que este activo'
                }
                if ($x -match '^(CUSTOM(?:TEXT|CLASS)_\d+):\s+(.+?)\s+en\s+0x[0-9a-fA-F]+(?:\s+\[UTF-16LE\])?$' -and $externalSignatureMap.ContainsKey($Matches[1])) {
                    $memoryRule = $externalSignatureMap[$Matches[1]]
                    $testedLabel = if ($memoryRule.Tested) { 'yes' } else { 'no' }
                    $detail = "external $($memoryRule.Type) signature for $($memoryRule.Client); source: $($memoryRule.Source); tested: $testedLabel; weight: $($memoryRule.Weight); a memory string is not proof of active behavior"
                    $script:WindowsClientEvidence.Add([pscustomobject]@{
                            Client = [string]$memoryRule.Client; Evidence = "Memory match: $($Matches[2])"
                            Source = "javaw memory; external rule source: $($memoryRule.Source)"
                            Tested = [bool]$memoryRule.Tested; Weight = [int]$memoryRule.Weight; Level = 'AMARILLO'
                        })
                    Add-Hallazgo AMARILLO EN_MEMORIA "PID $procId" "$x ($detail)"
                }
                else {
                    Add-Hallazgo AMARILLO EN_MEMORIA "PID $procId" "$x ($detalleMemoria)"
                }
            }
        }
        catch { $script:Omitido.Add("Busqueda en memoria del PID ${procId}: $($_.Exception.GetBaseException().Message)") }
        $fuera = 0
        foreach ($t in $proc.Threads) {
            $a = $Motor::InicioHilo($t.Id)
            if (-not $a) { continue }
            $dentro = $false
            foreach ($m in $modulos) { $b = $m.BaseAddress.ToInt64(); if ($a -ge $b -and $a -lt $b + $m.ModuleMemorySize) { $dentro = $true; break } }
            if (-not $dentro) { $fuera++ }
        }
        if ($fuera) { Add-Hallazgo AMARILLO INYECCION "PID $procId" "$fuera hilo(s) iniciados fuera de todo modulo cargado" }
    }
    else { $script:Omitido.Add('Memoria: abre PowerShell de 64 bits') }
    if ([Environment]::Is64BitProcess) {
        try {
            foreach ($x in $Motor::ConAcceso($procId)) {
                $otro, $acc = $x.Split('|')
                $q = Get-CimInstance Win32_Process -Filter "ProcessId=$otro" -ErrorAction SilentlyContinue
                if (-not $q -or -not $q.ExecutablePath) { $script:Omitido.Add("PID $otro tiene acceso a javaw y no se pudo identificar"); continue }
                $estado = Test-Firma $q.ExecutablePath
                if ($estado -eq 'Valid' -and $q.ExecutablePath -like "$env:SystemRoot\*") { continue }
                $launcher = [int]$otro -eq [int]$j.ParentProcessId
                $knownLauncher = Test-KnownMinecraftLauncher $q
                if ($launcher -and $knownLauncher) { continue }
                $accessMask = 0
                if ($acc -match '^0x[0-9a-fA-F]+$') { $accessMask = [Convert]::ToUInt32($acc.Substring(2), 16) }
                if (-not $launcher -and $estado -ne 'Valid' -and (($accessMask -band 0x2A) -eq 0x2A)) {
                    Register-ProcessEvidence $procId 'ExternalStrongWriteAccess' "$($q.ExecutablePath) PID $otro acceso $acc"
                }
                $nota = if ($launcher) { ' Es el proceso que inicio el juego; su identidad no se pudo validar como launcher conocido.' } else { '' }
                Add-Hallazgo AMARILLO ACCESO_A_JAVAW "$($q.ExecutablePath) (PID $otro)" "tiene acceso de escritura/creacion de hilos hacia javaw (acceso $acc, firma '$estado').$nota El acceso puede tener usos legitimos; no es prueba por si solo" $q.CreationDate
            }
        }
        catch { $script:Omitido.Add("Programas con acceso al PID ${procId}: $($_.Exception.GetBaseException().Message)") }
    }
    $corroboracion = $script:InjectionEvidenceByPid[[string]$procId]
    if (Test-StrongInjectionCorroboration $corroboracion) {
        $detalle = @($corroboracion.Detalles | Select-Object -First 4) -join '; '
        Add-Hallazgo ROJO INYECCION "PID $procId" "corroboracion: PE en memoria privada ejecutable y proceso externo no identificado con firma valida con PROCESS_CREATE_THREAD, PROCESS_VM_OPERATION y PROCESS_VM_WRITE. Evidencia: $detalle"
    }
    Get-CimInstance Win32_Process -Filter "ParentProcessId=$procId" -ErrorAction SilentlyContinue |
    ForEach-Object { Add-Hallazgo AMARILLO PROCESO "$($_.Name) (PID $($_.ProcessId))" "proceso hijo de javaw: $($_.ExecutablePath)" $_.CreationDate }
    $padre = Get-CimInstance Win32_Process -Filter "ProcessId=$($j.ParentProcessId)" -ErrorAction SilentlyContinue
    if ($padre) {
        Write-Field 'Iniciado por' "$($padre.Name)  $($padre.ExecutablePath)"
        $script:ParentProcessInfo.Add([pscustomobject]@{
                MinecraftPid = $procId; Name = [string]$padre.Name; ProcessId = [int]$padre.ProcessId
                ExecutablePath = [string]$padre.ExecutablePath
            })
    }
}

function Convert-SysmonProcessId([string]$Value) {
    if ($Value -match '^0x([0-9a-fA-F]+)$') { return [Convert]::ToInt32($Matches[1], 16) }
    $number = 0
    if ([int]::TryParse($Value, [ref]$number)) { return $number }
    return 0
}
if (-not $javas.Count) {
    $script:Omitido.Add('Sysmon process history was not scoped: no Minecraft PID and start time were identified')
}
else {
    foreach ($j in $javas) {
        if (-not $j.CreationDate) {
            $script:Omitido.Add("Sysmon history for PID $($j.ProcessId) was not scoped: process start time is unavailable")
            continue
        }
        try {
            $sysmonEvents = @(Get-WinEvent -FilterHashtable @{
                    LogName   = 'Microsoft-Windows-Sysmon/Operational'
                    Id        = @(7, 8, 10)
                    StartTime = ([datetime]$j.CreationDate)
                } -MaxEvents 5000 -ErrorAction Stop)
            if ($sysmonEvents.Count -eq 5000) {
                $script:Omitido.Add("Sysmon history for PID $($j.ProcessId) reached the 5000-event limit; earlier events may be omitted")
            }
            foreach ($event in $sysmonEvents) {
                try {
                    $xml = [xml]$event.ToXml()
                    $data = @{}
                    foreach ($entry in $xml.Event.EventData.Data) {
                        if ($entry.Name) { $data[[string]$entry.Name] = [string]$entry.InnerText }
                    }
                    $eventPid = if ($event.Id -eq 7) { Convert-SysmonProcessId $data.ProcessId }
                    else { Convert-SysmonProcessId $data.TargetProcessId }
                    if ($eventPid -ne [int]$j.ProcessId) { continue }
                    if ($event.Id -eq 7) {
                        $modulePath = [string]$data.ImageLoaded
                        if (-not $modulePath -or (Test-Path -LiteralPath $modulePath -PathType Leaf)) { continue }
                        Add-Hallazgo AMARILLO WINDOWS_TRACE $modulePath "Sysmon event 7 records a module loaded in javaw that is now missing on disk ($($event.TimeCreated)); historical load is not proof of malicious activity" $event.TimeCreated
                    }
                    elseif ($event.Id -eq 8) {
                        $sourcePid = Convert-SysmonProcessId $data.SourceProcessId
                        $sourceImage = if ($data.SourceImage) { [string]$data.SourceImage } else { 'source image unavailable' }
                        Add-Hallazgo AMARILLO WINDOWS_TRACE "javaw.exe (PID $($j.ProcessId))" "Sysmon event 8 records CreateRemoteThread from $sourceImage (PID $sourcePid) at $($event.TimeCreated); requires corroboration and is not proof by itself" $event.TimeCreated
                    }
                    elseif ($event.Id -eq 10) {
                        $access = [string]$data.GrantedAccess
                        $accessMask = 0
                        if ($access -match '^0x([0-9a-fA-F]+)$') { try { $accessMask = [Convert]::ToUInt32($Matches[1], 16) } catch {} }
                        if (($accessMask -band 0x2A) -eq 0) { continue }
                        $sourcePid = Convert-SysmonProcessId $data.SourceProcessId
                        $sourceImage = if ($data.SourceImage) { [string]$data.SourceImage } else { 'source image unavailable' }
                        Add-Hallazgo AMARILLO WINDOWS_TRACE "javaw.exe (PID $($j.ProcessId))" "Sysmon event 10 records process access 0x$('{0:X}' -f $accessMask) from $sourceImage (PID $sourcePid) at $($event.TimeCreated); access alone does not prove injection" $event.TimeCreated
                    }
                }
                catch { $script:Omitido.Add("Sysmon event $($event.RecordId) could not be decoded: $($_.Exception.GetBaseException().Message)") }
            }
        }
        catch {
            if ($_.FullyQualifiedErrorId -notmatch 'NoMatchingEventsFound') {
                $script:Omitido.Add("Sysmon history was not reviewed for PID $($j.ProcessId): $($_.Exception.GetBaseException().Message)")
            }
        }
    }
}

foreach ($marcador in $script:MemoryClientMarkers) {
    foreach ($archivo in $script:JarEvidence) {
        if ($archivo.Origen -and $archivo.Origen.IndexOf($marcador, [StringComparison]::OrdinalIgnoreCase) -ge 0 -and
            $archivo.TieneCargaDinamica -and $archivo.RecursosOpacos -gt 0) {
            Add-Hallazgo AMARILLO CORRELACION_ARCHIVO $archivo.Ruta "marcador '$marcador' en memoria y en el origen del archivo; tambien hay carga dinamica y recursos opacos. Sospecha prioritaria AMARILLA, requiere revision y no es prueba definitiva"
        }
    }
}

$reportFindings = @($script:Hallazgos.ToArray())
$fileRowsLongestFirst = @($tabla | Sort-Object @{ Expression = { ([string]$_.Ruta).Length }; Descending = $true })
$findingsByFile = @{}
$codesByFile = @{}
$assignedFindingIndexes = New-Object 'System.Collections.Generic.HashSet[int]'
$assignedCodeIndexes = New-Object 'System.Collections.Generic.HashSet[int]'
foreach ($fileRow in $tabla) {
    $findingsByFile[$fileRow.Ruta] = New-Object System.Collections.Generic.List[object]
    $codesByFile[$fileRow.Ruta] = New-Object System.Collections.Generic.List[object]
}
for ($i = 0; $i -lt $reportFindings.Count; $i++) {
    foreach ($fileRow in $fileRowsLongestFirst) {
        if (Test-ObjectReferencesFile ([string]$reportFindings[$i].Objeto) ([string]$fileRow.Ruta)) {
            $findingsByFile[$fileRow.Ruta].Add($reportFindings[$i])
            [void]$assignedFindingIndexes.Add($i)
            break
        }
    }
}
for ($i = 0; $i -lt $script:CodigoDetectado.Count; $i++) {
    foreach ($fileRow in $fileRowsLongestFirst) {
        if (Test-ObjectReferencesFile ([string]$script:CodigoDetectado[$i].Ruta) ([string]$fileRow.Ruta)) {
            $codesByFile[$fileRow.Ruta].Add($script:CodigoDetectado[$i])
            [void]$assignedCodeIndexes.Add($i)
            break
        }
    }
}
$uiFileCards = New-Object System.Collections.Generic.List[object]
foreach ($fileRow in $tabla) {
    $linkedFindings = @($findingsByFile[$fileRow.Ruta].ToArray())
    $linkedCode = @($codesByFile[$fileRow.Ruta].ToArray())
    $hasRed = $fileRow.ModTraceNivel -eq 'ROJO' -or @($linkedFindings | Where-Object Nivel -eq 'ROJO').Count -gt 0
    $hasYellow = $fileRow.ModTraceNivel -eq 'AMARILLO' -or @($linkedFindings | Where-Object Nivel -eq 'AMARILLO').Count -gt 0
    $level = if ($hasRed) { 'ROJO' } elseif ($hasYellow) { 'AMARILLO' }
    elseif ($fileRow.VerificadoModrinth) { 'GREEN' } else { 'INFO' }
    $primaryLinked = @($linkedFindings | Sort-Object @{ Expression = { switch ($_.Nivel) { 'ROJO' { 0 } 'AMARILLO' { 1 } default { 2 } } } } | Select-Object -First 1)
    if ($level -eq 'ROJO') {
        $description = 'Corroborated evidence met an existing RED detection rule.'
        $nextStep = 'Review the linked evidence and technical details.'
    }
    elseif ($level -eq 'AMARILLO' -and $primaryLinked.Count) {
        $description = Get-UIFindingDescription $primaryLinked[0].Categoria $primaryLinked[0].Nivel
        $nextStep = 'Manual review recommended; a YELLOW indicator is not proof by itself.'
    }
    elseif ($level -eq 'GREEN') {
        $description = 'SHA-1 matches a file registered on Modrinth.'
        $nextStep = 'This verifies a file-record match only; it does not certify behavior or safety.'
    }
    else {
        $description = 'No local alert was raised for this file.'
        $nextStep = 'No alert is not a safety guarantee.'
    }
    $rootPath = [string]$fileRow.Ruta
    if ($rootPath -match '^(.*?)\s+>\s+') { $rootPath = $Matches[1] }
    $isInstalledMod = $enMods.ContainsKey([string]$fileRow.Ruta) -or $enMods.ContainsKey($rootPath)
    $uiFileCards.Add([pscustomobject]@{
            Kind = 'File'; Record = $fileRow; Findings = $linkedFindings; Code = $linkedCode
            Level = $level; Flag = if ($level -eq 'GREEN') { '[GREEN]' } elseif ($level -eq 'INFO') { '[INFO]' } else { Get-FindingBadge $level }
            Name = Get-FindingDisplayName ([string]$fileRow.Ruta)
            Description = $description; NextStep = $nextStep; IsInstalledMod = [bool]$isInstalledMod
            PriorityWeight = Get-UIEvidenceWeight ([pscustomobject]@{ Level = $level; Record = $fileRow; Findings = $linkedFindings; Code = $linkedCode })
        })
}
$unattachedFindings = New-Object System.Collections.Generic.List[object]
for ($i = 0; $i -lt $reportFindings.Count; $i++) {
    if (-not $assignedFindingIndexes.Contains($i)) { $unattachedFindings.Add($reportFindings[$i]) }
}
$unattachedGroups = @($unattachedFindings | Group-Object {
        '{0}|{1}|{2}|{3}' -f $_.Nivel, $_.Seccion, $_.Categoria, $_.Objeto
    })
$uiEventCards = New-Object System.Collections.Generic.List[object]
foreach ($group in $unattachedGroups) {
    $items = @($group.Group)
    $primary = $items[0]
    $level = [string]$primary.Nivel
    $nextStep = if ($level -eq 'ROJO') { 'Review the corroborating evidence below.' }
    elseif ($level -eq 'AMARILLO') { 'Manual review recommended; this indicator is not proof by itself.' }
    else { 'Context only; this is not a suspicious finding by itself.' }
    $uiEventCards.Add([pscustomobject]@{
            Kind = 'Finding'; Record = $null; Findings = $items; Code = @()
            Level = $level; Flag = Get-FindingBadge $level $primary.Categoria
            Name = Get-FindingDisplayName ([string]$primary.Objeto)
            Section = [string]$primary.Seccion; Category = [string]$primary.Categoria
            Description = Get-UIFindingDescription ([string]$primary.Categoria) $level
            NextStep = $nextStep; IsInstalledMod = $false
            PriorityWeight = Get-UIEvidenceWeight ([pscustomobject]@{ Level = $level; Record = $null; Findings = $items; Code = @() })
        })
}
$orphanCode = New-Object System.Collections.Generic.List[object]
for ($i = 0; $i -lt $script:CodigoDetectado.Count; $i++) {
    if (-not $assignedCodeIndexes.Contains($i)) { $orphanCode.Add($script:CodigoDetectado[$i]) }
}
$redFileCards = @($uiFileCards | Where-Object Level -eq 'ROJO' | Sort-Object PriorityWeight -Descending)
$yellowFileCards = @($uiFileCards | Where-Object Level -eq 'AMARILLO' | Sort-Object PriorityWeight -Descending)
$greenFileCards = @($uiFileCards | Where-Object Level -eq 'GREEN')
$redEventCards = @($uiEventCards | Where-Object Level -eq 'ROJO' | Sort-Object PriorityWeight -Descending)
$yellowEventCards = @($uiEventCards | Where-Object Level -eq 'AMARILLO' | Sort-Object PriorityWeight -Descending)
$infoEventCards = @($uiEventCards | Where-Object Level -eq 'INFO')
$displayRedCount = $redFileCards.Count + $redEventCards.Count
$displayYellowCount = $yellowFileCards.Count + $yellowEventCards.Count

$script:CompactConsole = $true
Show-Header '05' 'SCAN SUMMARY'
$rojos = @($script:Hallazgos | Where-Object { $_.Nivel -eq 'ROJO' })
$amarillos = @($script:Hallazgos | Where-Object { $_.Nivel -eq 'AMARILLO' })
$noRevisado = @($script:Omitido | Select-Object -Unique)
$cheatRows = @($tabla | Where-Object { $_.ModulosCheat.Count -gt 0 })
$cifradoExtensoRows = @($tabla | Where-Object EncriptacionIntensa)
$modulosMultiplesRows = @($tabla | Where-Object ModulosMultiples)
$incompletosRows = @($tabla | Where-Object AnalisisIncompleto)
$estadoVerificacionHash = if ($consultaOk) { 'sin coincidencia exacta de hash en Modrinth' } else { 'sin consulta o verificacion de hash disponible' }
$desconocidosRows = @($tabla | Where-Object {
        $enMods.ContainsKey($_.Ruta) -and -not $_.VerificadoModrinth -and -not $_.ReferenciaTerceros
    })
$uncheckedCount = $noRevisado.Count + $incompletosRows.Count
$limitationItems = @($noRevisado | ForEach-Object { Get-UILimitationDescription ([string]$_) }) +
@($incompletosRows | ForEach-Object { "File analysis incomplete: $(Get-FindingDisplayName ([string]$_.Ruta))" })
function Format-ResumenJarNames([object[]]$Rows) {
    $names = @($Rows | ForEach-Object { Split-Path $_.Ruta -Leaf } | Select-Object -Unique)
    if (-not $names.Count) { return 'ninguno' }
    $shown = @($names | Select-Object -First 4)
    if ($names.Count -gt $shown.Count) { $shown += "... y $($names.Count - $shown.Count) mas" }
    $shown -join ', '
}
$estadoGeneral = if ($displayRedCount) { 'Evidence met RED criteria; review priority findings.' }
elseif ($displayYellowCount) { 'Review recommended; YELLOW indicators need context.' }
elseif ($uncheckedCount) { 'Scan incomplete; review limitations before drawing conclusions.' }
else { 'No known local indicators; this is not a safety guarantee.' }
$coberturaEstado = if ($noRevisado.Count -or $incompletosRows.Count) { 'PARTIAL' } else { 'NO REPORTED LIMITATIONS' }
$memoriaTotalBytes = [long]0
foreach ($memoriaBytes in $script:MemoryBytesByPid.Values) { $memoriaTotalBytes += [long]$memoriaBytes }
$scanSummary = [pscustomobject]@{
    EstadoGeneral               = $estadoGeneral
    Rojo                        = $rojos.Count
    Amarillo                    = $amarillos.Count
    NoRevisado                  = $uncheckedCount
    Cobertura                   = $coberturaEstado
    Archivos                    = $rutas.Count
    ArtefactosIncluidosAnidados = $jars.Count
    MemoriaLeidaBytes           = $memoriaTotalBytes
    MemoriaLeidaMB              = [Math]::Round(($memoriaTotalBytes / 1MB), 1)
    HashesModrinth              = $resumen.VerificadosModrinth
    RedCards                    = $displayRedCount
    YellowCards                 = $displayYellowCount
    GreenChecks                 = $greenFileCards.Count
}
Write-Bar "$($scanSummary.RedCards) RED | $($scanSummary.YellowCards) YELLOW | $($scanSummary.NoRevisado) UNCHECKED" 'Cyan' -Always
Write-Bar "Status: $($scanSummary.EstadoGeneral)" $(if ($displayRedCount) { 'Red' } elseif ($displayYellowCount -or $noRevisado.Count) { 'Yellow' } else { 'Gray' }) -Always
Write-Bar 'Minecraft Overview' 'Cyan' -Always
if ($javas.Count) {
    foreach ($gameProcess in $javas) {
        $gameVersion = if ($gameProcess.Version) { [string]$gameProcess.Version } else { 'Not available' }
        Write-Bar "[INFO] $($gameProcess.Name) (PID: $($gameProcess.ProcessId)) | Minecraft $gameVersion" 'Gray' -Always
        foreach ($parentInfo in ($script:ParentProcessInfo | Where-Object MinecraftPid -eq $gameProcess.ProcessId)) {
            Write-Bar "Parent / launcher context: $($parentInfo.Name) (PID: $($parentInfo.ProcessId))" 'Gray' -Always
        }
    }
}
else {
    Write-Bar '[UNCHECKED] Minecraft process not identified; live process and memory checks were skipped.' 'Yellow' -Always
}
$matchedClients = @($clientSummary | Where-Object { $_.Evidence.Count })
Write-Bar 'Client Evidence' 'Cyan' -Always
if ($matchedClients.Count) {
    foreach ($clientEvidenceRow in $matchedClients) {
        $sources = @($clientEvidenceRow.Sources | Select-Object -Unique) -join '; '
        $clientColor = if ($clientEvidenceRow.Flag -eq '[RED]') { 'Red' } else { 'Yellow' }
        Write-Bar "$($clientEvidenceRow.Flag) $($clientEvidenceRow.Client): $($clientEvidenceRow.Evidence.Count) indicator(s) | source: $sources" $clientColor -Always
    }
}
else {
    Write-Bar '[INFO] No configured client indicator matched; unconfigured or unverified clients are not cleared.' 'Gray' -Always
}
$resumenEjecutivo = @(
    [pscustomobject]@{
        Tema  = 'Resultado'
        Texto = if ($rojos.Count) {
            "$($rojos.Count) hallazgo(s) ROJO(s) con evidencia corroborada; revisar los detalles ROJOS."
        }
        else {
            "No hubo hallazgos ROJOS. Hay $($amarillos.Count) hallazgo(s) AMARILLO(s) que requieren revision; no prueban por si solos un cheat."
        }
        Nivel = if ($rojos.Count) { 'ROJO' } elseif ($amarillos.Count) { 'AMARILLO' } else { 'INFO' }
    },
    [pscustomobject]@{
        Tema  = 'Cheats identificados'
        Texto = if ($cheatRows.Count) {
            "Firma de cliente/cheat corroborada en $($cheatRows.Count) JAR(s): $(Format-ResumenJarNames $cheatRows)."
        }
        else {
            'No se detecto una firma corroborada de cliente/cheat en los JAR analizados.'
        }
        Nivel = if ($cheatRows.Count) { 'ROJO' } else { 'INFO' }
    },
    [pscustomobject]@{
        Tema  = 'Cifrado u opacidad'
        Texto = if ($cifradoExtensoRows.Count) {
            "$($cifradoExtensoRows.Count) JAR(s) con indicadores extendidos: $(Format-ResumenJarNames $cifradoExtensoRows). En total, $($resumen.Cifrados) tienen alguna señal de cifrado, clases opacas o recursos de alta entropia; no demuestra actividad maliciosa."
        }
        else {
            "$($resumen.Cifrados) JAR(s) con alguna señal de cifrado, clases opacas o recursos de alta entropia; ninguno alcanzo el umbral extendido. No demuestra actividad maliciosa."
        }
        Nivel = if ($cifradoExtensoRows.Count) { 'AMARILLO' } else { 'INFO' }
    },
    [pscustomobject]@{
        Tema  = 'Mods sin verificar'
        Texto = if ($desconocidosRows.Count) {
            "$($desconocidosRows.Count) archivo(s) de mods $estadoVerificacionHash`: $(Format-ResumenJarNames $desconocidosRows). Desconocido no significa cheat."
        }
        else {
            'No hay archivos de mods pendientes de verificacion de hash en esta ejecucion.'
        }
        Nivel = if ($desconocidosRows.Count) { 'AMARILLO' } else { 'INFO' }
    },
    [pscustomobject]@{
        Tema  = 'Modulos de juego'
        Texto = if ($modulosMultiplesRows.Count) {
            "$($modulosMultiplesRows.Count) JAR(s) contienen varios nombres de funciones de juego: $(Format-ResumenJarNames $modulosMultiplesRows). Requieren revision contextual; no son prueba por si solos."
        }
        else {
            'No se encontraron JAR con varios nombres de funciones de juego segun las reglas actuales.'
        }
        Nivel = if ($modulosMultiplesRows.Count) { 'AMARILLO' } else { 'INFO' }
    },
    [pscustomobject]@{
        Tema  = 'Cobertura'
        Texto = if ($incompletosRows.Count) {
            "$($incompletosRows.Count) artefacto(s) no se analizaron por completo: $(Format-ResumenJarNames $incompletosRows)."
        }
        else {
            "Se analizaron $($jars.Count) artefacto(s), incluidos anidados; ninguno quedo marcado como incompleto."
        }
        Nivel = if ($incompletosRows.Count) { 'AMARILLO' } else { 'INFO' }
    }
)
foreach ($lineaResumen in $resumenEjecutivo) {
    $colorResumen = switch ($lineaResumen.Nivel) { 'ROJO' { 'Red' } 'AMARILLO' { 'Yellow' } default { 'Cyan' } }
    $bandera = if ($lineaResumen.Nivel -eq 'ROJO') { '[RED]' } elseif ($lineaResumen.Nivel -eq 'AMARILLO') { '[YELLOW]' } else { '[INFO]' }
    Write-Bar "$bandera $($lineaResumen.Tema): $($lineaResumen.Texto)" $colorResumen
}
Write-Bar "Estado: $($scanSummary.EstadoGeneral)" $(if ($rojos.Count) { 'Red' } elseif ($amarillos.Count) { 'Yellow' } else { 'Gray' })
Write-Bar "$($scanSummary.Rojo) RED | $($scanSummary.Amarillo) YELLOW | $($scanSummary.NoRevisado) UNCHECKED" 'Cyan'
Write-Bar "Cobertura: $($scanSummary.Cobertura); $($scanSummary.Archivos) archivos raiz y $($scanSummary.ArtefactosIncluidosAnidados) artefactos con anidados." 'Gray'
if ($javas.Count) {
    foreach ($gameProcess in $javas) {
        Write-Bar "[INFO] Minecraft: $($gameProcess.Name) (PID: $($gameProcess.ProcessId)) | version: $($gameProcess.Version)" 'Cyan'
    }
}
else {
    Write-Bar '[YELLOW] No se identifico un proceso Minecraft; las comprobaciones de proceso/memoria no se realizaron.' 'Yellow'
}
Write-Bar "[GREEN] Hashes con coincidencia exacta en Modrinth: $($scanSummary.HashesModrinth)." 'Green'
if ($memoriaTotalBytes) { Write-Bar ("[INFO] Memoria leida en javaw: {0:N1} MB (solo lectura)." -f ($memoriaTotalBytes / 1MB)) 'Cyan' }
Write-Bar 'Las referencias JVM, latest.log y Prefetch no prueban que cada clase se haya ejecutado.' 'Gray'
Write-Field 'Tiempo' ('{0:N1} s' -f $reloj.Elapsed.TotalSeconds)

Show-Header '06' 'PRIORITY FINDINGS' 'RED first, then YELLOW; INFO and GREEN checks are grouped separately'
$ordenSecciones = 'Minecraft', 'Mods', 'Processes', 'Memory', 'Files', 'Other Indicators'
foreach ($seccion in $ordenSecciones) {
    $hallazgosSeccion = @($script:Hallazgos | Where-Object { $_.Seccion -eq $seccion })
    if (-not $hallazgosSeccion.Count) { continue }
    Write-Bar "$seccion ($($hallazgosSeccion.Count))" 'Cyan'
    $rojosSeccion = @($hallazgosSeccion | Where-Object Nivel -eq 'ROJO')
    $amarillosSeccion = @($hallazgosSeccion | Where-Object Nivel -eq 'AMARILLO' | Select-Object -First 3)
    $infoSeccion = @($hallazgosSeccion | Where-Object Nivel -eq 'INFO' | Select-Object -First 1)
    $mostrar = @($rojosSeccion) + @($amarillosSeccion) + @($infoSeccion)
    foreach ($hallazgo in $mostrar) {
        $badge = Get-FindingBadge $hallazgo.Nivel $hallazgo.Categoria
        $color = if ($hallazgo.Nivel -eq 'ROJO') { 'Red' } elseif ($hallazgo.Nivel -eq 'AMARILLO') { 'Yellow' } elseif ($badge -eq '[GREEN]') { 'Green' } else { 'Gray' }
        $nombre = Get-FindingDisplayName $hallazgo.Objeto
        $motivoCorto = [string]$hallazgo.Motivo
        if ($hallazgo.Nivel -ne 'ROJO' -and $motivoCorto.Length -gt 150) { $motivoCorto = $motivoCorto.Substring(0, 147) + '...' }
        Write-Bar "$badge $nombre | $motivoCorto" $color
    }
    $omitidosEnConsola = $hallazgosSeccion.Count - $mostrar.Count
    if ($omitidosEnConsola -gt 0) { Write-Bar "$omitidosEnConsola resultado(s) mas en esta seccion; usar -Exportar para ver el detalle completo." 'Gray' }
}

$noRevisadosMostrar = @($noRevisado | Select-Object -First 3)
Write-Bar "[UNCHECKED] $($noRevisado.Count) elemento(s) o fuentes sin revisar." $(if ($noRevisado.Count) { 'Yellow' } else { 'Gray' })
foreach ($omision in $noRevisadosMostrar) { Write-Bar "    $omision" 'Gray' }
if ($noRevisado.Count -gt $noRevisadosMostrar.Count) {
    Write-Bar "$($noRevisado.Count - $noRevisadosMostrar.Count) omision(es) mas; consultar el reporte exportado." 'Gray'
}
$cronologia = @($script:Hallazgos | Where-Object { $_.Hora } | Sort-Object Hora)
if ($cronologia.Count) {
    Write-Bar "Linea de tiempo: $($cronologia.Count) evento(s); primeros 5 mostrados." 'Cyan'
    foreach ($h in @($cronologia | Select-Object -First 5)) {
        Write-Bar ("{0:dd/MM HH:mm:ss}  {1}  {2}" -f $h.Hora, $h.Categoria, (Get-FindingDisplayName $h.Objeto)) 'Gray'
    }
}
if (-not $jars.Count) { Write-Bar '[!] No se analizo ningun jar: usa -Carpeta con la ruta de mods' 'Yellow' }
$script:CompactConsole = $false
if ($redFileCards.Count -or $redEventCards.Count) {
    foreach ($card in (@($redFileCards) + @($redEventCards))) {
        Write-Bar ("[RED] {0} | {1}" -f $card.Name, $card.Description) 'Red'
    }
}
$yellowCardsForConsole = @(@($yellowFileCards) + @($yellowEventCards) | Sort-Object PriorityWeight -Descending)
$yellowCriticalCards = @($yellowCardsForConsole | Where-Object PriorityWeight -ge 800)
$yellowOtherCards = @($yellowCardsForConsole | Where-Object PriorityWeight -lt 800)
$yellowConsoleLimit = [Math]::Max(0, 5 - $yellowCriticalCards.Count)
$yellowCardsToShow = @($yellowCriticalCards) + @($yellowOtherCards | Select-Object -First $yellowConsoleLimit)
foreach ($card in $yellowCardsToShow) {
    Write-Bar ("[YELLOW] {0} | {1}" -f $card.Name, $card.Description) 'Yellow'
}
if ($yellowCardsForConsole.Count -gt $yellowCardsToShow.Count) {
    Write-Bar "$($yellowCardsForConsole.Count - $yellowCardsToShow.Count) additional YELLOW cards; use -Exportar to review all evidence." 'Gray'
}
if ($infoEventCards.Count) { Write-Bar "[INFO] $($infoEventCards.Count) contextual findings are grouped under Additional Findings in the HTML report." 'Gray' }
if ($greenFileCards.Count) {
    Write-Bar "[GREEN] $($greenFileCards.Count) file checks completed. A Modrinth hash match is metadata, not a safety certification." 'Green'
}
$noRevisadosMostrar = @($limitationItems | Select-Object -First 3)
Write-Bar "[UNCHECKED] $($scanSummary.NoRevisado) source(s) or checks could not be completed." $(if ($scanSummary.NoRevisado) { 'Yellow' } else { 'Gray' })
foreach ($omision in $noRevisadosMostrar) { Write-Bar "    $omision" 'Gray' }
if ($scanSummary.NoRevisado -gt $noRevisadosMostrar.Count) {
    Write-Bar "$($scanSummary.NoRevisado - $noRevisadosMostrar.Count) additional limitations are available in the exported report." 'Gray'
}
if (-not $jars.Count) { Write-Bar '[UNCHECKED] No JAR files were analyzed; provide a mods folder path.' 'Yellow' }

if ($Exportar) {
    try {
        $null = New-Item -ItemType Directory -Path $Exportar -Force -ErrorAction Stop
        $base = Join-Path (Resolve-Path -LiteralPath $Exportar).ProviderPath ('ModTrace_{0:yyyyMMdd_HHmmss}' -f (Get-Date))
        $datos = [ordered]@{ Fecha = (Get-Date).ToString('s'); Equipo = $env:COMPUTERNAME; InicioJuego = "$inicio"
            ResumenGeneral = $scanSummary; ResumenPresentacion = $scanSummary; Resumen = $resumenEjecutivo
            Hallazgos = $script:Hallazgos.ToArray(); Archivos = $tabla.ToArray(); CodigoDetectado = $script:CodigoDetectado.ToArray()
            ClientSummary = $clientSummary.ToArray(); ExternalSignatures = $externalSignatures.ToArray()
            NoRevisado = $noRevisado; ProcesosPadre = $script:ParentProcessInfo.ToArray()
            MemoriaLeidaPorPid = $script:MemoryBytesByPid
        }
        $datos | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath "$base.json" -Encoding UTF8
        $htmlLines = New-Object System.Collections.Generic.List[string]
        $htmlLines.Add('<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">')
        $htmlLines.Add('<title>ModTrace | Trace Forensics</title>')
        $htmlLines.Add('<style>:root{color-scheme:dark;--bg:#0b1018;--panel:#121b27;--line:#283747;--text:#e7edf5;--muted:#99a9b9;--red:#ff7777;--yellow:#f2c66d;--green:#73d6a0;--blue:#8fc8ff}*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.5 Segoe UI,Arial,sans-serif}main{max-width:1120px;margin:auto;padding:28px 20px 56px}h1{font-size:27px;margin:0}h2{font-size:18px;margin:0 0 12px}.sub{color:var(--muted);margin:4px 0 18px}.panel{background:var(--panel);border:1px solid var(--line);border-radius:11px;padding:16px;margin:12px 0}.summary-grid{display:grid;grid-template-columns:repeat(3,minmax(110px,1fr));gap:9px}.metric{background:#0d1520;border:1px solid var(--line);border-radius:8px;padding:10px 12px;color:var(--muted);font-size:12px}.metric strong{display:block;font-size:21px;margin-top:2px;color:var(--text)}.red{color:var(--red)}.yellow{color:var(--yellow)}.green{color:var(--green)}.info{color:var(--blue)}.badge{display:inline-block;border-radius:5px;padding:2px 7px;font-size:11px;font-weight:700;letter-spacing:.03em;margin-right:8px}.badge.red{background:#3b2027}.badge.yellow{background:#3b321d}.badge.green{background:#183328}.badge.info{background:#1b2c3b}.muted,small{color:var(--muted)}.overview{display:flex;gap:8px;flex-wrap:wrap}.chip{border:1px solid var(--line);border-radius:7px;padding:8px 10px;background:#0d1520}.result{border:1px solid var(--line);border-radius:8px;padding:11px 12px;margin:8px 0;background:#0d1520}.result-heading{display:flex;align-items:center;gap:3px;overflow-wrap:anywhere}.result p{margin:6px 0}.result details{margin-top:8px}details{border:1px solid var(--line);border-radius:8px;background:#0d1520;margin:8px 0}details>summary{cursor:pointer;list-style:none;padding:10px 12px}details>summary::-webkit-details-marker{display:none}details>summary:before{content:"+";display:inline-block;width:18px;color:var(--muted);font-weight:bold}details[open]>summary:before{content:"-"}details.section{background:var(--panel)}details.section>summary{font-weight:650}.detail-body{padding:0 13px 12px;color:var(--muted);overflow-wrap:anywhere}.detail-body p{margin:7px 0}.notice{color:var(--muted);font-size:13px;margin:12px 0 0}footer{margin-top:20px;color:var(--muted);font-size:12px}@media(max-width:620px){main{padding:18px 12px}.summary-grid{grid-template-columns:repeat(2,minmax(0,1fr))}.panel{padding:12px}}</style></head><body><main>')
        $htmlLines.Add('<header><h1>ModTrace</h1><p class="sub">Trace Forensics · Local Minecraft Java review</p></header>')
        $statusClass = if ($scanSummary.RedCards) { 'red' } elseif ($scanSummary.YellowCards -or $scanSummary.NoRevisado) { 'yellow' } else { 'info' }
        $htmlLines.Add('<section class="panel"><h2>Scan Summary</h2><p class="' + $statusClass + '"><strong>' + (ConvertTo-HtmlText $scanSummary.EstadoGeneral) + '</strong></p><div class="summary-grid">')
        $htmlLines.Add('<div class="metric"><span class="red">RED</span><strong>' + $scanSummary.RedCards + '</strong></div>')
        $htmlLines.Add('<div class="metric"><span class="yellow">YELLOW</span><strong>' + $scanSummary.YellowCards + '</strong></div>')
        $htmlLines.Add('<div class="metric"><span class="yellow">UNCHECKED</span><strong>' + $scanSummary.NoRevisado + '</strong></div></div></section>')

        $htmlLines.Add('<section class="panel"><h2>Minecraft Overview</h2><div class="overview">')
        if ($javas.Count) {
            foreach ($gameProcess in $javas) {
                $versionLabel = if ($gameProcess.Version) { [string]$gameProcess.Version } else { 'Version not available' }
                $htmlLines.Add('<span class="chip"><span class="badge info">[INFO]</span><strong>' +
                    (ConvertTo-HtmlText "$($gameProcess.Name) (PID: $($gameProcess.ProcessId))") + '</strong> · ' +
                    (ConvertTo-HtmlText $versionLabel) + '</span>')
                foreach ($parentInfo in ($script:ParentProcessInfo | Where-Object MinecraftPid -eq $gameProcess.ProcessId)) {
                    $htmlLines.Add('<span class="chip">Parent process: ' +
                        (ConvertTo-HtmlText "$($parentInfo.Name) (PID: $($parentInfo.ProcessId))") + '</span>')
                }
            }
        }
        else {
            $htmlLines.Add('<span class="chip yellow">[UNCHECKED] Minecraft process not identified.</span>')
        }
        $htmlLines.Add('</div></section>')

        $priorityFileCards = @($redFileCards) + @($yellowFileCards)
        $priorityEventCards = @($redEventCards) + @($yellowEventCards)
        $priorityPaths = @{}
        foreach ($card in $priorityFileCards) { $priorityPaths[[string]$card.Record.Ruta] = $true }
        $htmlLines.Add('<section class="panel"><h2>Priority Findings</h2>')
        if (-not ($priorityFileCards.Count + $priorityEventCards.Count)) {
            $htmlLines.Add('<p class="muted">No RED or YELLOW findings were recorded.</p>')
        }
        foreach ($card in $priorityFileCards) { Add-UIHtmlCard $htmlLines $card }
        foreach ($card in $priorityEventCards) { Add-UIHtmlCard $htmlLines $card }
        $htmlLines.Add('</section>')

        $matchedClientCount = @($clientSummary | Where-Object { $_.Evidence.Count }).Count
        $htmlLines.Add('<details class="section"><summary>Client Evidence <span class="muted">(' + $matchedClientCount + ' clients with indicators; ' + $clientSummary.Count + ' listed)</span></summary>')
        foreach ($clientRow in $clientSummary) {
            $clientClass = if ($clientRow.Flag -eq '[RED]') { 'red' } elseif ($clientRow.Flag -eq '[YELLOW]') { 'yellow' } else { 'info' }
            $htmlLines.Add('<article class="result"><div class="result-heading"><span class="badge ' + $clientClass + '">' +
                (ConvertTo-HtmlText $clientRow.Flag) + '</span><strong>' + (ConvertTo-HtmlText $clientRow.Client) +
                '</strong></div><p>' + (ConvertTo-HtmlText $clientRow.Status) + '</p>')
            foreach ($evidence in @($clientRow.Evidence)) {
                $htmlLines.Add('<p class="muted">' + (ConvertTo-HtmlText $evidence) + '</p>')
            }
            if ($clientRow.Sources.Count) {
                $htmlLines.Add('<details><summary>Sources and validation</summary><div class="detail-body">')
                foreach ($source in $clientRow.Sources) { $htmlLines.Add('<p><strong>Source:</strong> ' + (ConvertTo-HtmlText $source) + '</p>') }
                $htmlLines.Add('<p>Sample-tested: ' + (ConvertTo-HtmlText (($clientRow.Tested | ForEach-Object { if ($_ ) { 'yes' } else { 'no' } } | Select-Object -Unique) -join ', ')) + '</p></div></details>')
            }
            $htmlLines.Add('</article>')
        }
        $htmlLines.Add('</details>')

        $htmlLines.Add('<details class="section"><summary>Additional Findings <span class="muted">(' + $infoEventCards.Count + ' contextual findings)</span></summary>')
        foreach ($card in $infoEventCards) { Add-UIHtmlCard $htmlLines $card }
        if (-not $infoEventCards.Count) { $htmlLines.Add('<p class="detail-body muted">No additional contextual findings.</p>') }
        $htmlLines.Add('</details>')

        $installedCards = @($uiFileCards | Where-Object { $_.IsInstalledMod -and -not $priorityPaths.ContainsKey([string]$_.Record.Ruta) -and -not $_.Record.AnalisisIncompleto })
        $otherFileCards = @($uiFileCards | Where-Object { -not $_.IsInstalledMod -and -not $priorityPaths.ContainsKey([string]$_.Record.Ruta) -and -not $_.Record.AnalisisIncompleto })
        $installedTotal = @($uiFileCards | Where-Object IsInstalledMod).Count
        $htmlLines.Add('<details class="section"><summary>Installed Mods <span class="muted">(' + $installedTotal + ' entries; priority entries shown above)</span></summary>')
        if ($greenFileCards.Count) {
            $htmlLines.Add('<p class="detail-body"><span class="badge green">GREEN</span>' + $greenFileCards.Count +
                ' exact Modrinth hash matches. A hash match is not a safety certification.</p>')
        }
        foreach ($card in $installedCards) { Add-UIHtmlCard $htmlLines $card }
        if ($priorityFileCards.Count -and -not $installedCards.Count) {
            $htmlLines.Add('<p class="detail-body muted">Priority mod findings are shown above to avoid duplicate cards.</p>')
        }
        if (-not $installedTotal) { $htmlLines.Add('<p class="detail-body muted">No installed mod JARs were identified.</p>') }
        $htmlLines.Add('</details>')

        $priorityNonModCount = @($priorityFileCards | Where-Object { -not $_.IsInstalledMod }).Count
        $htmlLines.Add('<details class="section"><summary>Files <span class="muted">(' + $otherFileCards.Count + ' remaining analyzed JARs)</span></summary>')
        foreach ($card in $otherFileCards) { Add-UIHtmlCard $htmlLines $card }
        if ($priorityNonModCount -and -not $otherFileCards.Count) {
            $htmlLines.Add('<p class="detail-body muted">Priority file findings are shown above to avoid duplicate cards.</p>')
        }
        if (-not ($otherFileCards.Count + $priorityNonModCount)) { $htmlLines.Add('<p class="detail-body muted">No additional JAR files in this group.</p>') }
        $htmlLines.Add('</details>')

        $htmlLines.Add('<details class="section"><summary>Code Analysis <span class="muted">(' + $script:CodigoDetectado.Count + ' indicators; attached to their file cards where possible)</span></summary>')
        foreach ($code in $orphanCode) {
            $htmlLines.Add('<article class="result"><div class="result-heading"><span class="badge yellow">[YELLOW]</span><strong>' +
                (ConvertTo-HtmlText $code.Indicador) + '</strong></div><p class="muted">Unlinked code indicator; review in context.</p><details><summary>Technical details</summary><div class="detail-body">')
            $htmlLines.Add('<p><strong>Type:</strong> ' + (ConvertTo-HtmlText $code.Tipo) + '</p><p><strong>Location:</strong> ' +
                (ConvertTo-HtmlText $code.Ubicacion) + '</p><p><strong>Source:</strong> ' +
                (ConvertTo-HtmlText $code.OrigenCoincidencia) + '</p><p><strong>Full path:</strong> ' +
                (ConvertTo-HtmlText $code.Ruta) + '</p></div></details></article>')
        }
        if (-not $orphanCode.Count) {
            $htmlLines.Add('<p class="detail-body muted">Detailed code indicators are included with the related file cards above; no orphan code indicators.</p>')
        }
        $htmlLines.Add('</details>')

        $incompletePriorityPaths = @{}
        foreach ($card in $priorityFileCards) {
            if ($card.Record.AnalisisIncompleto) { $incompletePriorityPaths[[string]$card.Record.Ruta] = $true }
        }
        $otherIncompleteRows = @($incompletosRows | Where-Object { -not $incompletePriorityPaths.ContainsKey([string]$_.Ruta) })
        $htmlLines.Add('<details class="section"><summary>Scan Limitations <span class="muted">(' + $scanSummary.NoRevisado + ' items)</span></summary>')
        if (-not $scanSummary.NoRevisado) { $htmlLines.Add('<p class="detail-body muted">No scan limitations were recorded.</p>') }
        foreach ($omision in $noRevisado) {
            $htmlLines.Add('<article class="result"><div class="result-heading"><span class="badge yellow">[UNCHECKED]</span><strong>' +
                (ConvertTo-HtmlText (Get-UILimitationTitle ([string]$omision))) + '</strong></div><p>' +
                (ConvertTo-HtmlText (Get-UILimitationDescription $omision)) + '</p><details><summary>Original limitation</summary><div class="detail-body">' +
                (ConvertTo-HtmlText $omision) + '</div></details></article>')
        }
        foreach ($row in $otherIncompleteRows) {
            $htmlLines.Add('<article class="result"><div class="result-heading"><span class="badge yellow">[UNCHECKED]</span><strong>' +
                (ConvertTo-HtmlText (Get-FindingDisplayName $row.Ruta)) + '</strong></div><p>File analysis did not complete; conclusions about this file are limited.</p><details><summary>Technical details</summary><div class="detail-body"><p><strong>Full path:</strong> ' +
                (ConvertTo-HtmlText $row.Ruta) + '</p><p><strong>Analysis notes:</strong> ' +
                (ConvertTo-HtmlText $row.ModTraceExplicacion) + '</p></div></details></article>')
        }
        $htmlLines.Add('</details>')

        $systemDetails = '<details class="section"><summary>System</summary><div class="detail-body"><p>Computer: ' +
        (ConvertTo-HtmlText $env:COMPUTERNAME) + '</p><p>Windows: ' +
        (ConvertTo-HtmlText ([Environment]::OSVersion.VersionString)) + '</p><p>PowerShell: ' +
        (ConvertTo-HtmlText $PSVersionTable.PSVersion.ToString()) + '</p><p>Administrator access: ' +
        $(if ($admin) { 'Available' } else { 'Not available; some checks may be incomplete.' }) + '</p></div></details>'
        $htmlLines.Add($systemDetails)

        $htmlLines.Add('<details class="section"><summary>Event Timeline <span class="muted">(' + $cronologia.Count + ' events)</span></summary>')
        foreach ($evento in $cronologia) {
            $timelineText = "{0:yyyy-MM-dd HH:mm:ss} | {1} | {2}" -f $evento.Hora, $evento.Categoria, $evento.Objeto
            $htmlLines.Add('<p class="detail-body">' + (ConvertTo-HtmlText $timelineText) + '</p>')
        }
        if (-not $cronologia.Count) { $htmlLines.Add('<p class="detail-body muted">No timestamped events were recorded.</p>') }
        $htmlLines.Add('</details><footer>Local report. No known indicators does not mean the system is clean. Yellow indicators require context; a Modrinth hash match is not a security guarantee.</footer></main></body></html>')
        $htmlLines | Set-Content -LiteralPath "$base.html" -Encoding UTF8
        Write-Bar "Report: $base.json and .html" 'Cyan'
    }
    catch { Write-Bar "Export failed: $($_.Exception.Message)" 'Red' }
}

if (-not $NoPause) { Write-Host ''; $null = Read-Host '  Press Enter to exit' }
