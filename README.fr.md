# Infrastructure as Code sur AWS avec CloudFormation

🇬🇧 [English version](README.md)

Ce dépôt regroupe mes projets d'**Infrastructure as Code** réalisés pendant le programme **AWS re/Start**. Chaque dossier contient ma propre version du modèle CloudFormation, un README qui explique mes choix et les difficultés rencontrées, ainsi que des captures de mes résultats.

## Projets

| Projet | Ce que j'y montre | Statut |
|---|---|---|
| [Lab 190 – Automatisation avec CloudFormation](lab-190-automatisation/README.fr.md) | Créer une pile, la faire évoluer par mises à jour (bucket S3, puis serveur EC2) et la supprimer | ✅ Terminé |
| [Lab 191 – Dépannage de CloudFormation](lab-191-depannage/README.fr.md) | Diagnostiquer un déploiement en échec en CLI, filtrer les événements avec JMESPath, désactiver l'annulation pour enquêter | ✅ Terminé |
| [Lab 192 – Défi CloudFormation](lab-192-defi/README.fr.md) | Écrire seule un modèle pour un VPC avec un serveur privé injoignable depuis Internet | ✅ Terminé |

## Compétences
- **AWS CloudFormation** : paramètres, références (`!Ref`), sorties, mises à jour de pile
- **Réseau AWS** : VPC, sous-réseaux, passerelle Internet, tables de routage, groupes de sécurité
- **Bonnes pratiques** : validation avec `cfn-lint`, chiffrement S3, principe du moindre accès
- **Débogage** : lecture des erreurs YAML et des événements de pile, requêtes JMESPath, `--on-failure DO_NOTHING`

## Outils
AWS CloudFormation · Amazon VPC · Amazon EC2 · Amazon S3 · AWS CLI · cfn-lint · VS Code · Git

---
*Les énoncés des labs appartiennent à AWS. Ce dépôt contient uniquement mon travail et mes résultats.*
