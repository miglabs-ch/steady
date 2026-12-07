# Steady — spécifications par écran

Version 1.1 · 07.12.2026. Décisions validées appliquées. À lire avec `TOKENS.md`. Maquettes dans `maquettes/` (nom de fichier indiqué dans chaque section).

> Copie versionnée du dossier de design. Les maquettes PNG citées ne sont pas versionnées pour l’instant.
> En cas d’écart, le catalogue `Resources/Localizable.xcstrings` fait foi pour les textes (tutoiement).

Cibles : iOS 17, iPadOS 17 et watchOS 10 (Swift Charts, `sensoryFeedback`, `contentTransition(.numericText)`).

## 0. Règles communes

**Langues.** Tous les textes passent par un String Catalog (`Localizable.xcstrings`), FR (langue de développement) et EN. Les tableaux ci-dessous donnent FR / EN. L’app tutoie la personne (tu, ton, ta, tes). En français : espace insécable U+00A0 avant `: ; ! ?`, apostrophe typographique `’`, guillemets « ». Jamais de chaîne construite par concaténation : utiliser des chaînes avec arguments (`"%lld pts"`) et la gestion des pluriels du catalogue.

**Formats.** Toujours via les `FormatStyle` et la locale de l’appareil, jamais en dur :
- dates : `date.formatted(.dateTime.day(.twoDigits).month(.twoDigits).year())` donne `07.12.2026` en fr-CH ; jour en toutes lettres : `.weekday(.wide)` (« Lundi » ; majuscule initiale en début de ligne) ;
- heure : `.dateTime.hour(.twoDigits(amPM: .omitted)).minute()` donne `08:15` (24 h en fr-CH) ;
- nombres : `6840.formatted()` donne `6 840` (séparateur fr-CH, espace fine insécable) ;
- durée de sommeil : `Duration.seconds(23040).formatted(.units(allowed: [.hours, .minutes], width: .narrow))` donne `6 h 24` / `6h 24m`.
Les maquettes sont en fr-CH.

**Données d’exemple.** En mode démo, chaque écran qui affiche des données porte la chip « Données d’exemple » / “Sample data” (`sparkles`, `.steadyCaption`, fond `raised`, texte `textSecondary`). Données fictives générées localement, déterministes (même graine → mêmes valeurs), datées autour de la date du jour.

**Sources.** Lecture seule dans HealthKit : `HKCategoryTypeIdentifier.sleepAnalysis`, `HKQuantityTypeIdentifier.restingHeartRate`, `HKQuantityTypeIdentifier.stepCount`. Aucune écriture. Check-ins stockés localement (SwiftData), synchronisés iPhone ↔ Watch par WatchConnectivity (choix technique laissé à l’implémentation).

**Accessibilité (partout).**
- Dynamic Type jusqu’à AX5 ; à partir de `.accessibility1`, toutes les rangées horizontales passent en vertical (`ViewThatFits` ou `dynamicTypeSize.isAccessibilitySize`).
- VoiceOver : une carte = un élément (`.accessibilityElement(children: .combine)` ou `.ignore` + libellé explicite). Les icônes décoratives ont `.accessibilityHidden(true)`.
- Ordre de lecture = ordre visuel. Titres marqués `.accessibilityAddTraits(.isHeader)`.
- Cibles ≥ 44 × 44 pt. Contrastes AA : voir `TOKENS.md` § 4.
- Reduce Motion, Reduce Transparency (barre d’onglets opaque `surface`) et Increase Contrast (séparateurs `textTertiary`) respectés.
- Safe areas : contenu dans la safe area, fonds (`bg`) en `ignoresSafeArea()`. Bouton bas d’onboarding au-dessus de l’indicateur d’accueil (`safeAreaInset(edge: .bottom)`).

**Navigation.**
- iPhone, et iPad en largeur compacte (Slide Over, Split View 1/3 et 1/2) : `TabView` à 3 onglets.
- iPad en largeur normale : `NavigationSplitView` (barre latérale + détail). Bascule sur `@Environment(\.horizontalSizeClass)`.

| Onglet | FR | EN | SF Symbol |
|---|---|---|---|
| 1 | Aujourd’hui | Today | `sun.max` |
| 2 | Tendances | Trends | `chart.xyaxis.line` |
| 3 | Réglages | Settings | `gearshape` |

## 1. Calcul du score (affiché à l’utilisateur)

Les pondérations ci-dessous sont **validées le 07.12.2026**. Ce n’est pas une méthode médicale ni scientifique. Le texte affiché ne fait aucune promesse de santé.

