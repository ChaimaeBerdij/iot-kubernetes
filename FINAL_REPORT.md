# Rapport de livraison

**Projet IoT — Supervision et orchestration avec Docker et Kubernetes**

[Dépôt GitHub](https://github.com/ChaimaeBerdij/iot-kubernetes) · [PowerPoint](Presentation_IoT_Kubernetes.pptx) · [Discours et dix questions](DISCOURS_SOUTENANCE.md) · [Audit technique](FINAL_AUDIT.md)

## Vérifications de préparation

Le contrôle de présentation a retrouvé les cinq conteneurs Compose sains et les cinq Deployments Kubernetes prêts. Les commandes de rendu Compose et Kustomize ont abouti. Les scripts applicatifs et les manifestes sont restés inchangés. Les essais qui interrompent la collecte n’ont pas été rejoués pour préparer les diapositives.

Le dépôt distingue les fichiers de déploiement, les [preuves d’exécution](validation-31/), les [captures](screenshots/) et les documents de soutenance. Les exclusions Git couvrent les fichiers .env, les états applicatifs, les clés et les archives locales. Les captures originales et les anciennes versions des rapports restent sur le poste. La documentation publique utilise des chemins portables.

## Essais locaux documentés le 31 décembre 2026

| Essai | Résultat | Pièce justificative |
|---|---|---|
| MQTT et Grafana | Trois couples de mesures concordants par environnement | [Contrôle initial](validation-31/avant.log) |
| Redéploiement après arrêt des applications | Quatre valeurs historiques conservées, puis douze nouvelles valeurs vérifiées | [Démarrage](validation-31/froid.log) |
| Recréation et scaling | Remplacement du pod 2bp2k par z5hvq et trois sources confirmées avant le retour à une réplique | [Journal](validation-31/panne.log) |
| Interruption InfluxDB | Mesure de 30,35 °C et 78,09 % reçue sans pod InfluxDB, puis retrouvée à la même date pour la même source | [Panne](validation-31/panne.log) |
| Interfaces | Flux MQTT connecté et actualisation Grafana sur les deux piles | [Contrôle Edge](validation-31/edge.log) |

## Support oral

Les 14 diapositives comportent des notes orales avec des références aux fichiers du projet. Microsoft PowerPoint a ouvert le fichier et rendu les 14 pages. Les cinq captures intégrées montrent les deux états de déploiement, Node-RED et les deux tableaux de bord. Le discours vise 8 min 45 hors questions. Ce minutage est une estimation.

## Publication et intégration continue

La comparaison de l’arbre Git local et distant a confirmé les 41 fichiers de la première livraison. Les cinq images du PowerPoint ont aussi été comparées aux PNG du dossier screenshots par empreinte SHA-256. Les notes figurent sur chacune des 14 diapositives.

Le [workflow GitHub Actions n° 52871267419](https://github.com/ChaimaeBerdij/iot-kubernetes/actions/runs/52871267419) du commit f8717a9 a terminé avec le résultat **success** sur Ubuntu. Les étapes d’initialisation, de validation Compose, de déploiement Docker, de rendu Kustomize, de test MQTT vers Grafana et d’arrêt des conteneurs ont toutes réussi. Cette exécution complète l’audit local antérieur. Le déploiement Kubernetes et les essais de panne restent des contrôles locaux.

## Limites

La file de reprise reste en mémoire. Le test de panne courte ne garantit pas la livraison en cas d’arrêt prolongé. Le cluster dépend d’un seul poste. Le redémarrage de Windows, la restauration sur un autre poste et une exploitation en production restent hors du périmètre testé. La CI distante concerne Compose et Kustomize, sans déploiement dans Docker Desktop.

