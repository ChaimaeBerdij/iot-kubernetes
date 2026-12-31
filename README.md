# IoT Kubernetes

**Supervision d’un entrepôt avec Docker Compose et Kubernetes**

Toutes les cinq secondes, un simulateur Python publie une température et une humidité. Ce projet universitaire déploie la même chaîne dans deux environnements locaux et vérifie le trajet de chaque mesure jusqu’aux requêtes de Grafana.

Lors d’un essai, le simulateur a publié **30,35 °C et 78,09 %** pendant l’absence du pod InfluxDB. Après reprise, le test a retrouvé les deux valeurs avec la même source et le même horodatage. [Consulter le journal de panne](validation-31/panne.log).

[Présentation PowerPoint](Presentation_IoT_Kubernetes.pptx) · [Discours et questions du jury](DISCOURS_SOUTENANCE.md) · [Guide de démonstration](SOUTENANCE.md) · [Audit](FINAL_AUDIT.md) · [Rapport](FINAL_REPORT.md)

![Température et humidité par producteur dans Grafana sous Kubernetes](screenshots/Grafana-13002.png)

Les couleurs distinguent les producteurs. Une courbe reste visible pendant cinq minutes après le retrait de sa source. La coupure correspond à l’arrêt volontaire de la collecte.

## Architecture

~~~mermaid
flowchart LR
  P["Simulateur Python"] -->|"JSON, QoS 1"| M["Mosquitto"]
  M -->|"MQTT"| N["Node-RED"]
  N -->|"HTTP, précision ms"| I["InfluxDB 2.7"]
  I -->|"Séries temporelles"| G["Grafana"]
  N -->|"Échec"| R["Attente de 5 s"]
  R -->|"24 reprises maximum"| N
~~~

| Composant | Rôle | Fichier |
|---|---|---|
| Python et Paho | Générer une paire de valeurs avec source et date UTC | [Simulateur](simulator/simulateur.py) |
| Mosquitto | Distribuer les messages sur `entrepot/zoneA/capteur-01/mesures` | [Configuration](mosquitto/config/mosquitto.conf) |
| Node-RED | Contrôler le JSON, formater les points et réessayer les écritures | [Flux](config/flows.json) |
| InfluxDB | Conserver la mesure `mesures` dans le bucket `iot-measures`, organisation `iot-project` | [Compose](compose.yaml) |
| Grafana | Interroger la base avec Flux et actualiser les courbes toutes les cinq secondes | [Tableau de bord](config/dashboard.json) |

![Traitement et reprise des écritures dans Node-RED](screenshots/Node-RED.png)

## Installation sous Windows

Utiliser PowerShell 7.4 ou ultérieur, Git, Docker Desktop en mode Linux avec Compose v2, Kubernetes activé et kubectl. Le nœud Docker Desktop doit voir l’image locale `iot-sim:demo` et disposer d’une classe de stockage par défaut. Prévoir Internet pour les premières images. Python s’exécute dans un conteneur.

Sur un poste neuf, dans un dossier sans projet existant, exécuter les commandes suivantes.

~~~powershell
git clone https://github.com/ChaimaeBerdij/iot-kubernetes.git
Set-Location iot-kubernetes
docker context show
docker compose version
kubectl --context docker-desktop get nodes
kubectl --context docker-desktop get storageclass
~~~

Sur le poste déjà équipé, ouvrir le dossier initial avec son fichier `.env`. Le contexte Docker attendu est `desktop-linux`. Même pour Compose, la première initialisation sous Windows vérifie aussi les PVC du contexte `docker-desktop`. Le fichier local contient des valeurs générées au premier déploiement. Le garder hors de Git et le conserver avec les volumes. En cas de perte, restaurer l’original avant toute relance.

## Déployer et vérifier

Les deux piles peuvent fonctionner simultanément avec des volumes distincts. Choisir une pile ou exécuter les deux séquences.

~~~powershell
./deploy.ps1 docker
./test.ps1 docker
~~~

