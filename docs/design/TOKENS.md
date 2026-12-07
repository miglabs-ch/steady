# Steady — tokens de design

Version 1.1 · 07.12.2026. Décisions validées le 07.12.2026.

> Copie versionnée du dossier de design. Les maquettes PNG citées ne sont pas versionnées pour l’instant.
> En cas d’écart, le catalogue `Resources/Localizable.xcstrings` fait foi pour les textes (tutoiement).

Tout est pensé pour SwiftUI (iOS 17, iPadOS 17, watchOS 10). Le mode clair est livré en v1 : chaque token a une valeur claire validée, avec les ratios AA au § 4. Le snippet Swift prêt à coller est au § 9.

## 1. Identité en bref

| Élément | Choix Steady | Pourquoi c’est propre à Steady |
|---|---|---|
| Couleur d’accent | **Lime Steady** `#C6F26B` (sombre) / `#3F6B00` (clair) | Un seul accent chaud et acide, réservé aux actions et au score. |
| Anneau | **Un seul anneau segmenté** : le score total (0–100 = 360°) est découpé en segments bout à bout, un par facteur, de longueur égale à sa contribution en points. Repère « moyenne 7 jours » : petit trait à l’extérieur de l’anneau. | Pas d’anneaux concentriques ni de jauge par métrique : on lit d’un coup le total et qui y a contribué. |
| Mise en page | Carte « héros » horizontale (anneau à gauche, texte à droite) au lieu d’un anneau centré plein écran. | Composition propre à Steady. |
| Wordmark | `steady.` en minuscules, SF Pro Display Bold, interlettrage −0,6 pt, point final en accent. Pas de logo, pas de pictogramme. | Texte seul. |
| Chiffres | SF Pro Rounded (Heavy pour les scores, Bold pour les valeurs), chiffres tabulaires. | — |

Icône d’app (hors périmètre, à décider) : fond `#0B0D10` + anneau segmenté 3 couleurs, sans lettre. Aucun élément repris d’une autre app.

## 2. Couleurs de base

Nom d’asset = nom du token (Asset Catalog `Colors/`, « Any Appearance » = clair, « Dark » = sombre). Sur Apple Watch, seule la valeur sombre est utilisée (fond noir pur `#000000` à la place de `bg`).

| Token | Rôle | Sombre | Clair |
|---|---|---|---|
| `bg` | Fond d’écran | `#0B0D10` | `#F3F4F6` |
| `surface` | Cartes, feuilles, barre latérale iPad | `#15181D` | `#FFFFFF` |
| `raised` | Contrôles posés sur une carte (pastilles, champ note, survol) | `#1E2228` | `#ECEEF2` |
| `separator` | Filets 0,5 pt, contour pointillé « donnée manquante » | `#2B3038` | `#D9DDE3` |
| `ringTrack` | Piste vide de l’anneau, fond des barres de progression (décoratif) | `#262B33` | `#E2E5EA` |
| `chartMuted` | Barres non choisies du graphique | `#666D79` | `#7D8592` |
| `textPrimary` | Titres, valeurs | `#F3F5F8` | `#0D1015` |
| `textSecondary` | Libellés, phrases d’explication | `#A6AFBC` | `#4A5361` |
| `textTertiary` | Unités, légendes, compteurs | `#8A93A1` | `#5E6774` |
| `accent` | Bouton principal, onglet actif, liens, wordmark, score | `#C6F26B` | `#3F6B00` |
| `onAccent` | Texte et icône sur `accent` | `#10140A` | `#FFFFFF` |
| `onMetric` | Texte sur une pastille de couleur métrique (check-in) | `#10140A` | `#FFFFFF` |
| `danger` | « Tout supprimer » (`role: .destructive`) | `#FF6B6B` | `#C42B2B` |
| `warning` | Avertissement « pas un dispositif médical » | `#FFB547` | `#8A5A00` |
| `scrim` | Voile derrière un dialogue | noir 55 % | noir 35 % |

Fonds teintés : icône de facteur = couleur métrique à 18 % d’opacité sur `surface` ; carte d’avertissement = `warning` à 12 % sur `surface`. Le texte posé dessus reste `textPrimary`/`textSecondary` (contraste inchangé à ±0,3 près).

## 3. Couleurs des métriques

Une couleur par métrique, jamais réutilisée pour autre chose. Le score n’a pas de couleur propre : il prend `accent` (texte) et ses segments prennent les couleurs des facteurs.

