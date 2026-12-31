# Audit final et procès-verbal de soutenance

**31 décembre 2026, UTC • Décision favorable pour une démonstration locale.** Les deux piles sont reparties après arrêt complet des services applicatifs. Les mesures antérieures sont conservées et les nouvelles publications sont visibles dans Grafana. La démonstration a aussi récupéré un message publié sans pod InfluxDB.

Le dossier de travail est `iot-kubernetes`. Le moteur Docker Desktop et le cluster local étaient déjà actifs. Aucun volume, historique ou identifiant supprimé. L’audit précédent est conservé localement. Les journaux du cycle sont dans [validation-31](validation-31/).

## 1. Vérifications

| Vérification | Statut | Preuve et portée |
|---|---|---|
| Source, Compose, Kubernetes | PASS | Build du simulateur, contrôles Compose et serveur Kubernetes, puis cinq services prêts par pile. [Journal de démarrage](validation-31/froid.log) |
| PowerShell | PASS | Six fichiers analysés sans erreur. init, deploy, test, cold-start et demo exécutés. Les fonctions de points.ps1 ont servi aux contrôles de reprise. |
| MQTT → Node-RED → InfluxDB → Grafana | PASS | Trois messages consécutifs d’une source par pile. Correspondance des deux champs à la milliseconde dans les requêtes des panneaux. [Avant arrêt](validation-31/avant.log) et [après arrêt](validation-31/froid.log) |
| Persistance après arrêt total | PASS | Quatre valeurs historiques identiques après redéploiement. Trois PVC de 1 Gio toujours liés, mêmes volumes Kubernetes. |
| Démarrage à froid des applications | PASS | À 00:14:37, zéro conteneur actif du projet et zéro pod applicatif. Retour des cinq composants de chaque pile et validation des douze nouvelles valeurs. |
| Auto-réparation et scaling manuel | PASS | Suppression du simulateur 2bp2k, remplacement par z5hvq. Trois sources distinctes avec deux champs chacune puis retour à une. [Scénario](validation-31/panne.log) |
| Coupure brève de la base | PASS | Absence du pod contrôlée avant et après un nouveau message. Vérification des valeurs de référence et des valeurs différées. |
| Edge | PASS | Flux Node-RED connecté et message visible. Deux graphiques, unités et évolution des valeurs observés dans chaque dashboard. [Journal](validation-31/edge.log) |
| Collecte après incidents | PASS | Douze horodatages avec température et humidité sur la minute contrôlée dans chaque base. [État final](validation-31/etat.log) |
| Documentation | PASS | README et guide révisés. Les contrôles d’arrêt total et de panne ont des procédures distinctes. |
| CI locale | PASS | actionlint 1.7.7 et exécution locale des contrôles Compose et Kustomize. [Journal](validation-31/ci.log) |
| GitHub Actions distant | NOT VERIFIED | Aucun lancement distant lors de cet audit. Voir FINAL_REPORT.md pour la publication ultérieure. |
| Poste vierge, redémarrage de Windows, restauration de sauvegarde | NOT VERIFIED | Le test repart de volumes et d’identifiants existants. Aucun arrêt du moteur ou du cluster. |

## 2. Mesures témoins et chronologie

| Étape | Source | Date UTC du point | Température | Humidité |
|---|---|---|---:|---:|
| Avant arrêt Compose | f9481f908cb7 | 00:14:16.990 | 23,53 °C | 50,52 % |
| Avant arrêt Kubernetes | g6r46 | 00:14:12.917 | 25,47 °C | 69,35 % |
| Après démarrage Compose | 3d01b58f8738 | 00:15:23 | 26,72 °C | 75,19 % |
| Après démarrage Kubernetes | 2bp2k | 00:15:39 | 32,18 °C | 47,95 % |
| Avant panne de la base | z5hvq | 00:16:34.472 | 33,50 °C | 78,03 % |
| Sans pod InfluxDB | z5hvq | 00:16:44.495 | 30,35 °C | 78,09 % |
| Après reprise | z5hvq | 00:17:09 | 32,82 °C | 74,64 % |

Les sources Kubernetes sont abrégées au suffixe. À 00:16:41.851 puis 00:16:44.640, la liste des pods InfluxDB était vide. Le script a capturé un nouveau message MQTT entre les deux observations, avec le Deployment à zéro. Il a ensuite rétabli une réplique et relu les points par source, date et valeur des deux champs.