~~~powershell
./deploy.ps1 k8s
./test.ps1 k8s
~~~

Le test attend trois messages frais d’un seul producteur avec des intervalles de 4 à 6 secondes. Il compare les six valeurs, la source et l’heure aux résultats de l’API Grafana. Laisser le port 13001 libre pour le tunnel de test Kubernetes.

**Accès local** — [Grafana Compose](http://127.0.0.1:13000/d/entrepot) et [Node-RED](http://127.0.0.1:11880). Pour Grafana, utiliser le compte `admin` et le mot de passe du fichier local. Éviter de montrer ce fichier pendant un partage d’écran.

Pour consulter [Grafana Kubernetes](http://127.0.0.1:13002/d/entrepot), maintenir cette commande active dans un autre terminal.

~~~powershell
kubectl --context docker-desktop -n entrepot-demo port-forward svc/grafana 13002:3000
~~~

## Démonstration devant le jury

Présenter les courbes, puis observer le remplacement du pod dans un terminal séparé.

~~~powershell
docker compose ps
kubectl --context docker-desktop -n entrepot-demo get deploy,svc,pvc
kubectl --context docker-desktop -n entrepot-demo get pods -w
~~~

Le scénario suivant supprime volontairement le pod du simulateur, passe de un à trois réplicas et revient à un, puis coupe brièvement la base Kubernetes. Le lancer depuis un autre terminal uniquement sur la pile de démonstration prête.

~~~powershell
./demo.ps1
./test.ps1 k8s
~~~

Pour répéter le démarrage à froid **avant la présentation**, les deux piles doivent déjà être prêtes avec une réplique de chaque service. `./cold-start.ps1` interrompt les deux piles, conserve les volumes, redéploie les composants et vérifie les anciennes et nouvelles mesures. Ne pas le lancer pendant le scénario de panne.

## Résultats locaux du 31 décembre 2026

| Contrôle | Observation | Preuve |
|---|---|---|
| État des services | Cinq conteneurs sains et cinq pods prêts | [État](validation-31/etat.log) |
| Démarrage à froid applicatif | Zéro conteneur et zéro pod applicatif actif, puis quatre valeurs historiques intactes et douze nouvelles valeurs vérifiées | [Redéploiement](validation-31/froid.log) |
| Auto-réparation | Remplacement du pod 2bp2k par z5hvq | [Scénario](validation-31/panne.log) |
| Scaling manuel | Trois producteurs, deux champs chacun, retour à un producteur | [Journal](validation-31/panne.log) |
| Graphiques | Actualisation observée dans Edge pour les deux environnements | [Captures](screenshots/) |
| Collecte après reprise | Douze paires complètes par pile sur une minute | [État final](validation-31/etat.log) |

## Exploitation et limites

- Le [workflow GitHub Actions](.github/workflows/ci.yml) exécute Compose, le rendu Kustomize et le contrôle MQTT vers Grafana sur Linux. Le cluster de démonstration reste local.
- Si un test échoue, consulter `docker compose logs --tail 30 nodered` ou `kubectl --context docker-desktop -n entrepot-demo logs deploy/nodered --tail=30`. Si le pod du simulateur ne trouve pas son image, vérifier le moteur local et le contexte. Ne pas effacer les volumes pour dépanner.
- Pour suspendre les services, utiliser `docker compose stop` et, dans ce namespace dédié uniquement, `kubectl --context docker-desktop -n entrepot-demo scale deployment --all --replicas=0`. Reprendre avec les commandes de déploiement.
- Usage pédagogique local. Le broker autorise MQTT anonyme sur le réseau interne. L’éditeur Node-RED est accessible en boucle locale. Ne pas exposer ces interfaces sur Internet.
- Les reprises restent en mémoire. La perte du collecteur ou une panne prolongée peut entraîner des lacunes. Les volumes locaux ne constituent pas une sauvegarde et le test ne couvre pas la perte du poste.