| Facteur | Points max | Règle |
|---|---|---|
| Sommeil | 40 | `40 × min(durée de la nuit ÷ objectif, 1)`. Objectif 8 h par défaut (réglable de 6 à 10 h). |
| FC au repos | 30 | 30 si la FC au repos du jour est inférieure ou égale à ta moyenne sur 14 jours ; −3 points par bpm au-dessus ; minimum 0. Facteur absent tant qu’il n’y a pas 3 jours de données. |
| Pas | 30 | `30 × min(pas d’hier ÷ objectif, 1)`. Objectif 8 000 par défaut (réglable). |

- Chaque facteur est arrondi à l’entier ; score = somme (0–100).
- Facteur manquant : **score partiel** = points des facteurs disponibles ÷ leur maximum × 100, arrondi, marqué clairement « partiel » (libellé sous le nombre, titre « Score partiel » et phrase d’explication).
- Libellé du score, toujours affiché avec le nombre (sans portée médicale) : 0–39 « Journée calme » / “Easy day” ; 40–69 « Journée régulière » / “Steady day” ; 70–100 « Journée en forme » / “Strong day”.
- Le check-in (énergie, humeur) **n’entre pas** dans le score.

Exemples cohérents utilisés dans les maquettes : 6 h 24 → 32 ; 62 bpm pour une moyenne de 60 → 24 ; 6 840 pas → 26 ; total 82. Partiel sans sommeil : (24 + 26) ÷ 60 × 100 = 83.

**Feuille « Calcul du score »** (ouverte par `info.circle` dans Aujourd’hui, le lien « Calcul du score » et Réglages › À propos). `NavigationStack` dans une `.sheet`, `.presentationDetents([.medium, .large])`.

| FR | EN |
|---|---|
| Calcul du score | How the score works |
| Ton score va de 0 à 100. Il additionne trois facteurs lus dans Santé. | Your score goes from 0 to 100. It adds up three factors read from Health. |
| Sommeil — jusqu’à 40 points, selon ton objectif de nuit. | Sleep — up to 40 points, based on your nightly goal. |
| FC au repos — jusqu’à 30 points, comparée à ta propre moyenne sur 14 jours. | Resting heart rate — up to 30 points, compared with your own 14-day average. |
| Pas — jusqu’à 30 points, ceux d’hier selon ton objectif. | Steps — up to 30 points, yesterday’s steps against your goal. |
| Le check-in énergie et humeur n’entre pas dans le score. | The energy and mood check-in isn’t part of the score. |
| Steady n’est pas un dispositif médical. Le score est indicatif et ne remplace pas l’avis d’un professionnel de santé. | Steady isn’t a medical device. The score is for information only and doesn’t replace advice from a health professional. |

## 2. Onboarding (3 pages) — `iphone-01/02/03-onboarding-*.png`, clair : `iphone-18-onboarding-1-clair.png`

**Structure.** `OnboardingView` : `TabView(selection:)` + `.tabViewStyle(.page(indexDisplayMode: .never))` ; indicateur de page maison (3 capsules, active 22 × 8 pt `accent`, inactives 8 × 8 `ringTrack`) ; barre haute : wordmark à gauche, « Passer » à droite (pages 1–2, saute à la page 3, jamais au-delà : la page 3 est obligatoire). Bouton principal dans `safeAreaInset(edge: .bottom)`, marge 20 pt, 44 pt au-dessus du bas. Affiché une fois (`@AppStorage("onboardingDone")`). iPad : contenu centré, largeur max 520 pt.

**Page 1 — promesse.** Anneau d’exemple 230 pt (segments 36/27/25, nombre « 88 », légende « exemple ») qui s’anime à l’apparition ; titre `.steadyScreenTitle` centré ; texte `.steadyBody` `textSecondary`.
**Page 2 — fonctionnement et avertissement.** 4 rangées (pastille d’icône 44 pt + titre `.steadyHeadline` + description `.steadyLabel`), puis carte d’avertissement (`exclamationmark.triangle` `warning`, fond `warning` 12 %). Le bouton « J’ai compris » vaut lecture de l’avertissement.
**Page 3 — source.** Deux cartes sélectionnables (une seule active : contour 2 pt `accent` + `checkmark.circle.fill` ; inactive : `circle` `textTertiary`). Le bouton change de libellé selon le choix. Santé choisi → demande d’autorisation HealthKit (`requestAuthorization`) puis Aujourd’hui ; refus → état § 7.1. Démo choisi → Aujourd’hui avec données d’exemple.

