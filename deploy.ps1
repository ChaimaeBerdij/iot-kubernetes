# Construit la simulation et attend la disponibilité de chaque service.
param([ValidateSet('docker','k8s')]$Mode='docker')
$ErrorActionPreference='Stop'
if ($IsWindows) {
    $context=docker context show
    if ($LASTEXITCODE -or $context -ne 'desktop-linux' -or $env:DOCKER_HOST) { throw 'Vérifier le contexte desktop-linux et DOCKER_HOST.' }
}
. "$PSScriptRoot/init.ps1"
function Check { if ($LASTEXITCODE) { throw "Echec de la commande externe ($LASTEXITCODE)" } }
if ($Mode -eq 'docker') {
    docker compose config -q
    Check
    docker compose up -d --build --wait --wait-timeout 180
    Check
    docker compose ps
    Check
} else {
    $runtime=kubectl --context docker-desktop get nodes -o jsonpath='{.items[0].status.nodeInfo.containerRuntimeVersion}'
    Check
    if ($runtime -notlike 'docker://*') { Write-Warning 'Vérifier que le nœud voit iot-sim:demo dans son magasin local.' }
    docker build -t iot-sim:demo ./simulator
    Check
    kubectl --context docker-desktop apply -f k8s/namespace.yaml
    Check
    kubectl --context docker-desktop apply -k . --dry-run=server -o name
    Check
    kubectl --context docker-desktop apply -k .
    Check
    kubectl --context docker-desktop -n entrepot-demo rollout restart deployment/simulator
    Check
    kubectl --context docker-desktop -n entrepot-demo rollout status deployment --timeout=210s
    Check
}

