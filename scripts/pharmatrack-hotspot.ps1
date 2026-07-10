# Enciende el hotspot de Windows por la API de WinRT.
# A diferencia de Configuracion, funciona SIN internet: si no hay conexion
# activa, intenta con cualquier perfil de red guardado.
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

$profiles = @([Windows.Networking.Connectivity.NetworkInformation]::GetInternetConnectionProfile()) +
            @([Windows.Networking.Connectivity.NetworkInformation]::GetConnectionProfiles()) |
            Where-Object { $_ -ne $null }

foreach ($p in $profiles) {
  try {
    $mgr = [Windows.Networking.NetworkOperators.NetworkOperatorTetheringManager]::CreateFromConnectionProfile($p)
    if ("$($mgr.TetheringOperationalState)" -eq 'On') {
      Write-Host "Hotspot ya estaba encendido (192.168.137.1)" -ForegroundColor Green
      exit 0
    }
    Write-Host "Encendiendo hotspot con perfil '$($p.ProfileName)'..."
    $r = Await ($mgr.StartTetheringAsync()) ([Windows.Networking.NetworkOperators.NetworkOperatorTetheringOperationResult])
    if ("$($r.Status)" -eq 'Success') {
      $cfg = $mgr.GetCurrentAccessPointConfiguration()
      Write-Host "Hotspot ON -> SSID: $($cfg.Ssid)  Password: $($cfg.Passphrase)  IP: 192.168.137.1" -ForegroundColor Green
      exit 0
    }
    Write-Host "  fallo con este perfil: $($r.Status) $($r.AdditionalErrorMessage)" -ForegroundColor Yellow
  } catch {
    Write-Host "  perfil '$($p.ProfileName)': $($_.Exception.Message)" -ForegroundColor Yellow
  }
}
Write-Host "No se pudo encender el hotspot. Revisa que el Wi-Fi (el radio) este activado." -ForegroundColor Red
exit 1