| Token | Métrique | SF Symbol | Sombre | Clair |
|---|---|---|---|---|
| `metricSleep` | Sommeil | `moon.zzz.fill` | `#8F9BFF` | `#4552D6` |
| `metricHeart` | FC au repos | `heart.fill` | `#FF7D8E` | `#C72E4A` |
| `metricSteps` | Pas | `figure.walk` | `#44D7B6` | `#00735F` |
| `metricEnergy` | Énergie (check-in) | `bolt.fill` | `#FFD166` | `#8C6200` |
| `metricMood` | Humeur (check-in) | `face.smiling` | `#E39CFF` | `#9035BD` |
| `accent` | Score | `circle.dashed` (symbole de l’app dans les listes) | `#C6F26B` | `#3F6B00` |

La couleur n’est jamais le seul porteur d’information : chaque segment, barre ou point est accompagné du nom de la métrique et de sa valeur (texte ou VoiceOver).

## 4. Contrastes WCAG AA (calculés)

Seuils : 4,5:1 pour le texte, 3:1 pour les éléments graphiques porteurs de sens (segments, barres). Le texte métrique s’affiche en `.title3` ou plus gras, mais tout passe déjà 4,5:1.

| Texte / élément | Sombre : sur bg · surface · raised | Clair : sur bg · surface · raised | AA |
|---|---|---|---|
| textPrimary | 17.81 · 16.29 · 14.63 | 17.31 · 19.06 · 16.40 | ✅ (min 14.63) |
| textSecondary | 8.78 · 8.03 · 7.21 | 7.06 · 7.77 · 6.69 | ✅ (min 6.69) |
| textTertiary | 6.27 · 5.73 · 5.15 | 5.20 · 5.72 · 4.93 | ✅ (min 4.93) |
| accent (texte) | 15.12 · 13.82 · 12.41 | 5.76 · 6.34 · 5.45 | ✅ (min 5.45) |
| danger | 7.01 · 6.41 · 5.76 | 5.12 · 5.63 · 4.85 | ✅ (min 4.85) |
| warning | 11.07 · 10.13 · 9.09 | 5.39 · 5.93 · 5.10 | ✅ (min 5.10) |
| metricSleep | 7.69 · 7.03 · 6.31 | 5.56 · 6.12 · 5.27 | ✅ (min 5.27) |
| metricHeart | 7.95 · 7.27 · 6.52 | 4.87 · 5.36 · 4.61 | ✅ (min 4.61) |
| metricSteps | 10.79 · 9.86 · 8.86 | 5.27 · 5.81 · 5.00 | ✅ (min 5.00) |
| metricEnergy | 13.49 · 12.34 · 11.08 | 4.94 · 5.44 · 4.68 | ✅ (min 4.68) |
| metricMood | 9.70 · 8.87 · 7.96 | 5.56 · 6.12 · 5.27 | ✅ (min 5.27) |
| chartMuted (barres non choisies, ≥ 3:1) | 3.73 · 3.41 · 3.06 | 3.38 · 3.72 · 3.20 | ✅ (min 3.06) |
| onAccent sur accent (bouton principal) | 14.48 | 6.34 | ✅ |
| Texte #10140A sur metricEnergy (pastille choisie) | 12.93 | blanc sur #8C6200 : 5.44 | ✅ |
| Texte #10140A sur metricMood (pastille choisie) | 9.29 | blanc sur #9035BD : 6.12 | ✅ |
| Segments d’anneau sur surface (graphique, ≥ 3:1) | sommeil 7.03 · FC 7.27 · pas 9.86 | 6.12 · 5.36 · 5.81 | ✅ |
| Montre : texte #C9CED6 sur noir | 13.28 | — | ✅ |

`ringTrack` (1,25:1) est volontairement discret : il est décoratif, la valeur est donnée par les segments et le nombre. `chartMuted` ne s’utilise que sur `surface` ou `raised` (≥ 3,06:1).

## 5. Typographie (SF Pro, Dynamic Type)

Règle : **aucune taille fixe**. Chaque style est un `Font.TextStyle`. Seuls les gros nombres de score utilisent `@ScaledMetric(relativeTo:)` : ils suivent Dynamic Type comme un style de texte, mais avec une taille de base plus grande. Les tailles en pt sont celles de la taille « Large » par défaut (celle des maquettes).