| Élément | FR | EN |
|---|---|---|
| Passer | Passer | Skip |
| P1 titre | Ta forme du jour, en un chiffre | Your daily form, in one number |
| P1 texte | Chaque matin, Steady résume ta nuit, ta FC au repos et tes pas en un score de 0 à 100. | Every morning, Steady sums up your night, resting heart rate and steps in a score from 0 to 100. |
| P1 légende anneau | exemple | sample |
| P1 bouton | Continuer | Continue |
| P2 titre | Comment ça marche | How it works |
| P2 sommeil | Sommeil — Durée de la nuit, par rapport à ton objectif. | Sleep — How long you slept, against your goal. |
| P2 FC | FC au repos — Comparée à ta propre moyenne. | Resting heart rate — Compared with your own average. |
| P2 pas | Pas — Ceux d’hier, par rapport à ton objectif. | Steps — Yesterday’s, against your goal. |
| P2 check-in | Check-in — Énergie et humeur, en 10 secondes. Hors score. | Check-in — Energy and mood in 10 seconds. Not part of the score. |
| P2 avertissement titre | Steady n’est pas un dispositif médical | Steady isn’t a medical device |
| P2 avertissement texte | Le score est indicatif. Il ne pose aucun diagnostic et ne remplace pas l’avis d’un professionnel de santé. | The score is for information only. It doesn’t diagnose anything and doesn’t replace advice from a health professional. |
| P2 bouton | J’ai compris | Got it |
| P3 titre | D’où viennent les données ? | Where does the data come from? |
| P3 sous-titre | Tu pourras changer à tout moment dans Réglages. | You can change this anytime in Settings. |
| P3 Santé | Apple Santé — Lecture seule : sommeil, FC au repos et pas. Les données restent sur tes appareils. | Apple Health — Read-only: sleep, resting heart rate and steps. Your data stays on your devices. |
| P3 démo | Mode démo — Des données fictives, sans autorisation. Idéal pour découvrir. | Demo mode — Made-up data, no permission needed. Great for a first look. |
| P3 bouton | Continuer avec Santé / Continuer en mode démo | Continue with Health / Continue in demo mode |

**SF Symbols.** `moon.zzz.fill`, `heart.fill`, `figure.walk`, `face.smiling`, `exclamationmark.triangle.fill`, `heart.text.square.fill` (carte Santé), `sparkles` (démo), `checkmark.circle.fill`, `circle`.
**VoiceOver.** Anneau d’exemple : `accessibilityLabel("Exemple de score")`, valeur « 88 sur 100 ». Cartes de choix : un bouton chacune, trait `.isSelected` sur l’active, indice « Touche deux fois pour choisir cette source. » / “Double-tap to choose this source.” Indicateur de page : `accessibilityValue("Page 2 sur 3")`. Passer : indice « Va au choix de la source. »

## 3. Aujourd’hui — `iphone-04-aujourdhui.png`, clair : `iphone-12-aujourdhui-clair.png`

**Structure.**
```
NavigationStack
 └ ScrollView
    ├ en-tête : Text(date) .steadyLabel textSecondary + DemoChip   (dans la zone du grand titre, .toolbar(.principal) ou au-dessus)
    ├ ScoreHeroCard            (HStack : SteadyRing 150 pt | VStack textes + légende)
    ├ CheckInButton / CheckInSummaryCard
    ├ SectionHeader « Facteurs » + bouton « Calcul du score »
    └ FactorCard × 3            (Sommeil, FC au repos, Pas)
 .navigationTitle("Aujourd’hui")   .toolbar { info.circle → feuille Calcul du score }
 .refreshable { relire HealthKit }
```
- **ScoreHeroCard** : surligne « SCORE DE FORME » `.steadyOverline` ; libellé de bande `.steadyCardTitle` ; comparaison `.steadyLabel` ; légende 3 points couleur + nom (`.footnote`). Toucher la carte → Tendances (jour sélectionné = aujourd’hui).
- **Bouton check-in** (52 pt, `accent`, `square.and.pencil`) tant qu’il n’y a pas de check-in du jour. Après : carte résumé (`checkmark.circle.fill` accent, heure, énergie et humeur, bouton « Modifier »).
- **FactorCard** : pastille 40 pt (couleur 18 %), libellé `.steadyLabel`, valeur `.steadyValue`, contribution « +32 » `.steadyPoints` couleur métrique, « sur 40 pts » `.steadyCaption` ; barre de progression 6 pt (`ringTrack` + couleur, `points ÷ max`) ; phrase d’une ligne `.steadyLabel` `textSecondary` (`lineLimit(2)` en Large, illimité en AX). Toucher → Tendances filtré sur la métrique.
- Les pas sont ceux **d’hier** (journée complète) ; le libellé le dit.
- AX : la carte héros passe en VStack (anneau centré, 150 pt × facteur `@ScaledMetric` plafonné à 1,3) ; valeur et points des cartes s’empilent.

