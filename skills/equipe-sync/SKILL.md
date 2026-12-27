---
name: equipe-sync
description: Synchronise le projet partage de l'equipe avec GitHub. Utiliser pour RECUPERER le travail des 2 autres (pull), ou ENVOYER le sien (push). A declencher des qu'on veut synchroniser, recuperer, partager, envoyer ou mettre a jour le travail de l'equipe.
---

# Synchronisation de l'equipe

Le projet est un **depot Git partage** entre 3 personnes (3 PC). Ce dossier est deja relie a GitHub.
Les commandes se lancent dans le **dossier du projet**.

## Recuperer le travail des 2 autres (au debut d'une session, et avant chaque tache)

```
git pull --rebase --autostash
```

## Envoyer ton travail (quand une tache est finie)

```
git add -A
git -c core.editor=true commit -m "sync equipe"
git push
```

## En une seule fois (comme le vieux SYNC.bat)

```
git pull --rebase --autostash
git add -A
git -c core.editor=true commit -m "sync equipe"
git push
```

## Si ca ne marche pas
- `git n'est pas reconnu` -> Git n'est pas installe. Voir la skill `equipe-setup`.
- `Ce dossier n'est pas relie a GitHub` -> le dossier n'est pas un depot. Voir la skill `equipe-setup`.
- Premier `push` : une page GitHub peut s'ouvrir pour se connecter **une seule fois** (il faut etre ajoute comme collaborateur sur le depot).