| Token Swift | Usage | Text style | Graisse | Design | Base (Large) |
|---|---|---|---|---|---|
| `.steadyWordmark` | `steady.` | `.title2` | `.bold` | `.default`, `tracking(-0.6)` | 22 pt |
| — (système) | Titre de navigation « Aujourd’hui » | `.largeTitle` via `.navigationTitle` | bold | default | 34 pt |
| `.steadyScreenTitle` | Titres d’onboarding | `.title` | `.bold` | default | 28 pt |
| `.steadyStateTitle` | Titres des états spéciaux, en-têtes iPad | `.title2` | `.bold` | default | 22 pt |
| `.steadyCardTitle` | « Journée en forme », « Facteurs » | `.title3` | `.semibold` | default | 20 pt |
| `.steadyHeadline` | Titres de ligne, boutons | `.headline` | `.semibold` | default | 17 pt |
| `.steadyBody` | Texte courant | `.body` | `.regular` | default | 17 pt |
| `.steadyLabel` | Libellé de carte (« Sommeil »), phrase d’explication | `.subheadline` | `.regular` | default | 15 pt |
| `.steadyOverline` | « SCORE DE FORME » | `.footnote` | `.semibold` | default, `textCase(.uppercase)`, `tracking(0.3)` | 13 pt |
| `.steadyCaption` | Unités, « sur 40 pts », chip | `.caption` | `.semibold` | default | 12 pt |
| `.steadyValue` | Valeur métrique (« 6 h 24 », « 62 bpm ») | `.title2` | `.bold` | `.rounded`, `monospacedDigit()` | 22 pt |
| `.steadyPoints` | Contribution (« +32 ») | `.title3` | `.heavy` | `.rounded`, `monospacedDigit()` | 20 pt |
| `scoreHero` | Score dans l’anneau iPhone | `@ScaledMetric(relativeTo: .largeTitle)` = 52 | `.heavy` | `.rounded` | 52 pt |
| `scoreHeroPad` | Score dans l’anneau iPad | `@ScaledMetric(relativeTo: .largeTitle)` = 66 | `.heavy` | `.rounded` | 66 pt |
| `scoreOnboarding` | Anneau d’exemple onboarding | `@ScaledMetric(relativeTo: .largeTitle)` = 64 | `.heavy` | `.rounded` | 64 pt |
| `scoreWatch` | Score W1 | `@ScaledMetric(relativeTo: .title)` = 40 | `.heavy` | `.rounded` | 40 pt |
| `checkinWatch` | Chiffre du check-in W2 | `@ScaledMetric(relativeTo: .largeTitle)` = 64 | `.heavy` | `.rounded` | 64 pt |
| complications | Nombre « 82 » | `.title3` (circulaire), `.title3` (rectangulaire) | `.heavy` | `.rounded` | système |

Plafond : `.dynamicTypeSize(...DynamicTypeSize.accessibility3)` sur l’anneau et les complications uniquement (le reste suit jusqu’à AX5). Les nombres ont `minimumScaleFactor(0.7)` et `lineLimit(1)`.

Maquettes : SF Pro n’étant pas installé sur la box, les PNG utilisent **Inter** (≈ SF Pro) et **Nunito** (≈ SF Pro Rounded). Les proportions sont proches mais pas identiques.

## 6. Espacements, tailles, rayons

Espacements (`Spacing`, en pt) : `xxs 4` · `xs 8` · `s 12` · `m 16` · `l 20` · `xl 24` · `xxl 32` · `xxxl 48`.

| Usage | Valeur |
|---|---|
| Marge latérale iPhone | 16 (`m`) |
| Marge latérale iPad (colonne de détail) | 24 (`xl`), gouttière entre colonnes 20 (`l`) |
| Marge Apple Watch | 10 (bord d’écran arrondi : jamais de texte à moins de 10 pt du bord) |
| Espace entre cartes | 12 (`s`) |
| Padding interne de carte | 14 vertical × 16 horizontal ; carte héros 18 × 16 |
| Cible tactile minimale | 44 × 44 pt partout (lignes, icônes de barre d’outils, pastilles de check-in 56 pt de haut) |
| Bouton principal | hauteur 52 pt, pleine largeur sur iPhone ; 40 pt dans une barre d’outils iPad (zone de touche étendue à 44) |
| Bouton Apple Watch | hauteur 44 pt, capsule |

