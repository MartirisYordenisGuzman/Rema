import Foundation

/// Curated public-domain offline chapters (Reina-Valera 1909 & King James Version)
/// bundled directly in Rema so reading, highlighting, and memorizing work out of the box
/// even without an internet connection. All other chapters & translations load live via API
/// and cache automatically to disk.
public enum OfflineBibleData {
    public struct ChapterKey: Hashable {
        public let versionId: String
        public let bookId: Int
        public let chapter: Int
    }

    public static func chapter(versionId: String, bookId: Int, chapter: Int) -> [BibleVerse]? {
        let normalizedVersion = versionId.uppercased()
        if let exact = chapters[ChapterKey(versionId: normalizedVersion, bookId: bookId, chapter: chapter)] {
            return exact
        }
        return nil
    }

    public static func searchOffline(query: String, versionId: String) -> [BibleSearchResult] {
        let needle = query
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
        guard needle.count >= 2 else { return [] }

        let targetVersion = versionId.uppercased()
        let fallbackVersion = BibleVersion.find(versionId).languageCode == "en" ? "KJV" : "RV1909"
        var results: [BibleSearchResult] = []

        for (key, verses) in chapters where key.versionId == targetVersion || key.versionId == fallbackVersion {
            for v in verses {
                let haystack = v.text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: .current)
                if haystack.contains(needle) {
                    results.append(BibleSearchResult(
                        id: "\(key.versionId)-\(key.bookId)-\(key.chapter)-\(v.verse)",
                        versionId: key.versionId,
                        bookId: key.bookId,
                        chapter: key.chapter,
                        verse: v.verse,
                        text: v.text
                    ))
                }
            }
        }
        return results.sorted {
            if $0.bookId != $1.bookId { return $0.bookId < $1.bookId }
            if $0.chapter != $1.chapter { return $0.chapter < $1.chapter }
            return $0.verse < $1.verse
        }
    }

    public static let starterMemorizedVerses: [(bookId: Int, chapter: Int, verseStart: Int, verseEnd: Int, text: String, versionId: String, tagNames: [String])] = [
        (50, 4, 13, 13, "Todo lo puedo en Cristo que me fortalece.", "RV1909", ["Fe", "Ánimo"]),
        (19, 23, 1, 1, "Jehová es mi pastor; nada me faltará.", "RV1909", ["Paz", "Promesas"]),
        (20, 3, 5, 6, "Fíate de Jehová de todo tu corazón, y no estribes en tu prudencia. Reconócelo en todos tus caminos, y él enderezará tus veredas.", "RV1909", ["Sabiduría", "Fe"]),
        (23, 41, 10, 10, "No temas, que yo soy contigo; no desmayes, que yo soy tu Dios que te esfuerzo: siempre te ayudaré, siempre te sustentaré con la diestra de mi justicia.", "RV1909", ["Promesas", "Ánimo"]),
        (45, 8, 28, 28, "Y sabemos que á los que á Dios aman, todas las cosas les ayudan á bien, es á saber, á los que conforme al propósito son llamados.", "RV1909", ["Fe", "Promesas"]),
        (43, 3, 16, 16, "Porque de tal manera amó Dios al mundo, que ha dado á su Hijo unigénito, para que todo aquel que en él cree, no se pierda, mas tenga vida eterna.", "RV1909", ["Amor", "Promesas"]),
        (50, 4, 6, 7, "Por nada estéis afanosos; sino sean notorias vuestras peticiones delante de Dios en toda oración y ruego, con hacimiento de gracias. Y la paz de Dios, que sobrepuja todo entendimiento, guardará vuestros corazones y vuestros entendimientos en Cristo Jesús.", "RV1909", ["Paz", "Oración"])
    ]

    public static let chapters: [ChapterKey: [BibleVerse]] = [
        // MARK: - RV1909: Salmos 23
        ChapterKey(versionId: "RV1909", bookId: 19, chapter: 23): [
            BibleVerse(verse: 1, text: "Jehová es mi pastor; nada me faltará."),
            BibleVerse(verse: 2, text: "En lugares de delicados pastos me hará yacer: junto á aguas de reposo me pastoreará."),
            BibleVerse(verse: 3, text: "Confortará mi alma; guiaráme por sendas de justicia por amor de su nombre."),
            BibleVerse(verse: 4, text: "Aunque ande en valle de sombra de muerte, no temeré mal alguno; porque tú estarás conmigo: tu vara y tu cayado me infundirán aliento."),
            BibleVerse(verse: 5, text: "Aderezarás mesa delante de mí, en presencia de mis angustiadores: ungiste mi cabeza con aceite: mi copa está rebosando."),
            BibleVerse(verse: 6, text: "Ciertamente el bien y la misericordia me seguirán todos los días de mi vida: y en la casa de Jehová moraré por largos días.")
        ],

        // MARK: - RV1909: Salmos 91
        ChapterKey(versionId: "RV1909", bookId: 19, chapter: 91): [
            BibleVerse(verse: 1, text: "El que habita al abrigo del Altísimo, morará bajo la sombra del Omnipotente."),
            BibleVerse(verse: 2, text: "Diré yo á Jehová: Esperanza mía, y castillo mío; mi Dios, en él confiaré."),
            BibleVerse(verse: 3, text: "Y él te librará del lazo del cazador: de la peste destruidora."),
            BibleVerse(verse: 4, text: "Con sus plumas te cubrirá, y debajo de sus alas estarás seguro: escudo y adarga es su verdad."),
            BibleVerse(verse: 5, text: "No tendrás temor de espanto nocturno, ni de saeta que vuele de día;"),
            BibleVerse(verse: 6, text: "Ni de pestilencia que ande en oscuridad, ni de mortandad que en medio del día destruya."),
            BibleVerse(verse: 7, text: "Caerán á tu lado mil, y diez mil á tu diestra: mas á ti no llegará."),
            BibleVerse(verse: 8, text: "Ciertamente con tus ojos mirarás, y verás la recompensa de los impíos."),
            BibleVerse(verse: 9, text: "Porque tú has puesto á Jehová, que es mi esperanza, al Altísimo por tu habitación,"),
            BibleVerse(verse: 10, text: "No te sobrevendrá mal, ni plaga tocará tu morada."),
            BibleVerse(verse: 11, text: "Pues que á sus ángeles mandará acerca de ti, que te guarden en todos tus caminos."),
            BibleVerse(verse: 12, text: "En las manos te llevarán, porque tu pie no tropiece en piedra."),
            BibleVerse(verse: 13, text: "Sobre el león y el basilisco pisarás; hollarás al cachorro del león y al dragón."),
            BibleVerse(verse: 14, text: "Por cuanto en mí ha puesto su voluntad, yo también lo libraré: pondrélo en alto, por cuanto ha conocido mi nombre."),
            BibleVerse(verse: 15, text: "Me invocará, y yo le responderé: con él estaré yo en la angustia: lo libraré, y le glorificaré."),
            BibleVerse(verse: 16, text: "Saciarélo de larga vida, y mostraréle mi salud.")
        ],

        // MARK: - RV1909: Salmos 121
        ChapterKey(versionId: "RV1909", bookId: 19, chapter: 121): [
            BibleVerse(verse: 1, text: "Alzaré mis ojos á los montes, de donde vendrá mi socorro."),
            BibleVerse(verse: 2, text: "Mi socorro viene de Jehová, que hizo los cielos y la tierra."),
            BibleVerse(verse: 3, text: "No dará tu pie al resbaladero; ni se dormirá el que te guarda."),
            BibleVerse(verse: 4, text: "He aquí, no se adormecerá ni dormirá el que guarda á Israel."),
            BibleVerse(verse: 5, text: "Jehová es tu guardador: Jehová es tu sombra á tu mano derecha."),
            BibleVerse(verse: 6, text: "El sol no te fatigará de día, ni la luna de noche."),
            BibleVerse(verse: 7, text: "Jehová te guardará de todo mal: él guardará tu alma."),
            BibleVerse(verse: 8, text: "Jehová guardará tu salida y tu entrada, desde ahora y para siempre.")
        ],

        // MARK: - RV1909: Proverbios 3 (1-18)
        ChapterKey(versionId: "RV1909", bookId: 20, chapter: 3): [
            BibleVerse(verse: 1, text: "Hijo mío, no te olvides de mi ley; y tu corazón guarde mis mandamientos:"),
            BibleVerse(verse: 2, text: "Porque largura de días, y años de vida y paz te aumentarán."),
            BibleVerse(verse: 3, text: "Misericordia y verdad no te desamparen; átalas á tu cuello, escríbelas en la tabla de tu corazón:"),
            BibleVerse(verse: 4, text: "Y hallarás gracia y buena opinión en los ojos de Dios y de los hombres."),
            BibleVerse(verse: 5, text: "Fíate de Jehová de todo tu corazón, y no estribes en tu prudencia."),
            BibleVerse(verse: 6, text: "Reconócelo en todos tus caminos, y él enderezará tus veredas."),
            BibleVerse(verse: 7, text: "No seas sabio en tu opinión: teme á Jehová, y apártate del mal;"),
            BibleVerse(verse: 8, text: "Porque será medicina á tu ombligo, y tuétano á tus huesos."),
            BibleVerse(verse: 9, text: "Honra á Jehová de tu sustancia, y de las primicias de todos tus frutos;"),
            BibleVerse(verse: 10, text: "Y serán llenas tus trojes con abundancia, y tus lagares rebosarán de mosto."),
            BibleVerse(verse: 11, text: "No deseches, hijo mío, el castigo de Jehová; ni te fatigues de su corrección:"),
            BibleVerse(verse: 12, text: "Porque al que ama castiga, como el padre al hijo á quien quiere."),
            BibleVerse(verse: 13, text: "Bienaventurado el hombre que halla la sabiduría, y que obtiene la inteligencia:"),
            BibleVerse(verse: 14, text: "Porque su mercadería es mejor que la mercadería de la plata, y sus frutos más que el oro fino."),
            BibleVerse(verse: 15, text: "Más preciosa es que las piedras preciosas; y todo lo que puedes desear, no se puede comparar á ella."),
            BibleVerse(verse: 16, text: "Largura de días está en su mano derecha; en su izquierda riquezas y honra."),
            BibleVerse(verse: 17, text: "Sus caminos son caminos deleitosos, y todas sus veredas paz."),
            BibleVerse(verse: 18, text: "Ella es árbol de vida á los que de ella asen: y bienaventurados son los que la mantienen.")
        ],

        // MARK: - RV1909: Isaías 41 (8-14)
        ChapterKey(versionId: "RV1909", bookId: 23, chapter: 41): [
            BibleVerse(verse: 8, text: "Mas tú, Israel, siervo mío eres, tú, Jacob, á quien yo escogí, simiente de Abraham mi amigo."),
            BibleVerse(verse: 9, text: "Porque te tomé de los extremos de la tierra, y de sus principales te llamé, y te dije: Mi siervo eres tú, te escogí, y no te deseché."),
            BibleVerse(verse: 10, text: "No temas, que yo soy contigo; no desmayes, que yo soy tu Dios que te esfuerzo: siempre te ayudaré, siempre te sustentaré con la diestra de mi justicia."),
            BibleVerse(verse: 11, text: "He aquí que todos los que se enojan contra ti, serán avergonzados y confundidos: serán como nada y perecerán, los que contienden contigo."),
            BibleVerse(verse: 12, text: "Los buscarás, y no los hallarás, los que tienen contienda contigo: serán como nada, y como cosa que no es, aquellos que te hacen guerra."),
            BibleVerse(verse: 13, text: "Porque yo Jehová soy tu Dios, que te ase de tu mano derecha, y te dice: No temas, yo te ayudé."),
            BibleVerse(verse: 14, text: "No temas, gusano de Jacob, oh vosotros los pocos de Israel; yo te socorreré, dice Jehová, y tu Redentor el Santo de Israel.")
        ],

        // MARK: - RV1909: Juan 3 (1-21)
        ChapterKey(versionId: "RV1909", bookId: 43, chapter: 3): [
            BibleVerse(verse: 1, text: "Y había un hombre de los Fariseos que se llamaba Nicodemo, príncipe de los Judíos."),
            BibleVerse(verse: 2, text: "Este vino á Jesús de noche, y díjole: Rabbí, sabemos que has venido de Dios por maestro; porque nadie puede hacer estas señales que tú haces, si no fuere Dios con él."),
            BibleVerse(verse: 3, text: "Respondió Jesús, y díjole: De cierto, de cierto te digo, que el que no naciere otra vez, no puede ver el reino de Dios."),
            BibleVerse(verse: 4, text: "Dícele Nicodemo: ¿Cómo puede el hombre nacer siendo viejo? ¿puede entrar otra vez en el vientre de su madre, y nacer?"),
            BibleVerse(verse: 5, text: "Respondió Jesús: De cierto, de cierto te digo, que el que no naciere de agua y del Espíritu, no puede entrar en el reino de Dios."),
            BibleVerse(verse: 6, text: "Lo que es nacido de la carne, carne es; y lo que es nacido del Espíritu, espíritu es."),
            BibleVerse(verse: 7, text: "No te maravilles de que te dije: Os es necesario nacer otra vez."),
            BibleVerse(verse: 8, text: "El viento de donde quiere sopla, y oyes su sonido; mas ni sabes de dónde viene, ni á dónde vaya: así es todo aquel que es nacido del Espíritu."),
            BibleVerse(verse: 14, text: "Y como Moisés levantó la serpiente en el desierto, así es necesario que el Hijo del hombre sea levantado;"),
            BibleVerse(verse: 15, text: "Para que todo aquel que en él creyere, no se pierda, sino que tenga vida eterna."),
            BibleVerse(verse: 16, text: "Porque de tal manera amó Dios al mundo, que ha dado á su Hijo unigénito, para que todo aquel que en él cree, no se pierda, mas tenga vida eterna."),
            BibleVerse(verse: 17, text: "Porque no envió Dios á su Hijo al mundo, para que condene al mundo, mas para que el mundo sea salvo por él."),
            BibleVerse(verse: 18, text: "El que en él cree, no es condenado; mas el que no cree, ya es condenado, porque no creyó en el nombre del unigénito Hijo de Dios."),
            BibleVerse(verse: 19, text: "Y esta es la condenación: porque la luz vino al mundo, y los hombres amaron más las tinieblas que la luz; porque sus obras eran malas."),
            BibleVerse(verse: 20, text: "Porque todo aquel que hace lo malo, aborrece la luz y no viene á la luz, porque sus obras no sean redargüidas."),
            BibleVerse(verse: 21, text: "Mas el que obra verdad, viene á la luz, para que sus obras sean manifestadas que son hechas en Dios.")
        ],

        // MARK: - RV1909: Romanos 8 (28-39)
        ChapterKey(versionId: "RV1909", bookId: 45, chapter: 8): [
            BibleVerse(verse: 1, text: "Ahora pues, ninguna condenación hay para los que están en Cristo Jesús, los que no andan conforme á la carne, mas conforme al espíritu."),
            BibleVerse(verse: 2, text: "Porque la ley del Espíritu de vida en Cristo Jesús me ha librado de la ley del pecado y de la muerte."),
            BibleVerse(verse: 28, text: "Y sabemos que á los que á Dios aman, todas las cosas les ayudan á bien, es á saber, á los que conforme al propósito son llamados."),
            BibleVerse(verse: 29, text: "Porque á los que antes conoció, también predestinó para que fuesen hechos conformes á la imagen de su Hijo, para que él sea el primogénito entre muchos hermanos;"),
            BibleVerse(verse: 30, text: "Y á los que predestinó, á éstos también llamó; y á los que llamó, á éstos también justificó; y á los que justificó, á éstos también glorificó."),
            BibleVerse(verse: 31, text: "¿Pues qué diremos á esto? Si Dios por nosotros, ¿quién contra nosotros?"),
            BibleVerse(verse: 32, text: "El que aun á su propio Hijo no perdonó, antes le entregó por todos nosotros, ¿cómo no nos dará también con él todas las cosas?"),
            BibleVerse(verse: 35, text: "¿Quién nos apartará del amor de Cristo? tribulación? ó angustia? ó persecución? ó hambre? ó desnudez? ó peligro? ó cuchillo?"),
            BibleVerse(verse: 37, text: "Antes, en todas estas cosas hacemos más que vencer por medio de aquel que nos amó."),
            BibleVerse(verse: 38, text: "Por lo cual estoy cierto que ni la muerte, ni la vida, ni ángeles, ni principados, ni potestades, ni lo presente, ni lo por venir,"),
            BibleVerse(verse: 39, text: "Ni lo alto, ni lo bajo, ni ninguna criatura nos podrá apartar del amor de Dios, que es en Cristo Jesús Señor nuestro.")
        ],

        // MARK: - RV1909: 1 Corintios 13
        ChapterKey(versionId: "RV1909", bookId: 46, chapter: 13): [
            BibleVerse(verse: 1, text: "Si yo hablase lenguas humanas y angélicas, y no tengo caridad, vengo á ser como metal que resuena, ó címbalo que retiñe."),
            BibleVerse(verse: 2, text: "Y si tuviese profecía, y entendiese todos los misterios y toda ciencia; y si tuviese toda la fe, de tal manera que traspasase los montes, y no tengo caridad, nada soy."),
            BibleVerse(verse: 3, text: "Y si repartiese toda mi hacienda para dar de comer á pobres, y si entregase mi cuerpo para ser quemado, y no tengo caridad, de nada me sirve."),
            BibleVerse(verse: 4, text: "La caridad es sufrida, es benigna; la caridad no tiene envidia, la caridad no hace sinrazón, no se ensancha;"),
            BibleVerse(verse: 5, text: "No es injuriosa, no busca lo suyo, no se irrita, no piensa el mal;"),
            BibleVerse(verse: 6, text: "No se huelga de la injusticia, mas se huelga de la verdad;"),
            BibleVerse(verse: 7, text: "Todo lo sufre, todo lo cree, todo lo espera, todo lo soporta."),
            BibleVerse(verse: 8, text: "La caridad nunca deja de ser: mas las profecías se han de acabar, y cesarán las lenguas, y la ciencia ha de ser quitada;"),
            BibleVerse(verse: 13, text: "Y ahora permanecen la fe, la esperanza, y la caridad, estas tres: empero la mayor de ellas es la caridad.")
        ],

        // MARK: - RV1909: Filipenses 4
        ChapterKey(versionId: "RV1909", bookId: 50, chapter: 4): [
            BibleVerse(verse: 4, text: "Gozaos en el Señor siempre: otra vez digo: Que os gocéis."),
            BibleVerse(verse: 5, text: "Vuestra modestia sea conocida de todos los hombres. El Señor está cerca."),
            BibleVerse(verse: 6, text: "Por nada estéis afanosos; sino sean notorias vuestras peticiones delante de Dios en toda oración y ruego, con hacimiento de gracias."),
            BibleVerse(verse: 7, text: "Y la paz de Dios, que sobrepuja todo entendimiento, guardará vuestros corazones y vuestros entendimientos en Cristo Jesús."),
            BibleVerse(verse: 8, text: "Por lo demás, hermanos, todo lo que es verdadero, todo lo honesto, todo lo justo, todo lo puro, todo lo amable, todo lo que es de buen nombre; si hay virtud alguna, si alguna alabanza, en esto pensad."),
            BibleVerse(verse: 9, text: "Lo que aprendisteis y recibisteis y oísteis y visteis en mí, esto haced; y el Dios de paz será con vosotros."),
            BibleVerse(verse: 11, text: "No lo digo en razón de indigencia, pues he aprendido á contentarme con lo que tengo."),
            BibleVerse(verse: 12, text: "Sé estar humillado, y sé tener abundancia: en todo y por todo estoy enseñado, así para hartura como para hambre, así para tener abundancia como para padecer necesidad."),
            BibleVerse(verse: 13, text: "Todo lo puedo en Cristo que me fortalece."),
            BibleVerse(verse: 19, text: "Mi Dios, pues, suplirá todo lo que os falta conforme á sus riquezas en gloria en Cristo Jesús.")
        ],

        // MARK: - RV1909: Génesis 1 (1-10)
        ChapterKey(versionId: "RV1909", bookId: 1, chapter: 1): [
            BibleVerse(verse: 1, text: "En el principio crió Dios los cielos y la tierra."),
            BibleVerse(verse: 2, text: "Y la tierra estaba desordenada y vacía, y las tinieblas estaban sobre la haz del abismo, y el Espíritu de Dios se movía sobre la haz de las aguas."),
            BibleVerse(verse: 3, text: "Y dijo Dios: Sea la luz: y fué la luz."),
            BibleVerse(verse: 4, text: "Y vió Dios que la luz era buena: y apartó Dios la luz de las tinieblas."),
            BibleVerse(verse: 5, text: "Y llamó Dios á la luz Día, y á las tinieblas llamó Noche: y fué la tarde y la mañana un día.")
        ],

        // MARK: - KJV: Psalm 23
        ChapterKey(versionId: "KJV", bookId: 19, chapter: 23): [
            BibleVerse(verse: 1, text: "The LORD is my shepherd; I shall not want."),
            BibleVerse(verse: 2, text: "He maketh me to lie down in green pastures: he leadeth me beside the still waters."),
            BibleVerse(verse: 3, text: "He restoreth my soul: he leadeth me in the paths of righteousness for his name's sake."),
            BibleVerse(verse: 4, text: "Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me."),
            BibleVerse(verse: 5, text: "Thou preparest a table before me in the presence of mine enemies: thou anointest my head with oil; my cup runneth over."),
            BibleVerse(verse: 6, text: "Surely goodness and mercy shall follow me all the days of my life: and I will dwell in the house of the LORD for ever.")
        ],

        // MARK: - KJV: Philippians 4
        ChapterKey(versionId: "KJV", bookId: 50, chapter: 4): [
            BibleVerse(verse: 4, text: "Rejoice in the Lord alway: and again I say, Rejoice."),
            BibleVerse(verse: 6, text: "Be careful for nothing; but in every thing by prayer and supplication with thanksgiving let your requests be made known unto God."),
            BibleVerse(verse: 7, text: "And the peace of God, which passeth all understanding, shall keep your hearts and minds through Christ Jesus."),
            BibleVerse(verse: 8, text: "Finally, brethren, whatsoever things are true, whatsoever things are honest, whatsoever things are just, whatsoever things are pure, whatsoever things are lovely, whatsoever things are of good report; if there be any virtue, and if there be any praise, think on these things."),
            BibleVerse(verse: 13, text: "I can do all things through Christ which strengtheneth me."),
            BibleVerse(verse: 19, text: "But my God shall supply all your need according to his riches in glory by Christ Jesus.")
        ],

        // MARK: - KJV: John 3 (16-18)
        ChapterKey(versionId: "KJV", bookId: 43, chapter: 3): [
            BibleVerse(verse: 16, text: "For God so loved the world, that he gave his only begotten Son, that whosoever believeth in him should not perish, but have everlasting life."),
            BibleVerse(verse: 17, text: "For God sent not his Son into the world to condemn the world; but that the world through him might be saved."),
            BibleVerse(verse: 18, text: "He that believeth on him is not condemned: but he that believeth not is condemned already, because he hath not believed in the name of the only begotten Son of God.")
        ]
    ]
}
