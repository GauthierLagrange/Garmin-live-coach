# Garmin Live Coach — Pipeline de Télémétrie Edge en Temps Réel

> Pipeline de télémétrie biométrique en temps réel entre une montre connectée et un Homelab auto-hébergé, propulsé par **Redpanda**, **K3s** et **Python**.
## Présentation du projet

Lors d'une activité sportive telle que la course à pied ou le cyclisme, pouvoir anticiper le dénivelé ou analyser une dérive physiologique (dérive cardiaque, baisse d'allure, chute de cadence) en temps réel peut être utile pour mieux gérer son effort. Ce projet met en œuvre une architecture distribuée à faible latence qui transmet les métriques biométriques d'une montre connectée vers un serveur personnel hébergeant un agent IA. Couplé à un serveur MCP dédié à Garmin pour contextualiser les données avec l'historique des séances passées, cet agent analyse le flux d'événements en direct et restitue des recommandations vocales adaptées.


Au-delà du cas d'usage sportif, ce dépôt constitue une mise en pratique d'ingénierie autour de **l'ingestion de télémétrie haute fréquence, des microservices événementiels et de l'orchestration sous contraintes de ressources strictes**.

---

## Architecture Système

```mermaid
flowchart LR
    subgraph Edge ["Couche Edge"]
        W[Montre connecté]
    end

    subgraph Homelab ["Homelab (Cluster K3s — 2 Go RAM)"]
        API[API d'Ingestion<br/>Python / FastAPI]
        RP[(Broker Redpanda<br/>Single-Node C++)]
        CONS[Consommateur Analytique<br/>Worker Python]
        AI[Agent IA Coach & Synthèse Vocale]
    end

    W -- "HTTP POST / JSON (1Hz)" --> API
    API -- "Publication Asynchrone" --> RP
    RP -- "Topic : garmin.telemetry.raw" --> CONS
    CONS -. "Alerte de Seuil / Requête" .-> AI
    AI -. "Réponse" .-> W
```

### Flux de données
1. **Acquisition Edge :** La montre capture la télémétrie biométrique (fréquence cardiaque, allure, cadence, GPS) à 1 Hz et envoie les données au format JSON via HTTP.
2. **Passerelle d'Ingestion :** Un microservice asynchrone **FastAPI** valide les requêtes entrantes et agit comme un producteur Kafka non bloquant.
3. **Bus de Streaming Événementiel :** **Redpanda** (choisi à la place d'Apache Kafka pour éliminer la surcharge mémoire de la JVM) découple l'ingestion du traitement.
4. **Traitement de Flux :** Des consommateurs Python s'abonnent au topic `garmin.telemetry.raw` pour calculer des métriques glissantes et détecter les dépassements de seuils en direct afin de soliciter un agent par une requête.
5. **Orchestration IA & Retour :** Déclenché par une alerte d'un worker python ou une requête vocale de l'utilisateur, l'agent IA interroge si nécessaire le serveur **MCP Garmin** pour contextualiser la requête avec l'historique sportif, puis génère une recommandation concise restituée à l'utilisateur.

---

## Feuille de Route (Milestones)

- [ ] **v0.1 — Liaison Télémétrique Directe :** Initialisation du monorepo, prototype d'envoi HTTP depuis la montre Garmin et endpoint de réception directe FastAPI.
- [ ] **v0.2 — Pipeline de Streaming Redpanda :** Déploiement single-node de Redpanda sous contrainte de 2 Go de RAM, définition du schéma de topic, intégration du producteur asynchrone et premier consommateur Python avec alerte de seuil.