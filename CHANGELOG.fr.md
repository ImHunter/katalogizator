# Historique des modifications

## [Unreleased]

## [1.8.0+14] - 2027-01-02

### Ajouté

- Tous les écrans sauf l’écran principal disposent désormais d’un bouton
  « Maison » dans la barre supérieure pour revenir rapidement à l’écran
  principal.

### Modifié

- Sur l’écran « Voisins », le nom de l’ancre dont les voisins sont affichés
  apparaît désormais sous le titre.

### Corrigé

- En mode de scan normal, la confirmation du scan vibre désormais avec une seule
  impulsion de 200 ms, comme « Raté » : le bref tick de 30 ms pouvait ne pas être
  perceptible.
- En mode de définition des voisins, chaque scan est désormais confirmé par une
  seule impulsion de 200 ms, comme « Raté » : les signaux courts pouvaient ne pas
  se déclencher auparavant.

## [1.7.3+13] - 2027-01-02

### Corrigé

- L'import d'une sauvegarde rejette une archive trop volumineuse ou suspecte
  avant le dépaquetage, ce qui protège la mémoire et le stockage.

## [1.7.2+12] - 2027-01-02

### Modifié

- La vibration de recherche ne dépend plus du réglage système « Vibration au
  toucher » : le retour est contrôlé par l'interrupteur de l'application
  « Retour du scan ».

## [1.7.1+11] - 2027-01-02

### Modifié

- En mode recherche, un scan répété de la même étiquette est désormais supprimé
  pendant 0,8 seconde au lieu de 1 seconde.
- Les vibrations de recherche sont désormais plus distinctes : « Froid » et
  « Raté » — une impulsion de 200 ms, « Tiède » et « Chaud » — deux impulsions
  de 200 ms avec une pause de 300 ms, « Bingo » — une impulsion de 800 ms.
- Quitter la carte pendant la recherche coupe désormais le mode et ferme l'écran
  immédiatement, sans demander confirmation ; le journal est déjà enregistré.
- Pendant la recherche « Bingo » et la détection des voisins, l'écran ne s'éteint
  plus. Le journal de recherche et le journal des voisins sont limités en hauteur,
  défilent et conservent les 20 dernières entrées.

## [1.7.0+10] - 2027-01-01

### Ajouté

- En mode recherche, un indicateur de chaleur (trois barres de niveau de signal)
  s'affiche pendant 1,5 seconde au-dessus de l'écran.

### Modifié

- L'apparence du catalogue correspond désormais au style du reste de
  l'application : les ancres ressemblent aux titres de section, le fond coloré a
  disparu et les pictogrammes des objets n'ont plus de cadre.
- Le délai de suppression des répétitions d'une même étiquette est ramené à
  1 seconde.
- La vibration de recherche distingue désormais les niveaux : « Froid » et
  « Raté » — une impulsion courte, « Tiède » et « Chaud » — deux courtes,
  « Bingo » — une longue ; un scan répété ne coupe plus le signal principal.
- La barre supérieure de la carte d’entité affiche de nouveau le type de
  l’entité (« Objet », « Boîte », « Ancre ») ; l’icône du type reste au début du
  nom modifiable, le nom n’est pas dupliqué.
- Sur l’écran « Voisins », un voisin s’ajoute désormais avec le bouton flottant
  « + » en bas à droite ; le bouton séparé « Ajouter un voisin » a disparu.
- Quitter l’écran « Voisins » pendant la définition des voisins coupe désormais le
  mode et ferme l’écran immédiatement, sans question ; les modifications sont déjà
  enregistrées.

## [1.6.0+9] - 2027-01-01

### Ajouté

- En mode normal, le scan d’une étiquette connue de boîte ou d’ancre ouvre l’écran
  « Contenu » : une liste à plat des objets, avec filtres par étiquettes, compteurs de
  boîtes et d’objets et le bouton « Ouvrir la fiche ». Le scan d’une autre étiquette
  connue remplace le contenu sur le même écran. La description de l’objet, si elle est
  renseignée, s’affiche sous son nom.

