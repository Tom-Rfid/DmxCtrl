# Publier une version de DmxController

🇬🇧 *Short version: run `.\release.ps1 2.0.1` on an up-to-date `main` (pushes tag `v2.0.1`,
the GitHub workflow builds and publishes), or `.\release.ps1 2.0.1 -Local -Upload` to build
and publish from your own PC.*

Une release GitHub contient deux fichiers, fabriqués à partir du même exe :

| Fichier | Contenu |
|---|---|
| `DmxController-<version>-setup.exe` | installateur Inno Setup ([installer/DmxController.iss](../installer/DmxController.iss)) : installation par utilisateur sans droits administrateur, menu Démarrer, icône bureau en option, exemples, désinstallation |
| `DmxController-<version>-win-x64-portable.zip` | `DmxController.exe` (un seul fichier, .NET compris) + `Examples\` + `README.txt` + `LICENSE.txt` |

Le texte de la release vient de [.github/release-notes.md](../.github/release-notes.md)
(`{VERSION}` y est remplacé par le numéro).

## Choisir le numéro

`MAJEUR.MINEUR.CORRECTIF`, par exemple après `2.0.0` :

- `2.0.1` : corrections seulement ;
- `2.1.0` : nouvelles fonctions (un nouvel appareil, un nouvel onglet…) ;
- `3.0.0` : changement qui casse les anciennes configurations.

Le numéro est injecté à la compilation (`-p:Version=…`) : pas besoin de modifier
`App/DmxController.csproj`. Un numéro déjà publié ne peut pas resservir.

## 1. Par GitHub (recommandé)

La compilation se fait sur un serveur Windows de GitHub
([.github/workflows/release.yml](../.github/workflows/release.yml)) : tests, exe, zip,
installateur, puis création de la release. Environ 5 minutes. Trois façons de le lancer :

**a. Avec le script** (dans le dossier du projet, sur `main` à jour, sans fichier modifié) :

```powershell
.\release.ps1 2.0.1        # ou double-clic sur release.cmd / "release.cmd 2.0.1" dans cmd
```

Le script vérifie le dépôt (branche `main`, rien à commiter, à jour avec GitHub, tag pas
encore utilisé), crée le tag `v2.0.1` et le pousse : c'est ce tag qui lance le workflow.

**b. À la main avec git** — c'est exactement ce que fait le script :

```powershell
git checkout main
git pull
git tag -a v2.0.1 -m "DmxController 2.0.1"
git push origin v2.0.1
```

**c. Depuis le site GitHub, sans rien sur le PC** :
[Actions](https://github.com/Tom-Rfid/DmxCtrl/actions) > **Release** (colonne de gauche) >
**Run workflow** > version `2.0.1` > **Run workflow**. La release est faite depuis le dernier
commit de `main`.

Suivi : onglet [Actions](https://github.com/Tom-Rfid/DmxCtrl/actions) (ou `gh run watch`).
Résultat : [Releases](https://github.com/Tom-Rfid/DmxCtrl/releases).

## 2. À la main, sur le PC

Utile si GitHub Actions ne marche pas, ou pour tester l'installateur avant de publier.

Prérequis :

- SDK .NET 10 ;
- [Inno Setup 6](https://jrsoftware.org/isinfo.php) pour l'installateur :
  `winget install JRSoftware.InnoSetup` (sans lui, seul le zip est fabriqué) ;
- pour publier depuis le PC : [GitHub CLI](https://cli.github.com/)
  (`winget install GitHub.cli`, puis `gh auth login` une fois).

**Avec le script :**

```powershell
.\release.ps1 2.0.1 -Local              # tests + exe + zip + installateur dans dist\
.\release.ps1 2.0.1 -Local -SkipTests   # sans les tests (plus rapide)
.\release.ps1 2.0.1 -Local -Upload      # ... puis crée la release v2.0.1 et y joint les fichiers
```

Avec `-Upload`, la release est rattachée au commit actuel : il doit déjà être sur GitHub
(`git push`). Si la release existe déjà, ses fichiers sont remplacés.

**Sans le script, étape par étape :**

1. `publish.cmd` (ou `dotnet publish …`, voir le script) : produit `publish\win-x64\DmxController.exe`
   avec `Examples\` et `README.txt`.
2. Zip portable : clic droit sur le contenu de `publish\win-x64` > *Compresser dans un
   fichier ZIP*, nommé `DmxController-2.0.1-win-x64-portable.zip`.
3. Installateur : ouvrir `installer\DmxController.iss` dans Inno Setup et compiler, ou
   `ISCC.exe /DAppVersion=2.0.1 installer\DmxController.iss` → `dist\DmxController-2.0.1-setup.exe`.
   Sans `/DAppVersion`, la version vaut `0.0.0`.
4. Sur GitHub : [Releases](https://github.com/Tom-Rfid/DmxCtrl/releases) > **Draft a new release** >
   tag `v2.0.1` (*Create new tag on publish*, cible `main`), titre `DmxController 2.0.1`,
   coller le texte de `.github/release-notes.md` (remplacer `{VERSION}`), glisser les deux
   fichiers, **Publish release**.

> ⚠ Créer la release depuis le site avec un **nouveau** tag déclenche normalement aussi le workflow :
> il recompilera et remplacera les deux fichiers par les siens (même contenu). Pour garder
> exactement tes fichiers, crée d'abord le tag avec git, ou supprime le lancement dans Actions.

## Dépannage

| Problème | Solution |
|---|---|
| Le workflow est rouge | Actions > le lancement > l'étape en rouge : lire l'erreur. Après correction sur `main`, relancer avec **Run workflow** et la même version (les fichiers sont remplacés). |
| « le tag existe déjà » | Choisir un autre numéro. Pour vraiment refaire une version ratée : supprimer la release sur GitHub, puis `git push --delete origin v2.0.1` et `git tag -d v2.0.1`. |
| SmartScreen avertit au lancement | Normal : les fichiers ne sont pas signés (*Informations complémentaires* > *Exécuter quand même*). Seul un certificat de signature de code payant le supprime. |
| `release.ps1` refusé (« exécution de scripts désactivée ») | Passer par `release.cmd`, ou `powershell -ExecutionPolicy Bypass -File release.ps1 2.0.1`. |
| Pas de **Release** dans Actions | Le workflow doit être sur `main` : la branche où il a été ajouté n'est pas fusionnée. |

## Pour Claude (session cloud)

Ce qui a marché pour la 2.0.0 et ce qui est bloqué par le proxy de la session :

- **Bloqué** : pousser un tag (`git push origin vX` → HTTP 403), créer un tag ou une ref par
  l'API (`git/tags`, `git/refs`), lire l'onglet Actions (`actions/runs`), compiler ici
  (NuGet inaccessible : `dotnet restore` échoue, donc pas de `-Local`).
- **Autorisé** : pousser une branche, ouvrir / fusionner une PR (`PUT pulls/N/merge`), et
  lancer le workflow à la main :
  `gh api -X POST repos/Tom-Rfid/DmxCtrl/actions/workflows/release.yml/dispatches -f ref=main -f 'inputs[version]=X.Y.Z'`
  (réponse vide = accepté ; non confirmé que ce soit cet appel qui a publié la 2.0.0).
- **Vérifier** le résultat 5 à 10 minutes après par l'API des releases :
  `gh api repos/Tom-Rfid/DmxCtrl/releases --jq '.[0] | .tag_name, [.assets[].name]'`.
- Si rien n'apparaît : demander à Thomas d'ouvrir Actions (lancer **Run workflow** ou copier
  l'erreur de l'étape rouge), ou lancer `release.ps1` sur son PC s'il est relié à la session.
- Le workflow et `release.ps1 -Local` font les mêmes étapes : toute modification de l'un
  (options de `dotnet publish`, fichiers du zip, noms des fichiers) se reporte dans l'autre.
