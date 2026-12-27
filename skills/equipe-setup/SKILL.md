---
name: equipe-setup
description: Installe le projet partage de l'equipe sur un PC neuf (installe Git si besoin, recupere le depot GitHub, installe le plugin Rojo). A utiliser quand un nouvel ordinateur rejoint l'equipe, ou quand le dossier du projet est absent/brise.
---

# Installer le projet de l'equipe sur un PC neuf

Le **seul prerequis est Antigravity**. Tout le reste s'installe avec ces commandes.

Depot : `https://github.com/juls0192837465-star/antigravity-team.git`

## 1) Git (seulement s'il manque)

Verifie d'abord : `git --version`.
Si absent, installe-le :
```
winget install --id Git.Git -e --source winget --accept-source-agreements --accept-package-agreements
```
Puis rouvre le terminal (ou ajoute `%ProgramFiles%\Git\cmd` au PATH).

## 2) Recuperer le projet (sur le Bureau)

PowerShell :
```
$d = [Environment]::GetFolderPath('Desktop'); git clone https://github.com/juls0192837465-star/antigravity-team.git "$d\antigravity-team"
```

## 3) Installer les plugins (Antigravity + Rojo)

```
& "$d\antigravity-team\INSTALLER.bat"
```
(ou, si le projet est deja ouvert : lancer `INSTALLER.bat` depuis le dossier)

## 4) Ouvrir dans Antigravity

Dans Antigravity : **Ouvrir le dossier** -> le dossier `antigravity-team`.

## Ensuite
- Pour travailler : lancer `DEMARRER.vbs` (ouvre Antigravity + Rojo, et ferme Rojo a la fermeture).
- La synchro se fait avec la skill `equipe-sync`.
