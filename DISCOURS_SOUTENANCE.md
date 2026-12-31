# Discours de soutenance

**Projet IoT — Supervision et orchestration avec Docker et Kubernetes**

Durée cible de 8 min 45 hors questions. Les repères incluent le temps de montrer les captures. Les essais de panne et de démarrage complet se déroulent avant la soutenance. Leurs journaux restent disponibles pour les questions.

## 1. Projet IoT — Supervision et orchestration avec Docker et Kubernetes (20 s)

Bonjour. Je vais vous présenter un projet de supervision d’entrepôt. Je partirai d’une question simple. Quand la base de données s’arrête, que devient la mesure que le capteur vient d’envoyer ? Pour y répondre, j’ai suivi une publication précise jusqu’à sa réapparition dans la base.

## 2. Comment repérer une interruption de collecte ? (35 s)

Dans la zone A d’un entrepôt, je veux suivre la température et l’humidité. Ici, un programme Python simule le capteur toutes les cinq secondes. Imaginez que la courbe cesse de bouger. Le capteur peut être arrêté, la base inaccessible ou le graphique simplement en retard. Pour distinguer ces situations, je conserve l’heure de chaque mesure et l’identité du producteur.

## 3. Comment vérifier que le système fonctionne ? (30 s)

J’ai retenu trois critères concrets. D’abord, pouvoir lancer tous les services avec une seule commande par environnement. Ensuite, retrouver les valeurs du message MQTT dans les données que Grafana utilise pour tracer les courbes. Enfin, provoquer des interruptions et vérifier ce que le système conserve après la reprise. Ces critères ont guidé l’écriture des tests PowerShell.

## 4. Le trajet d’une mesure (40 s)

Suivons une mesure de gauche à droite. Python publie un message JSON sur le sujet du capteur. Mosquitto le remet à Node-RED, qui vérifie les données et les écrit dans InfluxDB. À droite, Grafana interroge la base pour afficher les valeurs. La dernière flèche représente donc la circulation des données vers l’écran. C’est Grafana qui prend l’initiative de la lecture.

## 5. Pourquoi séparer les rôles ? (35 s)

J’ai choisi MQTT parce que le capteur n’a besoin de connaître ni la base ni le tableau de bord. Il publie sur un sujet. Mosquitto distribue les messages aux abonnés. Avec le niveau de service 1, le simulateur attend un accusé de réception du broker. Pour savoir si la mesure est aussi arrivée en base, il faut effectuer un contrôle supplémentaire.

## 6. Docker Compose lance les cinq services (35 s)

Avec Compose, un fichier décrit les images, le réseau et les volumes. Le script construit le simulateur puis attend que les contrôles de santé passent au vert. Sur cette capture, chaque ligne correspond à un conteneur. Les deux interfaces sont accessibles localement. À ce stade, je sais que les services répondent. Je vérifie ensuite les données elles-mêmes.

## 7. Kubernetes maintient cinq déploiements (40 s)

Kubernetes compare en permanence l’état demandé avec l’état réel. Ici, je demande une réplique de chaque composant. Les deux colonnes de droite concordent. En dessous, les trois volumes réservés à Grafana, InfluxDB et Mosquitto restent liés. Le Service Kubernetes fournit une adresse stable aux autres composants, même quand un pod change d’identité.

## 8. Node-RED vérifie chaque publication (40 s)

Le témoin vert indique que le capteur est connecté au broker par l’intermédiaire du flux MQTT. Le premier embranchement affiche le message brut. Sur la branche principale, Node-RED décode le JSON, contrôle la date et les valeurs, puis écrit le point par HTTP. Si la base ne répond pas, la boucle du bas attend cinq secondes avant de réessayer. Elle permet jusqu’à vingt-quatre reprises en mémoire.

## 9. Grafana affiche les séries d’InfluxDB (40 s)

InfluxDB convient à ces mesures parce que je peux sélectionner une période et distinguer les sources. Chaque point conserve l’heure du capteur. Grafana utilise deux requêtes Flux pour afficher les courbes sur cinq minutes. Regardez la coupure au milieu de la capture. Elle correspond à l’arrêt volontaire de toute la chaîne. Pendant cet arrêt, le simulateur ne produisait plus de mesures.

## 10. Kubernetes remplace le pod supprimé (45 s)

