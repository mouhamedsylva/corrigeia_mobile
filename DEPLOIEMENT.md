# Publier l'application CorrigeIA

Ce guide produit la version Android de l'application et la publie sur le Google Play Store. L'API doit déjà être en ligne : voir `siga_api/DEPLOIEMENT.md`.

## 1. Ce qu'il faut avant de commencer

| Élément | Détail |
|---|---|
| L'API en production | Une adresse HTTPS qui répond, par exemple `https://api.votre-domaine.sn/api/v1/health`. La version publiée refuse le HTTP simple. |
| Flutter 3.41 ou plus récent | Avec le SDK Android ; vérifier avec `flutter doctor`. |
| Un compte Google Play Console | Frais d'inscription unique (25 $ US au moment de la rédaction). Pour un compte personnel récent, Google exige un test fermé avec plusieurs testeurs pendant quelques jours avant la publication publique. Les conditions exactes sont affichées dans la Play Console. |
| Une page de règles de confidentialité | Une adresse web publique, obligatoire pour le Play Store : l'application traite des numéros de téléphone et des photos de copies d'élèves. |

## 2. Créer la clé de signature (une seule fois)

Le Play Store exige que chaque version soit signée avec la même clé, dite « clé d'importation ». La créer :

```bash
keytool -genkeypair -v -keystore C:/cles/corrigeia-upload.jks -storetype JKS \
  -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

`keytool` est fourni avec Java ou Android Studio. Il demande un mot de passe et un nom ; retenez le mot de passe.

Créez ensuite le fichier `android/key.properties` :

```properties
storePassword=<mot de passe>
keyPassword=<mot de passe>
keyAlias=upload
storeFile=C:/cles/corrigeia-upload.jks
```

- `android/app/build.gradle.kts` lit ce fichier automatiquement. S'il est absent, en développement, la clé de debug est utilisée.
- `key.properties` et les fichiers `.jks` sont exclus de Git par `android/.gitignore`. **Ne les partagez jamais.**
- **Sauvegardez la clé et son mot de passe** hors de l'ordinateur, par exemple dans un gestionnaire de mots de passe. Avec la signature d'applications Google Play, activée par défaut, une clé d'importation perdue peut être remplacée en contactant Google, mais c'est une démarche longue.

## 3. Préparer une version

1. **Augmenter le numéro de version** dans `pubspec.yaml`, ligne `version: 0.1.0+1` :
   - `0.1.0` est la version que voient les enseignants ;
   - `+1` est le numéro interne. Il doit **augmenter à chaque envoi** sur le Play Store (`+2`, `+3`…), sinon l'envoi est refusé.
2. **Vérifier :**
   ```bash
   flutter analyze
   flutter test
   ```
3. **Construire** avec l'adresse de l'API de production :
   ```bash
   flutter build appbundle --dart-define=API_URL=https://api.votre-domaine.sn
   ```
   Le fichier produit est `build/app/outputs/bundle/release/app-release.aab`, d'environ 50 Mo. Le Play Store envoie ensuite à chaque téléphone une version plus légère, adaptée à son modèle. La première construction prend environ 10 minutes.

L'adresse de l'API est **inscrite dans l'application** au moment de la construction. Changer de domaine plus tard demande donc une nouvelle version.

## 4. Publier sur le Play Store

Dans la Play Console :

1. **Créer l'application.** Nom « CorrigeIA », langue par défaut français, type application, gratuite.
2. **Fiche du Store.** Une description courte et une longue, l'icône 512×512, une image de présentation 1024×500 et au moins deux captures d'écran de téléphone. Les images de `test/pictures`, produites par `flutter test test/screens_test.dart --update-goldens --dart-define=PICTURES=true`, peuvent servir de base.
3. **Contenu de l'application.** Ces formulaires sont obligatoires :
   - **Règles de confidentialité :** l'adresse de la page.
   - **Sécurité des données :** déclarer
     - le numéro de téléphone ou l'e-mail (connexion) ;
     - les photos (copies d'élèves) ;
     - leur envoi chiffré (HTTPS) ;
     - leur traitement par un prestataire (Anthropic, pour la correction) ;
     - la possibilité de demander la suppression.
   - **Public cible :** des adultes (enseignants). L'application ne s'adresse pas aux enfants.
   - **Classification du contenu :** remplir le questionnaire.
4. **Tests internes d'abord.** Dans *Tester → Tests internes*, envoyez le `.aab` et ajoutez les adresses Gmail de quelques enseignants testeurs. Ils installent l'application depuis un lien du Play Store, en quelques minutes, sans examen de Google.
5. **Test fermé, puis production.** Passez au test fermé si votre compte l'exige, puis à *Production*. Google examine la première version, en général sous quelques jours.

## 5. Vérifier après installation

Sur un vrai téléphone, de préférence un Android d'entrée de gamme :

- [ ] Le code de connexion arrive (SMS, WhatsApp ou e-mail) et la connexion réussit.
- [ ] La création d'une classe et l'import des élèves fonctionnent.
- [ ] La photo de l'épreuve donne un barème proposé.
- [ ] La photo d'une copie donne une copie corrigée, « à vérifier ».
- [ ] Les photos s'affichent : sinon, revoir `S3_PUBLIC_ENDPOINT` côté API.
- [ ] En mode avion, les copies photographiées restent en attente, puis partent au retour du réseau.

## 6. Distribuer sans le Play Store (facultatif)

Pour un essai avec quelques enseignants, sans compte Play Console :

```bash
flutter build apk --split-per-abi --dart-define=API_URL=https://api.votre-domaine.sn
```

- La commande produit un fichier par type de processeur dans `build/app/outputs/flutter-apk/`. `app-arm64-v8a-release.apk` convient à presque tous les téléphones récents.
- Le fichier s'envoie par WhatsApp ou par e-mail. L'enseignant doit autoriser l'installation d'applications inconnues.
- Les mises à jour ne sont pas automatiques : à réserver aux essais.

## 7. Publier une mise à jour

1. Augmenter le numéro interne dans `pubspec.yaml` (`+2`, `+3`…).
2. `flutter analyze` et `flutter test`.
3. `flutter build appbundle --dart-define=API_URL=https://api.votre-domaine.sn`.
4. Play Console : créer une version dans la piste voulue (tests internes, puis production) et envoyer le `.aab`.

Si une mise à jour de l'API change ses réponses, déployez l'API d'abord. Assurez-vous que les anciennes versions de l'application continuent de fonctionner : les enseignants ne mettent pas tous à jour le même jour.

## 8. iPhone

La version iOS n'est pas encore préparée ni testée. Il faudra :
- un Mac avec Xcode ;
- un compte Apple Developer, payant chaque année ;
- les textes d'autorisation de la caméra dans `ios/Runner/Info.plist` ;
- un passage par TestFlight.

Au Sénégal, la grande majorité des enseignants sont sur Android : commencez par là.
