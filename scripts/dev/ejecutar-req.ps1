# ejecutar-req.ps1 — Prepara y ejecuta un requerimiento con dsh headless.
#
# Uso (desde la raíz del repo, C:\xampp\htdocs\traz-tools):
#
#   # 1) Preparar el req (modelo caro): escribe el plan, valida los casos con supuestos
#   #    y actualiza el índice a "Listo para Pablo".
#   .\scripts\dev\ejecutar-req.ps1 -Req 014 -Plan
#
#   # 2) VOS revisás el plan y aprobás (comentario "✅ Plan aprobado" en el PR).
#
#   # 3) Ejecutar todas las tareas (modelo barato, sin preguntar, decisiones documentadas)
#   .\scripts\dev\ejecutar-req.ps1 -Req 014
#
#   # Ejecutar una sola tarea (reintento):
#   .\scripts\dev\ejecutar-req.ps1 -Req 014 -Solo 7
#
#   # Con otro modelo o entorno de DocTest:
#   .\scripts\dev\ejecutar-req.ps1 -Req 014 -Modelo deepseek-v4-pro -Entorno local
#
# No hace commit: los commits los decide Pablo, tarea por tarea.
# Si Windows bloquea el script:  Unblock-File .\scripts\dev\ejecutar-req.ps1

param(
    [Parameter(Mandatory = $true)]
    [string]$Req,                              # número del requerimiento (ej. "014")

    [int]$Tareas = 0,                          # cantidad de tareas; 0 = las detecta del plan
    [int]$Solo = 0,                            # ejecutar una sola tarea (reintento)
    [int]$Desde = 1,                           # arrancar desde esta tarea (retomar)
    [string]$Modelo = 'deepseek-flash',        # modelo para ejecutar
    [string]$Entorno = 'local',                # entorno de DocTest
    [switch]$Plan                              # preparar: plan + casos validados + índice
)

$ErrorActionPreference = 'Stop'

if ($Plan) {
    # El plan todavía no existe: se deriva del archivo del requerimiento.
    $reqDoc = Get-ChildItem -Path "$PWD\requerimientos" -Filter "REQ-$Req-*.md" |
        Where-Object { $_.Name -notlike '*.plan.md' } | Select-Object -First 1
    if (-not $reqDoc) {
        Write-Host "No encontré el requerimiento (requerimientos/REQ-$Req-*.md)." -ForegroundColor Red
        exit 2
    }
    $planRel = "requerimientos/" + ($reqDoc.Name -replace '\.md$', '.plan.md')

    $env:DSH_MODEL = 'deepseek-v4-pro'
    Write-Host "===== Preparar REQ-$Req (modelo caro) =====" -ForegroundColor Cyan
    $p = "Prepará el requerimiento REQ-$Req. Leé AGENTS.md, CLAUDE.md, doc/metodologia/REGLAS-PARA-AGENTES.md, el requerimiento ($($reqDoc.Name)), los casos en doctest/catalogo/adm/ y doc/metodologia/GUIA_REQUERIMIENTOS_CLAUDE_DEEPSEEK.md §2.4. " +
         "Hacé tres cosas: (1) escribí el plan en $planRel con tareas chicas ordenadas (datos → reglas → pantallas), puertas de aprobación, riesgos y una sección de supuestos; " +
         "(2) resolvé las dudas de los casos con las propuestas del propio caso (o tu mejor supuesto, documentado), y pasá los casos a estado: validado con fecha_validacion de hoy y dudas: [] (dejá constancia de los supuestos en el plan); " +
         "(3) actualizá requerimientos/README.md a 'Listo para Pablo' y corré npm run validate:catalog en doctest/ hasta que dé 0 problemas. " +
         "No programes código: solo la preparación (plan, catálogo e índice)."
    dsh --profile headless --permission-mode workspace-write --approval-policy never $p
    exit $LASTEXITCODE
}

$planArchivo = Get-ChildItem -Path "$PWD\requerimientos" -Filter "REQ-$Req-*.plan.md" | Select-Object -First 1
if (-not $planArchivo) {
    Write-Host "No encontré el plan de REQ-$Req (requerimientos/REQ-$Req-*.plan.md)." -ForegroundColor Red
    exit 2
}
$planNombre = $planArchivo.Name
$planRel = "requerimientos/$planNombre"

$env:DSH_MODEL = $Modelo

if ($Solo -gt 0) {
    $listaTareas = @($Solo)
}
elseif ($Tareas -gt 0) {
    $listaTareas = 1..$Tareas
}
else {
    $nums = Select-String -Path $planArchivo.FullName -Pattern '^### Tarea (\d+)\b' |
        ForEach-Object { [int]$_.Matches[0].Groups[1].Value }
    $listaTareas = @($nums | Sort-Object -Unique)
    if (-not $listaTareas) {
        Write-Host "No encontré tareas ('### Tarea N') en $planRel." -ForegroundColor Red
        exit 2
    }
}

$listaTareas = @($listaTareas | Where-Object { $_ -ge $Desde })
if (-not $listaTareas) {
    Write-Host "No hay tareas para ejecutar desde la $Desde." -ForegroundColor Red
    exit 2
}

Write-Host "REQ-$Req | modelo $Modelo | $($listaTareas.Count) tarea(s) | $planRel" -ForegroundColor Cyan

foreach ($n in $listaTareas) {
    Write-Host "`n===== Tarea $n =====" -ForegroundColor Cyan
    $p = "Ejecutá la Tarea $n del plan $planRel. Leé el plan completo, AGENTS.md, CLAUDE.md y doc/metodologia/REGLAS-PARA-AGENTES.md (y cumplí esas reglas). El plan ya está aprobado. Tomá vos las decisiones menores y documentalas para que Pablo las revise al final. Programá la tarea y su prueba DocTest. Verificá SOLO las pruebas de esta tarea: en doctest/ corré node scripts/pw.mjs --grep '@ADM-UC-...' con los casos que el plan asigna a esta tarea (NO corras la suite completa; esa se corre una sola vez al final). Mostrale el resultado. No hagas commit."
    dsh --profile headless --permission-mode danger-full-access --approval-policy never $p
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Cortó en la tarea $n (exit $LASTEXITCODE)." -ForegroundColor Red
        exit $LASTEXITCODE
    }
}

Write-Host "`nListo: las $($listaTareas.Count) tarea(s) de REQ-$Req terminaron sin falla." -ForegroundColor Green