| Élément | FR | EN |
|---|---|---|
| Titre | Aujourd’hui | Today |
| Surligne | Score de forme | Form score |
| Sous le nombre | sur 100 | out of 100 |
| Comparaison (+) | +%lld par rapport à ta moyenne sur 7 jours (%lld) | +%lld vs your 7-day average (%lld) |
| Comparaison (−) | −%lld par rapport à ta moyenne sur 7 jours (%lld) | −%lld vs your 7-day average (%lld) |
| Comparaison (=) | Comme ta moyenne sur 7 jours | Same as your 7-day average |
| Bouton | Faire mon check-in | Do my check-in |
| Check-in fait | Check-in fait à %@ | Checked in at %@ |
| Modifier | Modifier | Edit |
| Section | Facteurs | Factors |
| Lien | Calcul du score | How it works |
| Sommeil | Sommeil · « 80 % de ton objectif de 8 h. » | Sleep · “80% of your 8 h goal.” |
| FC | FC au repos · « Ta moyenne sur 14 jours : 60 bpm. » | Resting heart rate · “Your 14-day average: 60 bpm.” |
| Pas | Pas (hier) · « 86 % de ton objectif de 8 000 pas. » | Steps (yesterday) · “86% of your 8,000-step goal.” |
| Unité points | sur %lld pts | of %lld pts |

**VoiceOver.**
| Élément | Libellé | Valeur | Indice |
|---|---|---|---|
| Carte héros (un seul élément) | Score de forme / Form score | « 82 sur 100, journée en forme. Sommeil 32 points, FC au repos 24, pas 26. 7 de plus que ta moyenne sur 7 jours. » | « Touche deux fois pour ouvrir Tendances. » |
| Bouton check-in | Faire mon check-in | — | « Ouvre le check-in énergie et humeur. » |
| Carte Sommeil | Sommeil | « 6 heures 24 minutes. 32 points sur 40. 80 % de ton objectif de 8 heures. » | « Touche deux fois pour voir l’historique. » |
| Bouton info | Calcul du score | — | — |
| Chip démo | Données d’exemple | — | — (trait `.isStaticText`) |
Le repère « moyenne » de l’anneau n’est pas un élément séparé : il est dans la valeur de la carte héros. Rotor : `accessibilityRotor("Facteurs")` sur les 3 cartes.

**Comportement.** Lecture HealthKit à l’ouverture et au retour au premier plan ; le score du jour se fige après la première nuit lue (heure de réveil). Animation d’entrée : `TOKENS.md` § 8. Pull-to-refresh relit les données.

## 4. Check-in (feuille modale) — `iphone-05-checkin.png`, clair : `iphone-19-checkin-clair.png`

**Structure.** `.sheet` avec `NavigationStack` ; `.presentationDetents([.large])` sur iPhone (le clavier de la note a besoin de place), `.presentationSizing(.form)` sur iPad. Barre : « Annuler » (`.cancellationAction`), titre « Check-in », « Enregistrer » (`.confirmationAction`, actif dès qu’énergie **et** humeur sont choisies). Sous-titre : date et heure.
- **Échelle 1–5** (`RatingScale`) ×2 : titre (`bolt.fill` / `face.smiling` + nom), mot de la valeur choisie à droite en couleur métrique ; 5 pastilles égales 56 pt de haut, `Radius.pill`, inactives `raised` + chiffre `textPrimary`, active couleur métrique + chiffre `onMetric` ; mots des extrémités en `.caption` `textTertiary`. En AX : liste verticale de 5 lignes (chiffre + mot).
- **Note** : `TextField(axis: .vertical)`, 3 à 6 lignes, 140 caractères max, compteur « 40 / 140 ». Scribble (Apple Pencil) fonctionne nativement sur iPad.
- Mention en bas : le check-in n’entre pas dans le score.
- Fermeture avec changements non enregistrés : `.interactiveDismissDisabled(hasChanges)` + `confirmationDialog` « Abandonner ce check-in ? ».
- Un seul check-in par jour : en rouvrir un le modifie.

| Élément | FR | EN |
|---|---|---|
| Titre | Check-in | Check-in |
| Annuler / Enregistrer | Annuler / Enregistrer | Cancel / Save |
| Énergie | Énergie | Energy |
| Mots énergie 1–5 | Très basse · Basse · Moyenne · Bonne · Très bonne | Very low · Low · Okay · Good · Very good |
| Humeur | Humeur | Mood |
| Mots humeur 1–5 | Très mauvaise · Mauvaise · Neutre · Bonne · Très bonne | Very bad · Bad · Neutral · Good · Very good |
| Note | Note | Note |
| Facultatif | Facultatif | Optional |
| Placeholder | Un mot sur ta journée… | A word about your day… |
| Mention | Le check-in n’entre pas dans le score. Il s’affiche à côté, dans Tendances. | The check-in isn’t part of the score. It shows up next to it in Trends. |
| Abandon | Abandonner ce check-in ? · Abandonner · Continuer | Discard this check-in? · Discard · Keep editing |