J’ai supprimé le pod du simulateur. Kubernetes en a créé un autre, dont le nom se termine par z5hvq. Ensuite, mon script a demandé trois réplicas. Pour vérifier leur activité, j’ai recherché dans InfluxDB une température et une humidité pour chacune des trois sources. Après le retour à une réplique, Grafana garde les anciennes courbes tant qu’elles appartiennent à la fenêtre de cinq minutes. Le remplacement est automatique. Le changement du nombre de réplicas vient du script.

## 11. Une mesure récupérée après la panne (50 s)

Pour isoler la panne, j’ai ramené uniquement InfluxDB à zéro réplique. Le script a vérifié deux fois que le pod était absent. Entre ces deux contrôles, il a reçu une mesure de 30,35 degrés et 78,09 pour cent d’humidité. Après le retour de la base, il a retrouvé les deux valeurs pour la même source et le même horodatage. Ce résultat montre que la reprise a fonctionné sur cette coupure courte. Une panne plus longue pourrait épuiser les tentatives.

## 12. Les données survivent à l’arrêt complet (45 s)

Pour ce deuxième essai, j’ai d’abord enregistré une paire de référence dans chaque environnement. J’ai arrêté les producteurs, attendu les dernières écritures, puis arrêté les autres services. À zéro heure quatorze minutes et trente-sept secondes, il ne restait aucun conteneur ni pod applicatif actif. Après le redéploiement, les quatre valeurs étaient intactes. Le moteur Docker et le cluster étaient restés disponibles pendant cet essai.

## 13. Compose et Kubernetes sur le même poste (35 s)

Les deux environnements utilisent les mêmes composants, avec des volumes distincts. Compose simplifie le lancement sur une machine. Kubernetes ajoute des contrôleurs capables de recréer un pod et de maintenir le nombre de réplicas demandé. Pour la démonstration, je peux donc comparer deux modes de déploiement sans changer la logique de collecte. Le cluster local reste dépendant d’une seule machine.

## 14. Ce que les essais démontrent (35 s)

Pour conclure, j’ai suivi les mesures du simulateur jusqu’à Grafana et montré que les données survivent au redéploiement. La mesure publiée pendant la panne courte a bien été récupérée. La prochaine étape serait de rendre la file d’attente durable, de sécuriser les échanges MQTT et de tester une restauration sur une autre machine. Merci pour votre attention. Je suis à votre disposition pour vos questions.

## Dix questions possibles du jury

### 1. Pourquoi MQTT ?

Le capteur publie sur un sujet sans connaître les abonnés. Le broker distribue les messages. Le capteur peut continuer à émettre pendant une interruption temporaire de la base.

### 2. QoS 1 garantit-il une seule écriture ?

Il garantit au moins une livraison sur le lien MQTT concerné. Un doublon est possible. La reprise conserve mesure, tags et date du point, ce qui limite les doublons dans InfluxDB.

### 3. Pourquoi un horodatage UTC ?

Il permet de comparer les événements indépendamment du fuseau horaire. Le stockage utilise la milliseconde. Les tests comparent aussi la source.

### 4. Pourquoi Node-RED ?

Le flux rend visibles la validation, la transformation et les reprises. Les écritures utilisent l’API HTTP d’InfluxDB. Les messages invalides sont rejetés.

### 5. Pourquoi distinguer Compose et Kubernetes ?

Compose démarre la pile sur le moteur local. Kubernetes maintient un état désiré et recrée les pods manquants via les contrôleurs.

### 6. Que mesurent les sondes ?

Startup laisse le service démarrer. Readiness conditionne le trafic du Service. Liveness permet un redémarrage si le processus ne répond plus. Le simulateur contrôle la fraîcheur du dernier accusé MQTT. Les tests applicatifs restent nécessaires.

### 7. Pourquoi y a-t-il plus de courbes que de pods ?

La fenêtre contient encore les séries de pods remplacés. Vérifier le nombre de pods actifs avec kubectl, puis regarder quelle courbe continue de progresser.

### 8. Est-ce du scaling automatique ?

Le script commande explicitement trois réplicas puis un. Le remplacement d’un pod supprimé est automatique. Aucun HPA basé sur les métriques n’est installé.

### 9. Les données sont-elles protégées contre toute panne ?

Le PVC survit à la recréation du pod. Un volume hostpath ne constitue pas une sauvegarde. Une perte du nœud ou de la file en mémoire reste possible.

### 10. Que changer en production ?

Authentifier MQTT, chiffrer les transports, protéger l’éditeur, séparer les droits d’écriture et de lecture, prévoir une file durable, des sauvegardes testées et une architecture multinœud.