Rayons (toujours `RoundedRectangle(cornerRadius:style: .continuous)`) :

| Token | Valeur | Usage |
|---|---|---|
| `Radius.card` | 22 | Cartes, carte héros |
| `Radius.control` | 16 | Boutons principaux |
| `Radius.pill` | 14 | Pastilles 1–5, champ note, listes `insetGrouped` (système) |
| `Radius.badge` | 13 | Pastille d’icône 40 × 40 |
| `Radius.chip` | capsule | Chip « Données d’exemple », filtres Tendances |
| `Radius.bar` | 8 (7 j) / 4 (30 j) | Barres de graphique (`.cornerRadius` de `BarMark`) |

Pas d’ombre sur les cartes : la profondeur vient du contraste `bg` → `surface` → `raised`.

## 7. Anneau segmenté (« SteadyRing »)

| Paramètre | iPhone | iPad | Onboarding | Watch | Complication circulaire |
|---|---|---|---|---|---|
| Diamètre | 150 | 196 | 230 | 104 | taille de la famille |
| Épaisseur du trait | 16 | 20 | 22 | 11 | 5 |
| Repère moyenne 7 j | oui | oui | non | non | non |

- Départ à 12 h, sens horaire. Ordre fixe : Sommeil → FC au repos → Pas.
- 100 points = 360°. Chaque segment couvre `points × 3,6°`.
- Bouts arrondis (`lineCap: .round`). Espace visible entre deux segments = 0,55 × épaisseur (en longueur d’arc), soit ~2,5° minimum.
- Piste : `ringTrack` sur 360°.
- Repère « moyenne sur 7 jours » : trait `textPrimary` 3 pt × 6,5 pt, posé 2 pt à l’extérieur de l’anneau, à l’angle `moyenne × 3,6°`.
- Implémentation : un `Circle().trim(from:to:)` par segment, avec `stroke(style:)`, et `rotationEffect(.degrees(-90))`.

## 8. Animations

| Moment | Animation | Reduce Motion |
|---|---|---|
| Apparition de l’anneau | Chaque segment passe de `trim 0` à sa valeur : `.spring(response: 0.8, dampingFraction: 0.85)`, décalage 0,08 s par segment | Fondu `.easeOut(duration: 0.2)`, anneau directement plein |
| Nombre du score | `.contentTransition(.numericText(value:))` + `.animation(.snappy(duration: 0.6))` | Pas de compteur |
| Cartes de facteurs | `.transition(.opacity.combined(with: .offset(y: 8)))`, `.easeOut(duration: 0.25)`, décalage 0,05 s | Opacité seule |
| Choix d’une pastille 1–5 | `.snappy(duration: 0.2)` + `.sensoryFeedback(.selection, trigger:)` | Idem sans mouvement |
| Enregistrement du check-in | `.sensoryFeedback(.success, trigger:)`, fermeture de la feuille système | Idem |
| Sélection d’un jour (graphique) | `.smooth(duration: 0.25)` sur la barre et la carte de détail | Sans transition |
| Digital Crown (W2) | Retour haptique natif de `digitalCrownRotation` (cran par valeur) | — |

## 9. Snippet Swift prêt à coller