**VoiceOver.** Chaque échelle = **un** élément réglable : `.accessibilityElement(children: .ignore)`, libellé « Énergie », valeur « 4 sur 5, bonne » (ou « Non choisie »), `.accessibilityAdjustableAction` (balayer haut/bas), indice « Balaye vers le haut ou le bas pour changer. ». Note : libellé « Note, facultatif », valeur = texte, indice « 140 caractères maximum. ».
**Clavier iPad.** ⌘↩ Enregistrer, Échap Annuler, 1–5 règle l’échelle qui a le focus, Tab passe de l’une à l’autre.
**Retour.** `.sensoryFeedback(.selection)` à chaque choix, `.success` à l’enregistrement.

## 5. Tendances — `iphone-06-tendances.png`, clair : `iphone-20-tendances-clair.png`

**Structure.**
```
NavigationStack › ScrollView
 ├ Picker période (.segmented) : 7 jours | 30 jours
 ├ ScrollView(.horizontal) de chips métriques : Score · Sommeil · FC repos · Pas · Énergie · Humeur  (une seule active, fond accent)
 ├ ChartCard : moyenne de la période (droite) + Chart
 └ DayDetailCard : jour choisi
```
- **Chart (Swift Charts)** : `BarMark(x: .value("Jour", date, unit: .day), y: .value(metric, v))` ; barre choisie = couleur de la métrique (Score → `accent`), autres `chartMuted` ; `RuleMark(y: moyenne)` pointillé `textTertiary` 1,5 pt avec annotation « moy. 75 » ; axe Y masqué (valeur affichée au-dessus de la barre choisie) ; axe X : initiales du jour (7 j) ou une date par semaine (30 j). Sélection : `.chartXSelection(value:)` (toucher, glisser, pointeur). Échelle Y : 0–100 pour Score, 0–max des données +10 % sinon ; Énergie/Humeur 1–5 en `PointMark` + `LineMark`.
- Jours sans donnée : pas de barre, petit trait `ringTrack` au niveau 0 et « — » dans le détail.
- **DayDetailCard** : jour en toutes lettres + date (`.steadyHeadline`), score à droite ; 3 lignes facteur (icône, nom, valeur, points) ; filet ; énergie et humeur du check-in, ou « Pas de check-in ce jour-là ».
- Par défaut : aujourd’hui choisi. iPhone paysage/AX : graphique pleine largeur, détail dessous.

| Élément | FR | EN |
|---|---|---|
| Titre | Tendances | Trends |
| Période | 7 jours · 30 jours | 7 days · 30 days |
| Chips | Score · Sommeil · FC repos · Pas · Énergie · Humeur | Score · Sleep · Resting HR · Steps · Energy · Mood |
| Moyenne | Moyenne · moy. %lld | Average · avg %lld |
| Sans check-in | Pas de check-in ce jour-là | No check-in that day |
| Sans données | Pas de données ce jour-là | No data that day |

**VoiceOver.** Graphique : `.accessibilityChartDescriptor(...)` (titre « Score sur 7 jours », axe X dates, axe Y valeurs) ; chaque barre : libellé « Vendredi 04.12.2026 », valeur « 80 ». Picker et chips : boutons standard, trait `.isSelected`. Carte détail : un élément combiné.
**Clavier / pointeur iPad.** ←/→ change de jour, ⌘[ / ⌘] change de période ; survol du graphique = sélection (`.onContinuousHover`) + `.hoverEffect(.highlight)` sur les chips.

## 6. Réglages — `iphone-07-reglages.png`, clair : `iphone-21-reglages-clair.png`, confirmation : `iphone-08-reglages-confirmation.png`

**Structure.** `NavigationStack › Form` (style `insetGrouped` système), icônes de ligne 30 × 30 pt fond plein (style Réglages iOS).

| Section | Ligne | Contrôle | FR | EN |
|---|---|---|---|---|
| Source des données | Source | `Picker` (navigation) : Apple Santé / Mode démo | Source · Apple Santé · Mode démo | Source · Apple Health · Demo mode |
| | Données d’exemple (démo seulement) | `Picker` 14 / 30 / 90 jours | Données d’exemple · %lld jours | Sample data · %lld days |
| | Pied | — | En mode démo, rien n’est lu dans Santé. / Steady lit Santé en lecture seule. | In demo mode, nothing is read from Health. / Steady reads Health read-only. |
| Objectifs | Sommeil | `Stepper` 6–10 h, pas de 30 min | Sommeil · 8 h | Sleep · 8 h |
| | Pas par jour | `Stepper` 2 000–20 000, pas de 500 | Pas par jour · 8 000 | Steps per day · 8,000 |
| Apparence (livré en v1) | Thème | `Picker` Système / Sombre / Clair (défaut : Système). L’identité a été conçue d’abord pour le sombre. | Thème | Theme |
| Données | Tout supprimer | `Button(role: .destructive)` | Tout supprimer | Delete everything |
| | Pied | — | Supprime les check-ins et les réglages de Steady. Tes données Santé ne sont pas touchées. | Deletes Steady’s check-ins and settings. Your Health data isn’t touched. |
| À propos | Calcul du score | lien → feuille § 1 | Calcul du score | How the score works |
| | Avertissement | lien → texte « pas un dispositif médical » | Avertissement | Disclaimer |
| | Confidentialité | lien → texte : aucune donnée envoyée, aucun compte, aucun suivi | Confidentialité | Privacy |
| | Version | texte | Version 1.0 (1) | Version 1.0 (1) |


