# Soutenance • De la mesure au graphique

## Parcours de huit minutes

| Temps | Montrer | Message à faire passer |
|---|---|---|
| 0–1 min | Schéma du README | Le déploiement doit être reproductible et les données doivent survivre au remplacement d’un processus. |
| 1–2 min | docker compose ps puis Node-RED | Montrer le témoin vert et deux messages du même producteur, leurs dates, leurs unités et le sujet. |
| 2–3 min | Grafana puis ./test.ps1 docker | Les deux graphiques sont alimentés par la base. Le test compare les valeurs brutes, sans se fier aux arrondis affichés. |
| 3–4 min | Deployments, Services et PVC | Distinguer l’identité éphémère du pod, l’adresse stable du Service et le stockage persistant. |
| 4–7 min | ./demo.ps1 et suivi des pods | Repérer le nouveau nom, la montée à trois, le retour à un, la persistance et la reprise. |
| 7–8 min | ./test.ps1 k8s et Grafana Kubernetes | Confirmer que de nouvelles mesures traversent encore toute la chaîne. Exposer les limites. |

## Préparation

Dans PowerShell 7, ouvrir trois terminaux. Dans le premier, se placer dans le projet. Les deux commandes deploy du README sont utiles si les piles sont arrêtées. Si elles fonctionnent, éviter de les relancer juste avant le passage.

~~~powershell
Set-Location "$HOME\Desktop\iot-kubernetes"
docker compose ps
kubectl --context docker-desktop -n entrepot-demo get deploy,svc,pvc
./test.ps1 docker
~~~

Deuxième terminal, laisser le tunnel ouvert. Ouvrir http://127.0.0.1:13002/d/entrepot et sélectionner les cinq dernières minutes. Garder le port 13001 libre pour le test.

~~~powershell
kubectl --context docker-desktop -n entrepot-demo port-forward svc/grafana 13002:3000
~~~

Troisième terminal, laisser les événements apparaître.

~~~powershell
kubectl --context docker-desktop -n entrepot-demo get pods -w
~~~

Premier terminal, lancer les deux commandes dans l’ordre. Le script supprime le pod simulateur, vérifie sa recréation puis le scaling. Il interrompt ensuite InfluxDB pendant une publication. Montrer les deux lignes confirmant l’absence du pod avant et après le message. Les erreurs transitoires d’écriture pendant cette fenêtre sont attendues. Attendre la confirmation des valeurs et le retour des deux courbes. Ne pas lancer cold-start.ps1 simultanément.

~~~powershell
./demo.ps1
./test.ps1 k8s
~~~

Si le réseau ou Docker Desktop est indisponible, présenter les captures et FINAL_AUDIT.md en les désignant comme des résultats enregistrés. Ne pas effacer les volumes. Ctrl+C termine le suivi et le tunnel.

## Questions du jury

**Pourquoi MQTT ?** Le capteur publie sur un sujet sans connaître les abonnés. Le broker distribue les messages. Le capteur peut continuer à émettre pendant une interruption temporaire de la base.

**QoS 1 garantit-il une seule écriture ?** Il garantit au moins une livraison sur le lien MQTT concerné. Un doublon est possible. La reprise conserve mesure, tags et date du point, ce qui limite les doublons dans InfluxDB.

**Pourquoi un horodatage UTC ?** Il permet de comparer les événements indépendamment du fuseau horaire. Le stockage utilise la milliseconde. Les tests comparent aussi la source.

**Pourquoi Node-RED ?** Le flux rend visibles la validation, la transformation et les reprises. Les écritures utilisent l’API HTTP d’InfluxDB. Les messages invalides sont rejetés.

**Pourquoi distinguer Compose et Kubernetes ?** Compose démarre la pile sur le moteur local. Kubernetes maintient un état désiré et recrée les pods manquants via les contrôleurs.

**Que mesurent les sondes ?** Startup laisse le service démarrer. Readiness conditionne le trafic du Service. Liveness permet un redémarrage si le processus ne répond plus. Le simulateur contrôle la fraîcheur du dernier accusé MQTT. Les tests applicatifs restent nécessaires.

**Pourquoi y a-t-il plus de courbes que de pods ?** La fenêtre contient encore les séries de pods remplacés. Vérifier le nombre de pods actifs avec kubectl, puis regarder quelle courbe continue de progresser.

**Est-ce du scaling automatique ?** Le script commande explicitement trois réplicas puis un. Le remplacement d’un pod supprimé est automatique. Aucun HPA basé sur les métriques n’est installé.

**Les données sont-elles protégées contre toute panne ?** Le PVC survit à la recréation du pod. Un volume hostpath ne constitue pas une sauvegarde. Une perte du nœud ou de la file en mémoire reste possible.

**Que changer en production ?** Authentifier MQTT, chiffrer les transports, protéger l’éditeur, séparer les droits d’écriture et de lecture, prévoir une file durable, des sauvegardes testées et une architecture multinœud.



## Chiffres vérifiables en cas de question

Le 31 décembre à 00:16:44 UTC, la publication de 30,35 °C et 78,09 % a eu lieu sans pod InfluxDB. Les deux valeurs ont été retrouvées après reprise. Pour montrer les preuves, ouvrir validation-31/panne.log. Pour le démarrage à froid applicatif, montrer validation-31/froid.log. Ces données sont archivées et distinctes des valeurs aléatoires du direct.