```swift
import SwiftUI

// MARK: - Couleurs
// Option A (recommandée) : créer ces couleurs dans Assets.xcassets/Colors (Any = clair, Dark = sombre)
// et utiliser Color("bg") etc. Option B ci-dessous : couleurs dynamiques en code.

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }

    /// Couleur clair/sombre. Sur watchOS, toujours la valeur sombre.
    static func steady(light: UInt32, dark: UInt32) -> Color {
        #if os(watchOS)
        return Color(hex: dark)
        #else
        return Color(UIColor { $0.userInterfaceStyle == .dark
            ? UIColor(Color(hex: dark)) : UIColor(Color(hex: light)) })
        #endif
    }
}

enum SteadyColor {
    static let bg            = Color.steady(light: 0xF3F4F6, dark: 0x0B0D10)
    static let surface       = Color.steady(light: 0xFFFFFF, dark: 0x15181D)
    static let raised        = Color.steady(light: 0xECEEF2, dark: 0x1E2228)
    static let separator     = Color.steady(light: 0xD9DDE3, dark: 0x2B3038)
    static let ringTrack     = Color.steady(light: 0xE2E5EA, dark: 0x262B33)
    static let chartMuted    = Color.steady(light: 0x7D8592, dark: 0x666D79)
    static let textPrimary   = Color.steady(light: 0x0D1015, dark: 0xF3F5F8)
    static let textSecondary = Color.steady(light: 0x4A5361, dark: 0xA6AFBC)
    static let textTertiary  = Color.steady(light: 0x5E6774, dark: 0x8A93A1)
    static let accent        = Color.steady(light: 0x3F6B00, dark: 0xC6F26B)
    static let onAccent      = Color.steady(light: 0xFFFFFF, dark: 0x10140A)
    static let onMetric      = Color.steady(light: 0xFFFFFF, dark: 0x10140A)
    static let danger        = Color.steady(light: 0xC42B2B, dark: 0xFF6B6B)
    static let warning       = Color.steady(light: 0x8A5A00, dark: 0xFFB547)

    static let sleep  = Color.steady(light: 0x4552D6, dark: 0x8F9BFF)
    static let heart  = Color.steady(light: 0xC72E4A, dark: 0xFF7D8E)
    static let steps  = Color.steady(light: 0x00735F, dark: 0x44D7B6)
    static let energy = Color.steady(light: 0x8C6200, dark: 0xFFD166)
    static let mood   = Color.steady(light: 0x9035BD, dark: 0xE39CFF)
}

// MARK: - Typographie (toujours un TextStyle : Dynamic Type natif)
extension Font {
    static let steadyWordmark    = Font.system(.title2, weight: .bold)
    static let steadyScreenTitle = Font.system(.title, weight: .bold)
    static let steadyStateTitle  = Font.system(.title2, weight: .bold)
    static let steadyCardTitle   = Font.system(.title3, weight: .semibold)
    static let steadyHeadline    = Font.system(.headline, weight: .semibold)
    static let steadyBody        = Font.system(.body)
    static let steadyLabel       = Font.system(.subheadline)
    static let steadyOverline    = Font.system(.footnote, weight: .semibold)
    static let steadyCaption     = Font.system(.caption, weight: .semibold)
    static let steadyValue       = Font.system(.title2, design: .rounded, weight: .bold).monospacedDigit()
    static let steadyPoints      = Font.system(.title3, design: .rounded, weight: .heavy).monospacedDigit()

    /// Gros nombre de score : taille de base mise à l’échelle par Dynamic Type.
    static func steadyScore(_ scaledSize: CGFloat) -> Font {
        .system(size: scaledSize, weight: .heavy, design: .rounded).monospacedDigit()
    }
}
// Usage :
// @ScaledMetric(relativeTo: .largeTitle) private var scoreSize: CGFloat = 52   // iPad : 66, Watch : 40 relativeTo .title
// Text(score, format: .number).font(.steadyScore(scoreSize))

// MARK: - Espacements, rayons, anneau
enum Spacing {
    static let xxs: CGFloat = 4,  xs: CGFloat = 8,  s: CGFloat = 12, m: CGFloat = 16
    static let l: CGFloat = 20,   xl: CGFloat = 24, xxl: CGFloat = 32, xxxl: CGFloat = 48
}

enum Radius {
    static let card: CGFloat = 22, control: CGFloat = 16, pill: CGFloat = 14, badge: CGFloat = 13
}

enum RingMetrics {
    case phone, pad, onboarding, watch
    var diameter: CGFloat { switch self { case .phone: 150; case .pad: 196; case .onboarding: 230; case .watch: 104 } }
    var lineWidth: CGFloat { switch self { case .phone: 16; case .pad: 20; case .onboarding: 22; case .watch: 11 } }
    /// Espace entre segments, en fraction de tour.
    func gapFraction(radius: CGFloat) -> CGFloat { max(2.5 / 360, (lineWidth * 0.55) / (2 * .pi * radius)) }
}

enum Motion {
    static let ringSpring = Animation.spring(response: 0.8, dampingFraction: 0.85)
    static let ringStagger: Double = 0.08
    static let cardAppear = Animation.easeOut(duration: 0.25)
    static let select     = Animation.snappy(duration: 0.2)
    static let daySelect  = Animation.smooth(duration: 0.25)
}

// MARK: - Carte
struct SteadyCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.vertical, 14).padding(.horizontal, Spacing.m)
            .background(SteadyColor.surface, in: RoundedRectangle(cornerRadius: Radius.card, style: .continuous))
    }
}
extension View { func steadyCard() -> some View { modifier(SteadyCard()) } }
```
