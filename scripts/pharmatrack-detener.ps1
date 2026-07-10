# Apaga todo lo que enciende "PharmaTrack - Iniciar.bat":
# backend, frontend (con todos sus procesos) y el hotspot.

# Desde el proceso que escucha el puerto, sube por los padres (uvicorn ->
# poetry -> powershell de la ventana) y regresa el mas alto que sea "nuestro".
# Matar solo al que escucha no sirve: el --reload de uvicorn lo revive.
function Get-TopKillable($processId) {
  $nuestros = 'python','node','poetry','uvicorn','corepack','yarn','cmd','powershell','pwsh'
  $top = $processId
  $cur = $processId
  while ($true) {
    $pp = (Get-CimInstance Win32_Process -Filter "ProcessId=$cur" -ErrorAction SilentlyContinue).ParentProcessId
    if (-not $pp -or $pp -eq $PID) { break }
    $pproc = Get-Process -Id $pp -ErrorAction SilentlyContinue
    if (-not $pproc -or $nuestros -notcontains $pproc.ProcessName) { break }
    $top = $pp; $cur = $pp
  }
  $top
}

# 1) Backend (8000) y frontend (3030): matar el arbol completo desde arriba
foreach ($port in 8000, 3030) {
  Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty OwningProcess -Unique |
    ForEach-Object {
      $top = Get-TopKillable $_
      Write-Host "Puerto $port -> cerrando arbol de procesos (PID $top)..."
      taskkill /PID $top /T /F | Out-Null
    }
}

# 2) Ventanas "PharmaTrack ..." que hayan quedado abiertas (consola clasica)
Get-Process powershell -ErrorAction SilentlyContinue |
  Where-Object { $_.Id -ne $PID -and $_.MainWindowTitle -like '*PharmaTrack*' } |
  ForEach-Object {
    Write-Host "Cerrando ventana '$($_.MainWindowTitle)' (PID $($_.Id))..."
    taskkill /PID $_.Id /T /F | Out-Null
  }

# 3) Apagar el hotspot (misma API WinRT que usa pharmatrack-hotspot.ps1)
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Networking.Connectivity.NetworkInformation,Windows.Networking.Connectivity,ContentType=WindowsRuntime]
$null = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager,Windows.Networking.NetworkOperators,ContentType=WindowsRuntime]
$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
  $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1'
})[0]
function Await($WinRtTask, $ResultType) {
  $netTask = $asTaskGeneric.MakeGenericMethod($ResultType).Invoke($null, @($WinRtTask))
  $netTask.Wait(-1) | Out-Null
  $netTask.Result
}
$apagado = $false
foreach ($p in @([Windows.Networking.Connectivity.NetworkInformation]::GetConnectionProfiles())) {
  try {
    $mgr = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager]::CreateFromConnectionProfile($p)
    if ("$($mgr.TetheringOperationalState)" -eq 'On') {
      $r = Await ($mgr.StopTetheringAsync()) ([Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult])
      Write-Host "Hotspot apagado ($($r.Status))" -ForegroundColor Green
    } else {
      Write-Host "Hotspot: ya estaba apagado"
    }
    $apagado = $true
    break
  } catch { }
}
if (-not $apagado) { Write-Host "Hotspot: no se pudo consultar el estado" -ForegroundColor Yellow }

Write-Host "Listo. Todo apagado." -ForegroundColor Green