**Lien « Code source ».** Masqué tant que le dépôt n’est pas public. Une seule condition, compilée :

```swift
enum SteadyFlags {
    /// Passe à `true` uniquement quand le dépôt GitHub est public.
    static let showsSourceCodeLink = false
}
```

Dans la section À propos : `if SteadyFlags.showsSourceCodeLink { NavigationLink(...) }`. La maquette Réglages ne l’affiche pas. Quand le lien sera réactivé, l’URL du dépôt, le libellé FR « Code source » / EN “Source code” et le symbole `chevron.left.forwardslash.chevron.right` s’ajoutent sous Confidentialité, sans autre changement de mise en page.

**Tout supprimer.** `.confirmationDialog(titleVisibility: .visible)` (feuille d’action sur iPhone, popover sur iPad) :
| FR | EN |
|---|---|
| Tout supprimer ? | Delete everything? |
| Les check-ins et les réglages de Steady seront effacés de cet iPhone et de l’Apple Watch. Action irréversible. | Steady’s check-ins and settings will be erased from this iPhone and your Apple Watch. This can’t be undone. |
| Tout supprimer (destructif) · Annuler | Delete everything (destructive) · Cancel |
Après : retour à l’onboarding page 1, `.sensoryFeedback(.success)`. L’autorisation Santé ne peut pas être retirée par l’app : le texte du pied le dit (« Pour retirer l’accès à Santé : Réglages › Santé › Accès aux données et appareils »).
**SF Symbols.** `heart.text.square.fill`, `sparkles`, `moon.zzz.fill`, `figure.walk`, `circle.lefthalf.filled`, `trash`, `circle.dashed`, `exclamationmark.triangle`, `hand.raised` (confidentialité), `info.circle`. (`chevron.left.forwardslash.chevron.right` seulement si `SteadyFlags.showsSourceCodeLink` est vrai.)
**VoiceOver.** Lignes standard de `Form` (libellé + valeur). Tout supprimer : indice « Demande une confirmation. ».

## 7. États spéciaux

### 7.1 Accès à Santé refusé — `iphone-09-etat-acces-refuse.png`
HealthKit ne dit pas si la lecture est refusée : on considère l’accès refusé si, après autorisation demandée, aucune des 3 requêtes ne renvoie d’échantillon sur 14 jours **et** que l’app n’est pas en mode démo. `ContentUnavailableView` personnalisé dans l’onglet Aujourd’hui (et Tendances) : pastille 84 pt `heart.slash` `metricHeart` 16 %, titre `.steadyStateTitle`, texte `.steadyBody` centré, chemin Réglages `.footnote` `textTertiary`, bouton principal, bouton secondaire `.borderless` accent.
| FR | EN |
|---|---|
| Accès à Santé refusé | No access to Health |
| Steady ne peut pas lire ton sommeil, ta FC au repos ni tes pas. Tu peux autoriser l’accès dans Réglages. | Steady can’t read your sleep, resting heart rate or steps. You can allow access in Settings. |
| Réglages › Santé › Accès aux données et appareils › Steady | Settings › Health › Data Access & Devices › Steady |
| Ouvrir Réglages | Open Settings |
| Essayer le mode démo | Try demo mode |
« Ouvrir Réglages » ouvre `UIApplication.openSettingsURLString`. VoiceOver : le titre est un en-tête ; le chemin est lu comme texte.