Les anciens producteurs demeurent visibles pendant la fenêtre Grafana de cinq minutes. Le vide sur les courbes correspond à l’arrêt volontaire de tous les producteurs. Les captures montrent le déroulement réel.

- [Node-RED](screenshots/Node-RED.png)
- [Grafana Compose](screenshots/Grafana-13000.png)
- [Grafana Kubernetes](screenshots/Grafana-13002.png)

## 3. Modifications, échecs et limites

- **init.ps1** vérifie la présence de volumes du projet et, sous Windows, des PVC avant génération du .env manquant. Le test a simulé un fichier absent avec les écritures interceptées. Le script a bloqué la création devant les volumes existants. Le vrai .env est resté en place.
- **deploy.ps1** vérifie le contexte Docker local et signale un moteur de nœud différent. Le simulateur dépend toujours de la visibilité locale de son image.
- **test.ps1** utilise le sujet précis, impose une seule source et des intervalles de 4 à 6 s, attend la disponibilité du tunnel et réessaie les lectures Grafana.
- **points.ps1**, **demo.ps1** et **cold-start.ps1** comparent les champs par nom au lieu de positions CSV. La remise en service passe par des blocs finally.
- **README.md**, **SOUTENANCE.md** et **FINAL_AUDIT.md** distinguent le démarrage depuis l’arrêt, l’interruption contrôlée et les essais plus anciens. Les fichiers RESULTATS.md et preuves.txt restent les pièces historiques du 30 décembre.
- **Échec de contrôle corrigé.** Une première détection de secrets a alarmé à tort en évaluant collectivement les retours booléens de plusieurs fichiers. La relecture individuelle des six journaux a confirmé l’absence des deux valeurs du .env. Aucun échec fonctionnel observé au cours des scénarios finaux. La coupure d’InfluxDB est volontaire.
- **Périmètre.** MQTT reste anonyme sur le réseau interne. Les reprises de Node-RED sont en mémoire et limitées à 24 essais. Une panne prolongée, la perte du collecteur ou du nœud peut entraîner une perte de mesures. Les volumes locaux ne remplacent pas une sauvegarde. Le scaling est commandé par script, sans HPA. Le chronométrage complet du passage devant le jury reste à répéter.

## 4. Commandes exécutées et lancement

Sous PowerShell 7.4 ou supérieur, Docker Desktop en mode Linux et Kubernetes docker-desktop disponibles. Utiliser le dossier existant avec son propre .env. Pour remettre les deux piles en service depuis l’arrêt, exécuter les commandes suivantes.

~~~powershell
Set-Location "$HOME\Desktop\iot-kubernetes"
docker context show
kubectl --context docker-desktop get nodes
./deploy.ps1 docker
./deploy.ps1 k8s
./test.ps1 docker
./test.ps1 k8s
~~~

Si les piles sont déjà prêtes, les deux tests suffisent. Les commandes ci-dessous ont servi à la validation approfondie. Elles interrompent volontairement des composants. Exécuter une seule opération à la fois, à partir des deux piles prêtes.

~~~powershell
./cold-start.ps1
./demo.ps1
./test.ps1 k8s
docker compose ps
kubectl --context docker-desktop -n entrepot-demo get pods,pvc
Get-Content .github/workflows/ci.yml -Raw | docker run --pull never --rm -i rhysd/actionlint:1.7.7 -
~~~

cold-start.ps1 appelle les deux déploiements et les deux tests. Le dernier contrôle CI suppose l’image actionlint déjà disponible. Les interfaces ont été contrôlées dans un profil temporaire Edge avec Playwright. Pour la démonstration, ouvrir Node-RED sur http://127.0.0.1:11880 et Grafana sur http://127.0.0.1:13000/d/entrepot. Dans un terminal séparé, lancer le tunnel puis ouvrir http://127.0.0.1:13002/d/entrepot.

~~~powershell
kubectl --context docker-desktop -n entrepot-demo port-forward svc/grafana 13002:3000
~~~

Le compte Grafana est admin. Voir le README pour la connexion locale. Ctrl+C ferme le tunnel. Conserver le port 13001 libre pour test.ps1. Ne pas diffuser .env.

**Conclusion.** Les preuves permettent de présenter la collecte en direct, le démarrage à froid applicatif, la persistance, le remplacement de pod, le scaling et une reprise après panne courte. Elles ne garantissent pas une disponibilité permanente.
