# Lab 192 – Défi CloudFormation : un serveur privé dans un VPC sur mesure

🇬🇧 [English version](README.md)

## Le problème
Cette fois, pas d'instructions pas à pas : je devais **écrire seule un modèle CloudFormation** qui construit un réseau complet pour une brûlerie de café fictive, avec un serveur qui reste **hors d'atteinte depuis Internet**. L'environnement du lab ajoutait des contraintes :
- Seule la console était permise (le terminal du lab n'avait aucun droit)
- La lecture des paramètres SSM était bloquée : l'ID de l'AMI devait être fourni à la main
- `validate-template` n'était pas disponible : j'ai donc validé le modèle **sur mon ordinateur avec `cfn-lint`** avant de le téléverser

## Ce que j'ai construit
Un modèle ([`vpc-private-server.yaml`](vpc-private-server.yaml)) avec les 6 ressources du défi, bien reliées entre elles :

| Ressource | Rôle |
|---|---|
| VPC `10.0.0.0/16` | Le réseau privé |
| Passerelle Internet | La porte entre le VPC et Internet |
| Attachement de la passerelle | Relie la passerelle au VPC (sinon elle reste *Detached*) |
| Sous-réseau privé `10.0.1.0/24` | Aucune IP publique attribuée au lancement (`MapPublicIpOnLaunch: false`) |
| Groupe de sécurité | SSH (port 22) permis depuis partout, dans **mon** VPC |
| Serveur t3.micro | Dans le sous-réseau privé, protégé par le groupe de sécurité |

## Architecture

```mermaid
flowchart LR
    Internet((Internet)) --- IGW["Passerelle Internet<br/>Attached"]
    IGW --- VPC
    subgraph VPC["VPC 10.0.0.0/16"]
        subgraph Private["Sous-réseau privé 10.0.1.0/24"]
            EC2["Serveur t3.micro<br/>IP privée 10.0.1.32<br/>aucune IP publique<br/>SSH 22 permis"]
        end
    end
```

## Résultats
La pile `lab192-haby` a été créée avec succès dans us-west-2, avec un modèle validé par `cfn-lint` :

![Pile en CREATE_COMPLETE](captures/01-stack-create-complete.png)

![cfn-lint, code de sortie 0](captures/02-cfn-lint-ok.png)

J'ai ensuite vérifié dans la console que chaque ressource est reliée **au même VPC** :

| Vérification | Valeur relevée dans la console |
|---|---|
| Passerelle Internet : état / VPC | `Attached` / `vpc-0aead4ec78b91926f` |
| Sous-réseau : VPC / CIDR | `vpc-0aead4ec78b91926f` / `10.0.1.0/24` |
| Sous-réseau : IPv4 publique automatique | `No` |
| Groupe de sécurité : VPC / règle entrante | `vpc-0aead4ec78b91926f` / `SSH · 22 · 0.0.0.0/0` |
| Serveur : type / sous-réseau | `t3.micro` / le sous-réseau privé ci-dessus |
| Serveur : IPv4 privée / publique | `10.0.1.32` / **aucune** |

## Les notions que j'ai dû comprendre
- **Pourquoi l'attachement compte :** dans l'onglet Resources, il n'a pas d'ID propre (`IGW|vpc-…`), parce que c'est un lien et non un objet. Sans lui, la passerelle existe, mais elle reste *Detached* et ne sert à rien.
- **Pourquoi le serveur est injoignable malgré SSH ouvert à `0.0.0.0/0` :** le groupe de sécurité dit seulement *qui a le droit d'entrer*. Pour être joint depuis Internet, le serveur aurait aussi besoin d'une **adresse IP publique**, que le sous-réseau privé n'attribue pas.
- **Pourquoi CloudFormation crée le serveur en dernier :** chaque `!Ref` crée une dépendance. Le serveur fait référence au sous-réseau et au groupe de sécurité, donc CloudFormation a besoin de leurs ID et les crée d'abord.

## Un vrai problème résolu

| Étape | Ce qui s'est passé |
|---|---|
| **Symptôme** | À la page *Review and create*, la console affichait *« The template appears to have changed since upload. »* Après le `CREATE_COMPLETE`, mes ressources s'appelaient `brulerie-haby-…` au lieu des noms attendus. |
| **Hypothèse** | La pile avait été créée avec une **ancienne version** de mon fichier `.yaml`, parce que je l'avais modifié après l'avoir téléversé. |
| **Test** | J'ai ouvert l'onglet **Template** de la pile et je l'ai comparé à mon fichier : les étiquettes correspondaient à l'ancienne version, ce qui confirmait l'hypothèse. |
| **Correctif** | Plutôt que de mettre à jour une pile déjà en `CREATE_COMPLETE`, j'ai repris le contenu exact de l'onglet Template comme modèle final, pour que mon fichier corresponde à ce qui est vraiment déployé, puis je l'ai revalidé avec `cfn-lint`. |

**Ce que j'en retiens :** la référence, c'est le modèle déployé, pas le fichier sur mon ordinateur. L'onglet **Template** d'une pile montre exactement ce que CloudFormation a utilisé.

## Ce que je ferais différemment en production
- Limiter SSH à l'IP d'un administrateur ou à un bastion, ou mieux, utiliser **Session Manager** sans aucun port ouvert
- Ajouter une **passerelle NAT** (ou des points de terminaison VPC) pour que le serveur privé puisse télécharger ses mises à jour
- Répartir les sous-réseaux sur **deux zones de disponibilité**
- Lire l'ID de l'AMI dans **SSM Parameter Store** (bloqué au lab) pour toujours avoir la dernière image
- Garder le modèle dans Git et le déployer avec un **pipeline CI/CD**, pour que la version déployée corresponde toujours au dépôt

---
*Projet réalisé dans le cadre du programme AWS re/Start. L'énoncé du défi appartient à AWS et à mon collège ; ce dossier contient mon propre modèle et mes résultats.*
