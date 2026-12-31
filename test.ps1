# Compare trois publications fraîches aux points renvoyés par les deux panneaux.
#Requires -Version 7.4
param([ValidateSet('docker','k8s')]$Mode='docker')
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$port=13000
$forward=$null
try {
    if ($Mode -eq 'k8s') {
        $port=13001
        $forward=Start-Process kubectl -ArgumentList "--context docker-desktop -n entrepot-demo port-forward svc/grafana 13001:3000" -WindowStyle Hidden -PassThru
        $ready=$false
        foreach ($attempt in 1..20) {
            Start-Sleep -Milliseconds 500
            if ($forward.HasExited) { break }
            try {
                $ready=(Invoke-RestMethod "http://127.0.0.1:$port/api/health" -TimeoutSec 2).database -eq 'ok'
                if ($ready) { break }
            } catch { continue }
        }
        if (!$ready) { throw 'Grafana indisponible sur le tunnel local' }
        if ($forward.HasExited) { throw "Port 13001 indisponible" }
        $raw=kubectl --context docker-desktop -n entrepot-demo exec deploy/mosquitto -- mosquitto_sub -t 'entrepot/zoneA/capteur-01/mesures' -R -C 3 -W 35
    } else {
        $raw=docker compose exec -T mosquitto mosquitto_sub -t 'entrepot/zoneA/capteur-01/mesures' -R -C 3 -W 35
    }
    if ($LASTEXITCODE) { throw "MQTT indisponible" }
    $samples=@($raw | ForEach-Object { $_ | ConvertFrom-Json })
    if ($samples.Count -ne 3) { throw 'Trois messages attendus' }
    if (!$samples[0].source -or @($samples.source | Sort-Object -Unique).Count -ne 1) { throw 'Une seule source attendue' }
    $samples | Format-Table -AutoSize | Out-String -Width 160
    for ($j=1;$j -lt 3;$j++) {
        $gap=([datetimeoffset]$samples[$j].timestamp - [datetimeoffset]$samples[$j-1].timestamp).TotalSeconds
        if ($gap -lt 4 -or $gap -gt 6) { throw "Cadence anormale $gap s" }
        "Intervalle MQTT $gap s"
    }
    $pw=(ConvertFrom-StringData (Get-Content .env -Raw)).PASSWORD
    $headers=@{Authorization="Basic "+[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("admin:$pw"))}
    $url="http://127.0.0.1:$port/api"
    $dash=Invoke-RestMethod "$url/dashboards/uid/entrepot" -Headers $headers
    if ($dash.dashboard.panels.Count -ne 2) { throw "Dashboard incomplet" }
    Start-Sleep 3
    foreach ($panel in $dash.dashboard.panels) {
        $target=$panel.targets[0]
        $body=@{from="now-5m";to="now";queries=@(@{refId="A";datasource=$panel.datasource;query=$target.query;intervalMs=5000;maxDataPoints=500})} | ConvertTo-Json -Depth 8
        $field=if ($panel.id -eq 1) {'temperature'} else {'humidite'}
        foreach ($attempt in 1..8) {
        $result=Invoke-RestMethod "$url/ds/query" -Headers $headers -Method Post -ContentType application/json -Body $body
        $count=0
        foreach ($sample in $samples) {
        $found=$false
        foreach ($frame in $result.results.A.frames) {
            if ($frame.schema.fields[1].labels.source -ne $sample.source) { continue }
            $values=$frame.data.values
            for ($i=0;$i -lt $values[0].Count;$i++) {
                if ($values[0][$i] -eq ([datetimeoffset]$sample.timestamp).ToUnixTimeMilliseconds() -and $values[1][$i] -eq $sample.$field) { $found=$true }
            }
        }
        if ($found) { $count++ }
        }
        if ($count -eq 3) { break }
        Start-Sleep 2
        }
        if ($count -ne 3) { throw "Mesures Grafana $field $count/3" }
        "Grafana OK $field (3/3)"
    }
} finally {
    if ($forward -and !$forward.HasExited) { $forward.Kill() }
}

