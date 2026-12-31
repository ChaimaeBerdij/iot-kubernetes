# Démonstration active sur le seul namespace entrepot-demo.
#Requires -Version 7.4
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
. ./points.ps1
function Invoke-Cluster {
    kubectl --context docker-desktop -n entrepot-demo @args
    if ($LASTEXITCODE) { throw "Erreur kubectl" }
}
function Get-Sensors {
    (Invoke-Cluster get pods -l app=simulator -o json | ConvertFrom-Json).items |
        Where-Object { !$_.metadata.deletionTimestamp -and $_.status.containerStatuses[0].ready } |
        ForEach-Object { $_.metadata.name }
}
function Wait-Sensors($count,$exclude='') {
    foreach ($i in 1..60) {
        $names = @(Get-Sensors)
        if ($names.Count -eq $count -and $names -notcontains $exclude) { return $names }
        Start-Sleep 2
    }
    throw "Nombre de simulateurs prêts incorrect"
}
$old = @(Get-Sensors)
if ($old.Count -ne 1) { throw "Démarrer avec un simulateur prêt" }
if ((Invoke-Cluster get deployment influxdb -o json | ConvertFrom-Json).status.readyReplicas -ne 1) {throw 'Base non prête'}
Invoke-Cluster delete pod $old[0] --timeout=90s
Wait-Sensors 1 $old[0]
try {
    Invoke-Cluster scale deployment/simulator --replicas=3
    $names = @(Wait-Sensors 3)
    $names
    Start-Sleep 10
    $rows=Get-IotPoints k8s '-30s' -Latest
    foreach ($n in $names) {
        foreach ($field in 'temperature','humidite') {
            $point=$rows | Where-Object { $_.source -eq $n -and $_._field -eq $field }
            if (!$point) { throw "Absent $n $field" }
            "$n $field $($point._value) $($point._time)"
        }
    }
    "Trois sources confirmées dans InfluxDB"
} finally {
    Invoke-Cluster scale deployment/simulator --replicas=1
    $remaining=@(Wait-Sensors 1)
    "Source restante $remaining"
}
function Read-Publication {
    $m=Invoke-Cluster exec deploy/mosquitto '--' mosquitto_sub -t 'entrepot/zoneA/capteur-01/mesures' -R -C 1 -W 20 | ConvertFrom-Json
    if (!$m.source -or $m.source -ne $remaining[0]) { throw 'Producteur inattendu' }
    return $m
}
$before=Read-Publication
Start-Sleep 3
if (!(Test-IotPoint (Get-IotPoints k8s) $before)) {throw 'Point de référence absent'}
"Avant interruption $($before | ConvertTo-Json -Compress)"
# Arrêt limité à InfluxDB. La remise en service est prioritaire en cas d’erreur.
try {
    Invoke-Cluster scale deployment/influxdb --replicas=0
    Invoke-Cluster wait --for=delete pod -l app=influxdb --timeout=120s
    if (Invoke-Cluster get pods -l app=influxdb -o name) {throw 'Base encore présente'}
    "Aucun pod InfluxDB $(Get-Date -Format o)"
    $during=Read-Publication
    "Publication hors ligne $($during | ConvertTo-Json -Compress)"
    if (Invoke-Cluster get pods -l app=influxdb -o name) {throw 'Base revenue prématurément'}
    "Absence du pod reconfirmée $(Get-Date -Format o)"
} finally {
    Invoke-Cluster scale deployment/influxdb --replicas=1
    Invoke-Cluster rollout status deployment/influxdb --timeout=180s
}
foreach ($i in 1..18) {
    $rows=Get-IotPoints k8s '-10m'
    if ((Test-IotPoint $rows $before) -and (Test-IotPoint $rows $during)) {
        'Persistance et reprise confirmées pour les deux champs, les deux dates et la même source.'
        return
    }
    Start-Sleep 4
}
throw 'Échec de la vérification après interruption'
