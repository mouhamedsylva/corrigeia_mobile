# CorrigeIA, application mobile

Application Flutter des enseignants : préparer un barème, photographier les copies, vérifier les points proposés par l'IA et valider les notes. Elle parle à l'API du dossier `siga_api`.

## Lancer en développement

Il faut Flutter 3.41 ou plus récent, et l'API démarrée sur le port 3000.

```bash
flutter pub get
flutter run                                              # émulateur Android
flutter run --dart-define=API_URL=http://192.168.1.20:3000   # vrai téléphone, même Wi-Fi
```

Les photos viennent directement du stockage : dans le `.env` de l'API, `S3_PUBLIC_ENDPOINT` doit être une adresse que le téléphone peut joindre (`http://10.0.2.2:9000` pour l'émulateur, `http://192.168.1.20:9000` pour un vrai téléphone).

Avec `OTP_SMS=console` (ou `OTP_EMAIL`, `OTP_WHATSAPP`), le code de connexion s'affiche dans les journaux de l'API.

## Vérifier

```bash
flutter analyze
flutter test
# Une image de chaque écran (clair, sombre, petit téléphone, tablette) dans test/pictures
flutter test test/screens_test.dart --update-goldens --dart-define=PICTURES=true
```

Après un changement dans `lib/core/database.dart` : `dart run build_runner build`.

Si l'application signale que `sqlite3` est introuvable, lancez `flutter clean` : supprimer seulement le dossier `build/` laisse un cache incomplet.

## Publier

Clé de signature, construction et Play Store : voir [DEPLOIEMENT.md](DEPLOIEMENT.md).

## Organisation

```
lib/
  core/       thème, navigation, session, accès à l'API, base locale
  data/       modèles, lecture des données, file d'envoi des copies
  features/   un dossier par écran
  widgets/    composants partagés
```

- **Hors ligne** : les réponses de l'API sont gardées sur le téléphone. Si le réseau est lent, la dernière version connue s'affiche d'abord. Les modifications (points, barème) demandent le réseau.
- **Copies photographiées** : elles sont enregistrées sur le téléphone, puis envoyées dès que possible pendant que l'application est ouverte. Un identifiant créé par le téléphone évite les doublons. Les photos sont effacées du téléphone après l'envoi.
- **Appareil photo** : le scanner de Google redresse la page ; sans lui, l'application ouvre l'appareil photo du téléphone et un recadrage manuel. Ne déclarez pas la permission CAMERA dans le manifeste Android : ce second mode ne s'ouvrirait plus.
- **Notes** : entourées au crayon gris tant que l'IA propose, au stylo rouge une fois validées par l'enseignant (`ScoreMark`).