### 7.2 Données manquantes — `iphone-10-etat-donnees-manquantes.png`
Un facteur sans donnée (ici le sommeil de la nuit) : carte en contour pointillé 1,5 pt `separator`, fond transparent, icône `textTertiary`, phrase datée, lien « Que faire ? » (feuille d’aide). Le score devient **partiel** (§ 1) et c’est visible en trois endroits : le mot « partiel » sous le nombre, le titre « Score partiel », et la phrase « Calculé sur 2 facteurs sur 3. Le sommeil manque. ». L’anneau n’affiche que les facteurs disponibles, rééchelonnés sur 100 ; la légende ne liste que les facteurs présents.
| FR | EN |
|---|---|
| Score partiel | Partial score |
| Calculé sur 2 facteurs sur 3. Le sommeil manque. | Based on 2 of 3 factors. Sleep is missing. |
| Aucune donnée pour la nuit du 06.12 au 07.12.2026 | No data for the night of 06.12 to 07.12.2026 |
| Que faire ? | What can I do? |
| Aide : Porte ton Apple Watch la nuit avec le suivi du sommeil activé, ou ajoute la nuit à la main dans Santé. | Help: Wear your Apple Watch at night with Sleep tracking on, or add the night manually in Health. |
VoiceOver : carte « Sommeil, aucune donnée pour la nuit du 6 au 7 décembre 2026 », indice « Touche deux fois pour savoir quoi faire. ». Valeur héros : « 83 sur 100, score partiel. Calculé sur 2 facteurs sur 3. Le sommeil manque. FC au repos 24 points, pas 26. ».
Si les 3 facteurs manquent : anneau vide « — » et texte « Pas encore de données aujourd’hui » / “No data yet today”.

### 7.3 Premier jour — `iphone-11-etat-premier-jour.png`
Avant la première nuit : anneau vide (`ringTrack`) avec `hourglass` au centre ; surligne « Premier jour » ; carte **Calibrage** (7 segments, 1 rempli `accent`) ; carte « Pas aujourd’hui (jusqu’ici) » ; le check-in est déjà possible. Pendant les 7 premiers jours, la carte Calibrage reste sous les facteurs (« 3 / 7 jours »), puis disparaît.
| FR | EN |
|---|---|
| Premier jour | Day one |
| Ton score arrive demain matin | Your score arrives tomorrow morning |
| Il faut une nuit de sommeil enregistrée. | It needs one recorded night of sleep. |
| Faire mon premier check-in | Do my first check-in |
| Calibrage · %lld / 7 jours | Calibrating · %lld / 7 days |
| Steady apprend tes moyennes personnelles. Le score se précise pendant la première semaine. | Steady is learning your personal averages. The score gets more precise during the first week. |
| Pas aujourd’hui (jusqu’ici) | Steps today (so far) |
VoiceOver : carte Calibrage = un élément, valeur « 1 jour sur 7 » (`ProgressView` sémantique).

## 8. iPad — Aujourd’hui + Tendances en colonnes — `ipad-13-aujourdhui-tendances.png`, clair : `ipad-22-aujourdhui-tendances-clair.png`

**Structure (largeur normale).**
```
NavigationSplitView(columnVisibility: .doubleColumn)
 ├ sidebar (List, .listStyle(.sidebar), largeur 280–320) : wordmark, Aujourd’hui ⌘1, Tendances ⌘2, Réglages ⌘,  ; pied « Steady n’est pas un dispositif médical. »
 └ detail
     • « Aujourd’hui » choisi et largeur de détail ≥ 760 pt : HStack(spacing: 20) { TodayColumn ; TrendsColumn }  (deux colonnes égales, max 520 chacune)
     • largeur de détail < 760 pt : TodayColumn seule, Tendances reste dans la barre latérale
     • « Tendances » choisi : Tendances pleine largeur (30 jours par défaut)
 .toolbar : DemoChip + bouton « Check-in » (accent, 40 pt, ⌘N)
```
- Anneau iPad 196 pt / trait 20 ; score `scoreHeroPad`. La sélection d’un jour dans la colonne Tendances ne change pas la colonne Aujourd’hui.
- **Multitâche** : Slide Over et Split View 1/3 ou 1/2 donnent une largeur compacte → `TabView` comme sur iPhone. Stage Manager : fenêtre redimensionnable, même règle par largeur. Plusieurs fenêtres autorisées (scène unique suffisante en v1).
- **Clavier** (`.keyboardShortcut`, visibles dans le menu ⌘ maintenu) : ⌘1 Aujourd’hui · ⌘2 Tendances · ⌘, Réglages · ⌘N Nouveau check-in · ⌘R Actualiser · ←/→ jour précédent/suivant (graphique au focus) · ⌘[ / ⌘] période.
- **Pointeur** : `.hoverEffect(.highlight)` sur cartes de facteurs (fond `raised`, montré sur la carte Sommeil), lignes de barre latérale, chips ; survol du graphique = sélection du jour.
- **Apple Pencil** : rien de spécifique ; Scribble dans la note du check-in.
- Barre latérale : sélection fond `accent` 16 % + texte `accent` (contraste ≥ 9:1 en sombre, ≥ 5:1 en clair).

| Élément | FR | EN |
|---|---|---|
| Commandes du menu | Aujourd’hui · Tendances · Réglages · Nouveau check-in · Actualiser · Jour précédent · Jour suivant | Today · Trends · Settings · New check-in · Refresh · Previous day · Next day |
| Bouton barre d’outils | Check-in | Check-in |

