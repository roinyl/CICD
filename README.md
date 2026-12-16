# Projet CI/CD Docker

Application HTTP Node.js sans dépendances externes, accompagnée de tests, d'une image Docker et d'un workflow GitHub Actions.

## État du projet

- Les tests et la construction Docker sont configurés pour chaque push de branche et chaque pull request.
- Un push de tag commençant par `v` déclenche les tests puis la construction et la publication d'une image versionnée sur GitHub Container Registry (GHCR).
- **Le déploiement distant, l'accès public via Cloudflare et le retour arrière ne sont pas encore configurés.** Ils seront ajoutés après vérification de l'installation Kali/Cloudflare.

## Prérequis

Node.js 20 ou plus, Git et Docker avec son moteur démarré. Pour la CI et la publication, il faut également un dépôt GitHub et GitHub Actions activé.

## Exécution locale

Depuis la racine du projet :

```sh
npm test
npm start
```

L'application répond en JSON à `http://localhost:3000/`. Le point de contrôle `http://localhost:3000/health` renvoie un statut de santé. Arrêter le serveur avec Ctrl+C.

Avec Docker :

```sh
docker build -t projet-cicd-local .
docker run --rm -p 127.0.0.1:3000:3000 projet-cicd-local
```

Le port est lié uniquement à la machine locale pour cet essai. Arrêter le conteneur avec Ctrl+C.

## Publier une version

Une fois ce projet poussé sur GitHub, créer et pousser un tag simple compatible Docker, par exemple :

```sh
git tag v1.0.0
git push origin v1.0.0
```

Dans l'onglet Actions, vérifier que les tests et la publication réussissent. L'image produite sera `ghcr.io/<proprietaire>/<depot>:v1.0.0`, avec le propriétaire et le nom du dépôt en minuscules. Le workflow utilise le `GITHUB_TOKEN` fourni par GitHub et demande la permission `packages: write` ; vérifier les autorisations Actions du dépôt en cas d'échec. La visibilité du package GHCR et les droits de lecture du serveur devront être configurés avant le déploiement.

## Déploiement et retour arrière

À mettre en place : choisir une méthode sécurisée permettant au workflow de joindre Kali, puis déployer l'image publiée, vérifier `/health` et rétablir l'image précédente si la nouvelle version échoue. L'URL publique, la procédure et les secrets nécessaires seront documentés une fois la solution validée. Cloudflare ne rend pas à lui seul la machine accessible en SSH ; son mode d'utilisation reste à déterminer.