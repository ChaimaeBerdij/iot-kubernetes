# Initialise une fois les identifiants locaux, sans remplacer un fichier existant.
#Requires -Version 7.4
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if (!(Test-Path .env)) {
    $volumes=docker volume ls --filter label=com.docker.compose.project=entrepot-demo -q
    if ($LASTEXITCODE -or $volumes) { throw 'Volumes existants ou moteur indisponible. Restaurer le .env original avant de continuer.' }
    if ($IsWindows) {
        $claims=kubectl --context docker-desktop -n entrepot-demo get pvc -o name --request-timeout=10s
        if ($LASTEXITCODE -or $claims) { throw 'PVC existants ou état inconnu. Vérifier le cluster et restaurer le .env original.' }
    }
    @("TOKEN=$([guid]::NewGuid().ToString('N'))$([guid]::NewGuid().ToString('N'))","PASSWORD=$([guid]::NewGuid().ToString('N'))") | Set-Content .env -Encoding ascii
}
$settings=ConvertFrom-StringData (Get-Content .env -Raw)
foreach ($key in 'TOKEN','PASSWORD') {
    if ($settings[$key] -notmatch '^[a-fA-F0-9]{32,64}$') { throw "Vérifier la clé $key dans .env. Ne pas régénérer les secrets des volumes existants." }
    $override=[Environment]::GetEnvironmentVariable($key)
    if ($override -and $override -cne $settings[$key]) { throw "Variable $key en conflit avec .env" }
}
Remove-Variable settings,override