### Modifié

- Dans la carte d’ancre, le bouton « Voisins » séparé a été supprimé : la ligne des
  voisins est désormais cliquable (avec un chevron) et ouvre l’écran des voisins.
- Dans le sélecteur de voisin, on voit maintenant pour quelle ancre le voisin est
  choisi : le titre « Choisir un voisin » et la ligne fixe « Voisin pour l’ancre
  « X » » en dessous.
- La carte d’entité n’a plus de titre dans la barre supérieure : l’icône du type
  se trouve désormais au début du nom modifiable, qui n’apparaît donc qu’une fois.

## [1.5.0+8] - 2026-12-29

### Modifié

- Dans les cartes d'objet et de boîte, un champ « Boîte »/« Ancre » rempli ouvre,
  par un appui ou un appui long, la carte de l'entité liée ; un champ vide ouvre
  le sélecteur par un appui.
- Dans les sélecteurs de boîte et d'ancre, la valeur actuelle est en gras ;
  « + » crée l'entité et ouvre aussitôt sa carte, et le retour ramène à la carte
  d'origine avec le champ rempli.

## [1.4.0+7] - 2026-12-28

### Ajouté

- Ajout des langues d'interface : ukrainien, kazakh, biélorusse, allemand, français
  et espagnol.
- Le choix de la langue dans les paramètres est désormais une liste déroulante ; le nom
  de l'application dans le lanceur est localisé et les dernières notes de version sont
  traduites dans toutes les langues de l'interface.
- Export en un seul geste vers `Documents/antresol` sur Android 10 et versions
  ultérieures ; la modification du dossier et « Enregistrer sous… » sont disponibles
  dans le menu « Exporter les données ».
- Une carte du dernier export dans les paramètres : emplacement, taille, contenu,
  avertissements et liens vers les résultats complets et le journal des exports.
- Depuis les détails d'une entrée du journal, il est possible d'importer immédiatement
  ce fichier.
- Import depuis le dernier export, un autre fichier ou des copies récentes ;
  confirmation avec un tableau « maintenant / dans le fichier » et une copie de
  sécurité facultative (désactivée par défaut).
- Les paramètres proposent désormais un effacement complet du catalogue : les entités,
  les étiquettes et les photos de la base de données sont supprimées ; les fichiers de
  photos sur le disque restent.

### Modifié

- Les nouveaux fichiers s'appellent `antresol-…` ; l'import n'accepte que les archives
  contenant le fichier marqueur `.asl`. Les anciennes copies sans ce fichier ne sont pas
  importées.
- Le journal stocke la taille, l'URI, les étiquettes, les étiquettes NFC, la durée et
  les versions ; les entrées de l'ancien format sont lues sans perte.
- Les objets ont de nouveaux pictogrammes : le catalogue indique si un objet possède
  des photos et une description, et la fiche de l'objet utilise son propre pictogramme
  en contour au lieu de l'icône précédente.
- La légende d'une photo s'affiche désormais sous la photo principale et se modifie
  directement à cet endroit, sans boîte de dialogue ni menu d'appui long.
- Le bouton de suppression d'une fiche précise ce qui est supprimé : « Supprimer
  l'objet », « Supprimer la boîte » ou « Supprimer l'ancre ».
- Le menu d'une étiquette NFC inconnue explique désormais qu'elle n'est liée à rien
  et propose de choisir un type — boîte ou ancre — pour créer un nouvel objet ou
  lier l'étiquette à un objet existant.

## [1.3.0+6] - 2026-12-27

### Ajouté

- Dans « Paramètres → À propos », un nouvel élément « Nouveautés » présente
  l'historique des versions.

### Modifié

- L'élément « À propos » a été retiré du menu principal : la section n'existe plus que
  dans les paramètres.
