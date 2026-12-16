# Projet CI/CD Docker

Application HTTP Node.js sans dépendances externes, accompagnée de tests, d'une image Docker et d'un workflow GitHub Actions. L'application est accessible sur https://cicd.cybernyl.me/ lorsque Kali, Docker et le tunnel Cloudflare sont en fonctionnement.

## État du projet

- Les tests et la construction Docker sont configurés pour chaque push de branche et chaque pull request.
- Un push de tag commençant par `v` déclenche les tests, la construction et la publication d'une image versionnée sur GitHub Container Registry (GHCR), puis son déploiement via SSH et Cloudflare Access.
- Le script de déploiement vérifie la santé du nouveau conteneur et restaure le précédent en cas d'échec. Le retour arrière peut aussi être lancé manuellement.
- La version `v0.2.0` a validé la chaîne complète : tests, publication GHCR, déploiement et accès public.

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

Dans l'onglet Actions, vérifier que les tests, la publication et le déploiement réussissent. L'image produite sera `ghcr.io/roinyl/cicd:v1.0.0`. Le workflow utilise le `GITHUB_TOKEN` fourni par GitHub et demande la permission `packages: write` ; vérifier les autorisations Actions du dépôt en cas d'échec. L'image doit pouvoir être téléchargée depuis Kali ; celle de ce projet est publique. Le déploiement utilise le digest de l'image publiée, et non un tag susceptible d'être déplacé.

## Vérifier la chaîne

Après un push de branche ou une pull request, vérifier dans GitHub Actions que les tests et la construction de l'image ont réussi. Un test en échec bloque la construction et la suite du workflow.

Après un push de version, vérifier que les jobs `build` et `deploy` ont réussi, puis consulter https://cicd.cybernyl.me/health. Le résultat attendu est `{"status":"ok"}`. La machine hébergeant Kali doit rester allumée et le tunnel doit être connecté pour que l'adresse reste accessible.

## Déploiement et retour arrière

Le runner GitHub utilise Cloudflare Access pour accéder à `cicd-ssh.cybernyl.me`, puis se connecte au compte Kali par une clé SSH. Le serveur SSH, Docker, `flock`, `curl` et le tunnel Cloudflare doivent être actifs. La route web pointe vers `http://127.0.0.1:3000` ; la route SSH est protégée par une politique Access `Service Auth` et une authentification par clé SSH. La clé publique du serveur SSH est vérifiée par le client.

Configurer les secrets Actions suivants dans le dépôt :

- `CF_ACCESS_CLIENT_ID` et `CF_ACCESS_CLIENT_SECRET` : identifiants du token de service autorisé par la politique Cloudflare Access.
- `SSH_PRIVATE_KEY` : clé privée autorisée pour le déploiement sur Kali.
- `SSH_KNOWN_HOSTS` : clé publique du serveur SSH précédée de `cicd-ssh.cybernyl.me`.

Ne jamais versionner ces secrets. Le compte de déploiement peut utiliser Docker, ce qui donne des privilèges importants sur la machine ; utiliser une machine ou un compte isolé si possible, protéger les tags et limiter les personnes autorisées à modifier les workflows et les secrets.

Au déploiement, l'ancienne version est conservée dans un conteneur arrêté nommé `cicd-app-rollback`. Si le nouveau conteneur ne démarre pas ou ne passe pas son contrôle de santé, le script rétablit l'ancien. Pour revenir manuellement à la version précédente, depuis Kali et la racine du projet :

```sh
bash deploy/deploy.sh --rollback
```

Cette commande nécessite que le conteneur de retour arrière et son image soient encore présents. Un premier déploiement sans version précédente ne peut pas être restauré automatiquement. Éviter de supprimer ces éléments avec un nettoyage Docker. Une indisponibilité du tunnel ou une coupure de la machine peut empêcher l'accès public même si le contrôle de santé local réussit.