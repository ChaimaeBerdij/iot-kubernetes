#Requires -Version 7.4
# Arrêt ordonné et redéploiement des deux piles du projet uniquement.
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if (!(Test-Path .env)) {throw 'Restaurer .env avant cet essai'}
. ./init.ps1
. ./points.ps1
function Invoke-IotKubectl {
    kubectl --context docker-desktop -n entrepot-demo @args
    if ($LASTEXITCODE) {throw 'Erreur kubectl'}
}
if ((docker context show) -ne 'desktop-linux' -or $env:DOCKER_HOST) {throw 'Vérifier le moteur local'}
$before=@{}
foreach ($mode in 'docker','k8s') {
    $rows=Get-IotPoints $mode -Latest
    $r=$rows | Where-Object _field -eq temperature | Sort-Object _time -Descending | Select-Object -First 1
    $h=$rows | Where-Object { $_.source -eq $r.source -and $_._time -eq $r._time -and $_._field -eq 'humidite' }
    if (!$r -or !$h) {throw "Aucune paire récente $mode"}
    $before[$mode]=[pscustomobject]@{source=$r.source;timestamp=$r._time;temperature=[double]$r._value;humidite=[double]$h._value}
    "AVANT $mode $($before[$mode] | ConvertTo-Json -Compress)"
}
$claims=@(Invoke-IotKubectl get pvc -o name)
if ($claims.Count -lt 3) { throw 'PVC manquants' }
$names='simulator','nodered','grafana','mosquitto','influxdb'
foreach ($n in $names) {
    $d=Invoke-IotKubectl get deployment $n -o json | ConvertFrom-Json
    if ($d.spec.replicas -ne 1 -or $d.status.readyReplicas -ne 1) { throw "État initial inattendu $n" }
}
try {
    docker compose stop -t 30 simulator
    if ($LASTEXITCODE) {throw 'Arrêt du simulateur'}
    Invoke-IotKubectl scale deployment/simulator --replicas=0
    Invoke-IotKubectl wait --for=delete pod -l app=simulator --timeout=120s
    Start-Sleep 8
    docker compose stop -t 45 nodered grafana
    if ($LASTEXITCODE) {throw 'Arrêt des clients'}
    Invoke-IotKubectl scale deployment/nodered deployment/grafana --replicas=0
    Invoke-IotKubectl wait --for=delete pod -l 'app in (nodered,grafana)' --timeout=150s
    docker compose stop -t 60 mosquitto influxdb
    if ($LASTEXITCODE) {throw 'Arrêt des serveurs'}
    Invoke-IotKubectl scale deployment/mosquitto deployment/influxdb --replicas=0
    Invoke-IotKubectl wait --for=delete pod -l 'app in (mosquitto,influxdb)' --timeout=150s
    $running=docker compose ps --status running -q
    if ($LASTEXITCODE -or $running) {throw 'Compose encore actif ou inaccessible'}
    $pods=Invoke-IotKubectl get pods -l 'app in (simulator,mosquitto,influxdb,nodered,grafana)' -o name
    if ($pods) { throw 'Pods encore présents' }
    "ARRÊT COMPLET $(Get-Date -Format o) : zéro conteneur actif et zéro pod applicatif"
    Invoke-IotKubectl get pvc
} finally {
    try { ./deploy.ps1 docker } finally { ./deploy.ps1 k8s }
}
foreach ($mode in 'docker','k8s') {
    $rows=Get-IotPoints $mode '-1h'
    if (!(Test-IotPoint $rows $before[$mode])) { throw "Persistance non confirmée $mode" }
    "APRÈS $mode : deux valeurs historiques identiques"
    ./test.ps1 $mode
}
