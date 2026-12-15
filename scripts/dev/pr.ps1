# pr.ps1 — Operaciones de pull request desde la consola, sin `gh`.
#
# Usa el token que git ya tiene guardado (Credential Manager) y la API de GitHub.
# Funciona en el repo actual; para el submódulo, corrélo parado en su carpeta.
#
# Uso:
#   .\scripts\dev\pr.ps1 new -Titulo "REQ-013: Actividad, auditoría e inicio del Portal" -Plan requerimientos/REQ-013-administracion-actividad-y-auditoria.plan.md
#   .\scripts\dev\pr.ps1 approve-plan -Pr 709
#   .\scripts\dev\pr.ps1 comment -Pr 709 -Texto "cambio pedido en el renglón X"
#   .\scripts\dev\pr.ps1 ready -Pr 709
#   .\scripts\dev\pr.ps1 merge -Pr 709
#
# `new` crea el PR EN BORRADOR por defecto.

param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('new', 'approve-plan', 'comment', 'ready', 'merge')]
    [string]$Accion,

    [int]$Pr = 0,                     # número del PR (para approve-plan/comment/ready/merge)
    [string]$Titulo = '',             # título del PR nuevo
    [string]$Plan = '',               # ruta del plan (para la descripción)
    [string]$Cuerpo = '',             # descripción del PR nuevo
    [string]$Texto = '',              # texto del comentario
    [string]$Base = 'develop',        # rama destino del PR nuevo
    [switch]$NoBorrador               # crear el PR listo (no borrador)
)

$ErrorActionPreference = 'Stop'
$env:GIT_TERMINAL_PROMPT = '0'

# --- Token y repositorio -----------------------------------------------------
$cred = "protocol=https`nhost=github.com`n" | git credential fill
$linea = $cred | Where-Object { $_ -like 'password=*' }
if (-not $linea) { Write-Host 'No hay credencial de GitHub guardada para git.' -ForegroundColor Red; exit 2 }
$token = $linea.Substring(9)

$remoto = git remote get-url origin 2>$null
if ($remoto -notmatch 'github\.com[:/](?<owner>[^/]+)/(?<repo>[^/.]+)') {
    Write-Host "No pude leer owner/repo del remoto: $remoto" -ForegroundColor Red
    exit 2
}
$owner = $Matches.owner
$repo = $Matches.repo
$headers = @{ Authorization = "token $token"; Accept = 'application/vnd.github+json'; 'User-Agent' = 'dsh-pr-helper' }

function Invoke-GitHub([string]$Metodo, [string]$Ruta, $Datos = $null) {
    $uri = "https://api.github.com$Ruta"
    if ($null -eq $Datos) {
        return Invoke-RestMethod -Uri $uri -Method $Metodo -Headers $headers
    }
    $json = $Datos | ConvertTo-Json -Depth 8
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    return Invoke-RestMethod -Uri $uri -Method $Metodo -Headers $headers -Body $bytes -ContentType 'application/json; charset=utf-8'
}

switch ($Accion) {
    'new' {
        $rama = git branch --show-current
        if (-not $Titulo) { $Titulo = $rama }
        if (-not $Cuerpo) {
            $Cuerpo = if ($Plan) { "Plan para revisar: $Plan" } else { '' }
        }
        $datos = @{
            title = $Titulo
            head  = $rama
            base  = $Base
            body  = $Cuerpo
            draft = (-not $NoBorrador)
        }
        $creado = Invoke-GitHub 'POST' "/repos/$owner/$repo/pulls" $datos
        Write-Host "PR #$($creado.number) creado (borrador=$($creado.draft)): $($creado.html_url)" -ForegroundColor Green
    }

    'approve-plan' {
        if ($Pr -le 0) { Write-Host 'Falta -Pr <número>.' -ForegroundColor Red; exit 2 }
        $datos = @{ body = '✅ Plan aprobado' }
        $c = Invoke-GitHub 'POST' "/repos/$owner/$repo/issues/$Pr/comments" $datos
        Write-Host "Comentario '✅ Plan aprobado' publicado en el PR #${Pr}: $($c.html_url)" -ForegroundColor Green
    }

    'comment' {
        if ($Pr -le 0 -or -not $Texto) { Write-Host 'Faltan -Pr <número> y -Texto "...".' -ForegroundColor Red; exit 2 }
        $datos = @{ body = $Texto }
        $c = Invoke-GitHub 'POST' "/repos/$owner/$repo/issues/$Pr/comments" $datos
        Write-Host "Comentario publicado en el PR #${Pr}: $($c.html_url)" -ForegroundColor Green
    }

    'ready' {
        if ($Pr -le 0) { Write-Host 'Falta -Pr <número>.' -ForegroundColor Red; exit 2 }
        $actual = Invoke-GitHub 'GET' "/repos/$owner/$repo/pulls/$Pr"
        $mutation = 'mutation { markPullRequestReadyForReview(input:{pullRequestId:"' + $actual.node_id + '"}) { pullRequest { isDraft } } }'
        $g = Invoke-GitHub 'POST' '/graphql' @{ query = $mutation }
        Write-Host "PR #$Pr listo para revisión (draft=$($g.data.markPullRequestReadyForReview.pullRequest.isDraft))" -ForegroundColor Green
    }

    'merge' {
        if ($Pr -le 0) { Write-Host 'Falta -Pr <número>.' -ForegroundColor Red; exit 2 }
        $datos = @{ merge_method = 'merge'; commit_title = "Merge pull request #$Pr from $owner/$repo" }
        $m = Invoke-GitHub 'PUT' "/repos/$owner/$repo/pulls/$Pr/merge" $datos
        Write-Host "PR #$Pr mergeado=$($m.merged) sha=$($m.sha)" -ForegroundColor Green
    }
}
