# Lecture Flux par nom de colonne, sans transmettre le jeton sur la ligne de commande hôte.
function Get-IotPoints([string]$Mode,[string]$Range='-5m',[switch]$Latest) {
    $q='from(bucket:"iot-measures") |> range(start:'+ $Range +') |> filter(fn:(r)=>r._measurement=="mesures" and (r._field=="temperature" or r._field=="humidite"))'
    if ($Latest) { $q+=' |> last()' }
    $q+=' |> keep(columns:["_time","source","_field","_value"]) |> group()'
    $sh='export INFLUX_TOKEN="$DOCKER_INFLUXDB_INIT_ADMIN_TOKEN"; influx query -o iot-project --raw "$1"'
    if ($Mode -eq 'docker') {
        $csv=docker compose exec -T influxdb sh -c $sh sh $q
    } else {
        $csv=kubectl --context docker-desktop -n entrepot-demo exec deploy/influxdb -- sh -c $sh sh $q
    }
    if ($LASTEXITCODE) { throw "Lecture InfluxDB $Mode impossible" }
    $csv | Where-Object { $_ -match '^,' } | ForEach-Object { $_ -replace '^,','' } | ConvertFrom-Csv
}

function Test-IotPoint($Rows,$Sample) {
    $ms=([datetimeoffset]$Sample.timestamp).ToUnixTimeMilliseconds()
    foreach ($field in 'temperature','humidite') {
        $match=$Rows | Where-Object {
            $_.source -ceq $Sample.source -and $_._field -eq $field -and
            ([datetimeoffset]$_._time).ToUnixTimeMilliseconds() -eq $ms -and
            [double]$_._value -eq $Sample.$field
        }
        if (!$match) { return $false }
    }
    return $true
}
