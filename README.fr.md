# Lab 190 – Automatiser une infrastructure avec CloudFormation

🇬🇧 [English version](README.md)

## Le problème
Créer une infrastructure à la main dans la console est lent, et on oublie facilement une étape. Avec l'Infrastructure as Code, toute l'infrastructure est décrite dans un fichier : on la crée, on la modifie et on la supprime en une commande, toujours de la même façon.

## Ce que j'ai construit
Un modèle CloudFormation ([`infrastructure.yaml`](infrastructure.yaml)) que j'ai fait évoluer en trois étapes, comme on ferait dans un vrai projet :

1. **Le réseau** : VPC, passerelle Internet, sous-réseau public, table de routage et groupe de sécurité
2. **Le stockage** : ajout d'un bucket S3 par une **mise à jour** de la pile, sans recréer le réseau
3. **Le calcul** : ajout d'un serveur EC2 relié au réseau et au groupe de sécurité avec `!Ref`

Pour finir, j'ai supprimé la pile, ce qui supprime automatiquement toutes les ressources qu'elle a créées.

## Architecture

```mermaid
flowchart TB
    Internet((Internet)) --> IGW[Passerelle Internet]
    subgraph VPC["VPC 10.0.0.0/16"]
        IGW --> RT[Table de routage<br/>0.0.0.0/0 → passerelle]
        subgraph Public["Sous-réseau public 10.0.0.0/24"]
            EC2["App Server<br/>t3.micro<br/>groupe de sécurité : HTTP 80"]
        end
        RT --> Public
    end
    S3[(Bucket S3<br/>chiffré, accès public bloqué)]
```

## Services utilisés

| Service | Rôle dans le projet |
|---|---|
| AWS CloudFormation | Crée, met à jour et supprime toutes les ressources à partir du modèle |
| Amazon VPC | Réseau isolé avec un sous-réseau public et sa route vers Internet |
| Amazon EC2 | Serveur d'application (t3.micro, Amazon Linux 2023) |
| Amazon S3 | Stockage d'objets |
| AWS Systems Manager Parameter Store | Fournit l'ID de la dernière AMI Amazon Linux, quelle que soit la région |

## Ce que j'ai ajouté par rapport au lab
- **Bucket S3 sécurisé** : chiffrement par défaut et blocage de tout accès public (dans le lab, le bucket n'avait aucune propriété)
- **Aucun port SSH ouvert** : le groupe de sécurité n'autorise que HTTP
- **Paramètres pour les plages d'adresses IP** : le même modèle peut servir avec d'autres CIDR
- **Sorties (Outputs)** : l'ID du VPC, le nom du bucket et l'ID du serveur s'affichent après le déploiement
- **Commentaires** dans le modèle pour expliquer chaque bloc (en anglais, comme le code)

## Difficultés rencontrées et solutions

| Problème | Cause | Solution |
|---|---|---|
| Erreur `Map keys must be unique` à la mise à jour | Le bucket était mal indenté et se retrouvait **à l'intérieur** du bloc VPC | Remettre le bucket au même niveau d'indentation que les autres ressources (2 espaces sous `Resources:`) |
| Le paramètre de l'AMI n'était pas reconnu | Je l'avais placé sous `Resources:` au lieu de `Parameters:` | Le déplacer dans la section `Parameters:` |
| `cfn-lint` : erreur E3031 sur le groupe de sécurité | AWS refuse l'apostrophe dans `GroupDescription` | Réécrire la description sans apostrophe |

**L'erreur d'indentation**, signalée par VS Code : `MyS3Bucket` est décalé de deux espaces et devient une clé du bloc `LabVPC`.

![Erreur Map keys must be unique](captures/01-erreur-indentation.png)

**Le paramètre de l'AMI placé dans `Resources:`** (à gauche, l'éditeur souligne les références en rouge)…

![Paramètre AMI mal placé](captures/02-parametre-mal-place.png)

**…puis déplacé dans `Parameters:`**, où il doit être :

![Paramètre AMI corrigé](captures/03-correction-parametres.png)

**Ce que j'en retiens :** en YAML, l'indentation n'est pas de la mise en forme, c'est la structure du fichier. Et il vaut mieux valider le modèle avec `cfn-lint` **avant** de déployer, plutôt que d'attendre l'erreur dans la console.

## Déployer et supprimer

```bash
# Vérifier le modèle
cfn-lint infrastructure.yaml

# Créer la pile
aws cloudformation deploy \
  --template-file infrastructure.yaml \
  --stack-name lab190

# Voir les sorties
aws cloudformation describe-stacks --stack-name lab190 \
  --query "Stacks[0].Outputs"

# Supprimer la pile et toutes ses ressources
aws cloudformation delete-stack --stack-name lab190
```

> Le bucket doit être vide pour que la suppression réussisse.

## Résultats

Pendant le lab, j'ai déployé la pile dans la région us-west-2 (Oregon).

**Les 10 ressources de la pile créées avec succès**, dont le bucket S3 (`MyS3Bucket`) et le serveur (`MyEC2Instance`) ajoutés par mises à jour :

![Ressources en CREATE_COMPLETE](captures/04-ressources-create-complete.png)

**Les paramètres de la pile** : l'AMI est résolue automatiquement à partir du chemin Parameter Store. J'ai choisi un VPC en `10.0.0.0/20` (4 096 adresses) :

![Paramètres de la pile](captures/05-parametres-pile.png)

J'ai ensuite supprimé la pile, ce qui a supprimé ses 10 ressources.

> ID de compte et adresse de la console masqués sur les captures.

## Ce que je ferais différemment en production
- Placer le serveur dans un **sous-réseau privé**, derrière un équilibreur de charge
- Utiliser **deux zones de disponibilité** pour la haute disponibilité
- Donner au serveur un **rôle IAM** avec seulement les droits nécessaires sur le bucket
- Accéder au serveur avec **Session Manager** plutôt que SSH
- Ajouter **HTTPS** (port 443) avec un certificat
- Déployer le modèle avec un **pipeline CI/CD** (GitHub Actions) plutôt qu'à la main

---
*Projet réalisé dans le cadre du programme AWS re/Start. L'énoncé appartient à AWS ; ce dépôt contient ma propre version du modèle et mes résultats.*