## 9. Apple Watch

Toujours sombre, fond `#000000`. Marges 10 pt. Pas de note sur la montre. Texte minimal, gros nombres. Mêmes chaînes que l’iPhone.

### W1 — Aujourd’hui — `watch-14-aujourdhui.png`
```
NavigationStack › ScrollView (Digital Crown fait défiler)
 ├ .navigationTitle("Aujourd’hui")  (titre en accent)
 ├ SteadyRing 104 pt / trait 11, nombre scoreWatch au centre (sans « sur 100 »)
 ├ HStack de 3 pastilles (icône + « +32 » couleur métrique, .steadyPoints, fond #1A1D22, rayon 12, 36 pt de haut)
 └ Button « Check-in » (capsule accent, 44 pt) → W2 ; remplacé par « Énergie 4 · Humeur 3 » si déjà fait
```
États : premier jour → anneau vide + « Demain matin » / “Tomorrow morning” ; Santé refusée → « Ouvre Steady sur l’iPhone » / “Open Steady on iPhone” ; partiel → « partiel » sous le nombre.
VoiceOver : anneau « Score de forme, 82 sur 100 » ; pastilles groupées « Sommeil 32 points, FC au repos 24, pas 26 ». AX : les 3 pastilles s’empilent.

### W2 — Check-in avec la Digital Crown — `watch-15-checkin.png`
Deux étapes (Énergie puis Humeur) dans un `NavigationStack`. Titre en couleur métrique + « 1 sur 2 ». Grand chiffre `checkinWatch` avec icône, mot de la valeur, 5 points de progression. `.focusable()` + `.digitalCrownRotation($value, from: 1, through: 5, by: 1, sensitivity: .low, isContinuous: false, isHapticFeedbackEnabled: true)` ; indicateur de Crown système (barre en couleur métrique à droite). Toucher les points fonctionne aussi. Valeur de départ : 3. Bouton « Suivant » puis « Enregistrer » ; enregistré → coche animée 0,6 s, `.sensoryFeedback(.success)`, retour à W1.
| FR | EN |
|---|---|
| 1 sur 2 · 2 sur 2 | 1 of 2 · 2 of 2 |
| Suivant · Enregistrer · Enregistré | Next · Save · Saved |
VoiceOver : chiffre = élément réglable « Énergie, 4 sur 5, bonne », indice « Tourne la Digital Crown ou balaye vers le haut ou le bas. ».

### W3 — Complications (WidgetKit) — `watch-16-complications-couleur.png`, `watch-17-complications-teinte.png`
- **accessoryCircular** : `Gauge`-like maison = anneau segmenté (trait 5) + « 82 » `.title3` rounded heavy. Fond `AccessoryWidgetBackground()`.
- **accessoryRectangular** : ligne 1 `circle.dashed` + « STEADY » + score à droite ; ligne 2 : 3 barres de progression (une par facteur) ; ligne 3 : « Sommeil · FC · Pas » `.caption2`.
- Pas d’autre famille : pas de `accessoryInline`, ni `accessoryCorner`, ni complication de cadran supplémentaire.
- **Rendu** : `@Environment(\.widgetRenderingMode)`. `.fullColor` : couleurs métriques. `.accented` (cadran teinté) : segments, barres et « STEADY » dans un groupe `.widgetAccentable()` (prennent la teinte du cadran), nombre et libellés en blanc ; on ne compte pas sur la couleur pour distinguer les facteurs : l’ordre fixe et les libellés suffisent. `.vibrant` (écran verrouillé iOS, si réutilisé) : niveaux de gris, segments en opacités 1 / 0,7 / 0,45.
- **Données** : `TimelineProvider` ; nouvelle entrée quand le score du jour est calculé, puis rafraîchissement toutes les 2 h. Placeholder : `.redacted(reason: .placeholder)`. Pas de score : « — ».
- **VoiceOver** : circulaire « Steady, score 82 » ; rectangulaire « Steady, score 82. Sommeil 32, FC au repos 24, pas 26. ».
| FR | EN |
|---|---|
| Nom de la galerie | Score Steady | Steady score |
| Description | Ton score de forme du jour. | Your daily form score. |
| Libellés | Sommeil · FC · Pas | Sleep · HR · Steps |

## 10. Contrôle avant livraison
- Aperçus Xcode (`#Preview`) en FR et EN, sombre et clair, tailles Dynamic Type Large et AX3.
- Accessibility Inspector : aucun avertissement de contraste ni de cible < 44 pt.
- Tester Split View 1/3, 1/2, 2/3 et Slide Over sur iPad ; rotation iPhone.
- Aucune chaîne en dur hors catalogue ; aucune date ou nombre formaté à la main.
