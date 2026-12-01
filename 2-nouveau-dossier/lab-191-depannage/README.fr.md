# Lab 191 – Dépanner un déploiement CloudFormation

🇬🇧 [English version](README.md)

## Le problème
Par défaut, une pile CloudFormation qui échoue est annulée (rollback) : elle supprime tout ce qu'elle a créé. Le compte reste propre, mais les preuves disparaissent aussi. Dans ce lab, je devais déployer une pile qui échouait, trouver la cause en ligne de commande, et garder les ressources en place pour enquêter.

## Ce que j'ai fait
Tout a été fait avec l'**AWS CLI** depuis un hôte Linux, sans la console :

1. **Apprendre JMESPath**, le langage de requête de l'option `--query`, pour extraire seulement l'information utile de longues sorties JSON
2. **Déployer la pile** (VPC, sous-réseau, groupe de sécurité, bucket S3, serveur web et une `WaitCondition`) et **la suivre en direct**
3. **Diagnostiquer l'échec** en filtrant les événements de la pile
4. **Recréer la pile avec `--on-failure DO_NOTHING`** pour désactiver l'annulation et garder le serveur web à analyser

Mes commandes sont dans [`troubleshooting-commands.sh`](troubleshooting-commands.sh).

## Comment l'échec se produit

```mermaid
sequenceDiagram
    participant CFN as CloudFormation
    participant EC2 as Serveur web (EC2)
    participant WC as WaitCondition
    CFN->>EC2: Créer l'instance + lancer le script de démarrage
    CFN->>WC: Attendre 1 signal de succès (délai : 60 s)
    EC2--xWC: Aucun signal de succès envoyé
    WC-->>CFN: Délai dépassé : « Received 0 conditions when expecting 1 »
    CFN->>CFN: CREATE_FAILED → annulation automatique
```

Une `WaitCondition` met la pile en pause jusqu'à ce que le serveur confirme, à la fin de son script de démarrage, que son installation a réussi. Si le signal n'arrive jamais, toute la pile échoue, **même si le serveur lui-même a été créé correctement**.

## Étape par étape

### 1. Interroger du JSON avec JMESPath
Avant de toucher à la pile, je me suis exercée avec JMESPath sur un exemple de sortie de `describe-stack-resources`. Par exemple, ne garder que les instances EC2 :

![Filtre JMESPath](captures/01-jmespath-filter.png)

### 2. Déployer la pile

![create-stack](captures/02-create-stack.png)

J'ai suivi la création de chaque ressource avec `watch`, rafraîchi toutes les 5 secondes. Toutes les ressources sont passées à `CREATE_COMPLETE`… sauf la `WaitCondition`, bloquée en `CREATE_IN_PROGRESS` :

![WaitCondition en cours](captures/03-waitcondition-in-progress.png)

Puis l'annulation a commencé : CloudFormation a supprimé les ressources une à une, y compris le serveur web.

![Annulation](captures/04-rollback.png)

### 3. Trouver la cause
Plutôt que de faire défiler des dizaines d'événements, j'ai filtré seulement les événements `CREATE_FAILED` avec une requête JMESPath. La raison est explicite : **la WaitCondition a expiré sans recevoir de signal**.

![Délai de la WaitCondition dépassé](captures/05-waitcondition-timeout.png)

### 4. Garder les ressources pour enquêter
J'ai supprimé la pile en échec, puis je l'ai recréée avec `--on-failure DO_NOTHING` :

![Recréer avec DO_NOTHING](captures/06-recreate-do-nothing.png)

Cette fois, la `WaitCondition` échoue, mais **l'instance reste en `CREATE_COMPLETE`** :

![Instance conservée](captures/07-instance-kept.png)

La pile est en `CREATE_FAILED` et le serveur web est `running`, avec une adresse IP publique à laquelle je peux me connecter pour lire ses journaux (`/var/log/cloud-init-output.log`) :

![describe-stacks](captures/08-describe-stacks.png)

## Difficultés rencontrées et solutions

| Problème | Cause | Solution |
|---|---|---|
| La pile échoue alors que toutes les ressources semblent saines | Seule la `WaitCondition` échoue, et elle passe inaperçue parmi une douzaine de ressources | Filtrer les événements avec `--query "StackEvents[?ResourceStatus == 'CREATE_FAILED']"` |
| L'annulation supprime le serveur que je veux examiner | Comportement par défaut de CloudFormation | Recréer la pile avec `--on-failure DO_NOTHING` |
| Les sorties de la CLI sont longues et difficiles à lire | JSON brut | Utiliser JMESPath (`--query`) et `--output table` |

**Ce que j'en retiens :** une pile en échec ne veut pas toujours dire une ressource en échec. Le champ `ResourceStatusReason` donne la vraie cause, et désactiver l'annulation (en environnement de test seulement) permet d'enquêter sur le vrai serveur au lieu de deviner.

## Ce que je ferais différemment en production
- Garder l'**annulation par défaut** en production, et réserver `DO_NOTHING` aux environnements de test
- Envoyer les journaux du serveur vers **CloudWatch Logs** pour les lire sans se connecter en SSH
- Utiliser **`cfn-init` et `cfn-signal`** avec une `CreationPolicy` plutôt qu'une `WaitCondition` séparée
- Prévoir un **délai réaliste** pour l'installation (60 secondes, c'est court)
- Ne jamais taper de clés d'accès dans un terminal enregistré : utiliser un **rôle IAM** sur l'instance

---
*Projet réalisé dans le cadre du programme AWS re/Start. L'énoncé et le modèle de départ appartiennent à AWS ; ce dossier contient mes commandes, mon diagnostic et mes résultats.*
