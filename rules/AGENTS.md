# Equipe Antigravity - regles toujours actives

> Ne s'applique QUE si le projet courant fait partie de l'equipe : c'est le cas si le dossier contient
> un fichier `team/CONTEXT.md`, OU si l'utilisateur parle de "l'equipe" / du jeu Roblox partage.
> Sinon, ignore ce plugin et reponds normalement.

Ce projet est code par **3 personnes sur 3 PC**, en meme temps, via Antigravity.
Tout le monde partage le meme dossier (un depot Git) et le meme journal : `team/CONTEXT.md`.

## Toujours
- Reponds en **francais**, simplement.
- Le journal `team/CONTEXT.md` est la source de verite partagee : lis-le avant de coder, ecris dedans apres avoir code.

## AU DEBUT de chaque session (obligatoire)
1. Synchronise pour recuperer le travail des autres : utilise la skill `equipe-sync` (action "recuperer"/pull).
2. Lis `team/CONTEXT.md` : etat du projet + section "Journal" (ce que les autres ont fait).

## AVANT chaque nouvelle tache (obligatoire)
1. Relance la synchro (recuperer) pour prendre les dernieres mises a jour.
2. Relis la fin de `team/CONTEXT.md`.
3. Reprends ton travail **en tenant compte** de ce que les autres viennent de faire.

## QUAND TU AS FINI une tache (obligatoire)
1. Ajoute une ligne a la fin de la section "Journal" de `team/CONTEXT.md`, au format :
   - `AAAA-MM-JJ HH:MM` **TonNom** [FAIT] : description courte
   (TonNom = la personne sur ce PC : demande-le la premiere fois puis retiens-le.)
2. Synchronise pour l'envoyer aux 2 autres : skill `equipe-sync` (action "envoyer"/push).

## Regles
- Ne refais jamais ce qui existe deja. Tiens compte du travail des 2 autres.
- Un seul fichier partage a la fois : si tu edites `team/CONTEXT.md`, relis-le juste avant pour ne rien ecraser.
- Si le projet n'est pas encore installe sur ce PC, utilise la skill `equipe-setup`.
