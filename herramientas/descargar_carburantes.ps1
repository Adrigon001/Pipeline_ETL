
param(
    [string]$Desde = "2026-08-01",
    [string]$Hasta = "2026-08-31",
    [string]$Destino = "$HOME\Downloads\carburantes"
)

$ProgressPreference = "SilentlyContinue"
New-Item -ItemType Directory -Force -Path $Destino | Out-Null
$base = "https://energia.serviciosmin.gob.es/ServiciosRestCarburantes/PreciosCarburantes/EstacionesTerrestresHist"
$cabeceras = @{ "Accept" = "application/json"; "User-Agent" = "cunef-etl-trabajo2" }

$fecha = [datetime]::ParseExact($Desde, "yyyy-MM-dd", $null)
$fin = [datetime]::ParseExact($Hasta, "yyyy-MM-dd", $null)

while ($fecha -le $fin) {
    $fichero = "$Destino\precios_$($fecha.ToString('yyyy-MM-dd')).json"
    if (Test-Path $fichero) {
        Write-Host "Ya estaba: $($fecha.ToString('yyyy-MM-dd'))"
    }
    else {
        $url = "$base/$($fecha.ToString('dd-MM-yyyy'))"
        Invoke-WebRequest -Uri $url -Headers $cabeceras -OutFile $fichero -UseBasicParsing -TimeoutSec 120
        $datos = Get-Content $fichero -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($datos.ResultadoConsulta -ne "OK" -or $datos.ListaEESSPrecio.Count -eq 0) {
            Remove-Item $fichero
            Write-Host "FALLO $($fecha.ToString('yyyy-MM-dd')): $($datos.ResultadoConsulta)"
        }
        else {
            Write-Host "$($fecha.ToString('yyyy-MM-dd')): $($datos.ListaEESSPrecio.Count) gasolineras"
        }
        Start-Sleep -Seconds 1
    }
    $fecha = $fecha.AddDays(1)
}