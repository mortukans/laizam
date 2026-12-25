// Generated from the prototype. ALL EVENTS ARE SYNTHETIC DEMO CONTENT. Replace with the API layer.
import Foundation

struct Category: Identifiable, Hashable {
    let id: String
    let names: [String]
    let symbol: String
}

struct City: Identifiable, Hashable {
    let id: String
    let name: String
    let lat: Double
    let lon: Double
}

enum Demo {
    static let categories: [Category] = [
        Category(id: "music", names: ["Mūzika", "Music", "Музыка"], symbol: "music.note"),
        Category(id: "theatre", names: ["Teātris", "Theatre", "Театр"], symbol: "theatermasks"),
        Category(id: "comedy", names: ["Komēdija", "Comedy", "Комедия"], symbol: "mic"),
        Category(id: "art", names: ["Māksla", "Art", "Искусство"], symbol: "paintpalette"),
        Category(id: "cinema", names: ["Kino", "Cinema", "Кино"], symbol: "film"),
        Category(id: "festival", names: ["Festivāli", "Festivals", "Фестивали"], symbol: "flag"),
        Category(id: "party", names: ["Ballītes", "Parties", "Вечеринки"], symbol: "sparkles"),
        Category(id: "market", names: ["Tirdziņi", "Markets", "Ярмарки"], symbol: "basket"),
        Category(id: "family", names: ["Ģimenēm", "Family", "Для семьи"], symbol: "balloon"),
        Category(id: "sport", names: ["Sports", "Sport", "Спорт"], symbol: "sportscourt"),
        Category(id: "nature", names: ["Daba un pārgājieni", "Nature & hikes", "Природа и походы"], symbol: "mountain.2"),
        Category(id: "food", names: ["Ēdiens un dzērieni", "Food & drink", "Еда и напитки"], symbol: "fork.knife"),
        Category(id: "workshop", names: ["Meistarklases", "Workshops", "Мастер-классы"], symbol: "pencil.and.ruler"),
        Category(id: "biz", names: ["Bizness un tīklošanās", "Business & networking", "Бизнес и нетворкинг"], symbol: "briefcase"),
        Category(id: "other", names: ["Citi", "Other", "Другое"], symbol: "ellipsis"),
    ]

    static let cities: [City] = [
        City(id: "riga", name: "Rīga", lat: 56.95, lon: 24.11),
        City(id: "liepaja", name: "Liepāja", lat: 56.51, lon: 21.01),
        City(id: "daugavpils", name: "Daugavpils", lat: 55.87, lon: 26.54),
        City(id: "jelgava", name: "Jelgava", lat: 56.65, lon: 23.72),
        City(id: "jurmala", name: "Jūrmala", lat: 56.97, lon: 23.77),
        City(id: "ventspils", name: "Ventspils", lat: 57.39, lon: 21.56),
        City(id: "valmiera", name: "Valmiera", lat: 57.54, lon: 25.42),
        City(id: "cesis", name: "Cēsis", lat: 57.31, lon: 25.27),
        City(id: "sigulda", name: "Sigulda", lat: 57.15, lon: 24.85),
        City(id: "kuldiga", name: "Kuldīga", lat: 56.97, lon: 21.97),
        City(id: "rezekne", name: "Rēzekne", lat: 56.51, lon: 27.33),
    ]

    static let nearby: [String: [String]] = ["rezekne": ["daugavpils"], "kuldiga": ["ventspils", "liepaja"], "sigulda": ["cesis", "riga"], "jelgava": ["riga", "jurmala"]]

    static let subcategories: [String: [String]] = ["music": ["Džezs", "Roks", "Klasiskā mūzika", "Elektroniskā mūzika", "Akustika"]]

    /// For decoration (welcome collage, V1.1 widget preview) when the app shows the real feed.
    static let samples = events()

    /// Dates are offsets from today so the demo always has content.
    static func events() -> [Event] {
        let d = DateKit.day
        let nw = DateKit.nextWeek
        return [
            Event(id: "e02", title: "Ziemassvētku tirdziņš Doma laukumā",
                  short: "Amatnieku darbi, karstie dzērieni un dzīvā mūzika.",
                  desc: "Piemēra apraksts DEMO pasākumam. Tirdziņā satiekas vietējie amatnieki un mājražotāji; laukumā skan dzīvā mūzika, un ir silti dzērieni. Šis teksts ir sintētisks un neapraksta reālu notikumu.",
                  cats: ["market", "family"], sub: nil, city: "riga", venue: "Doma laukums", addr: "Piemēra adrese 1, Rīga", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(0), until: nil, start: "11:00", end: "20:00", precision: .exact)],
                  price: Price(type: .free, min: nil, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: true, outdoor: false, limited: false,
                  org: "Piemēra organizators", verifiedDaysAgo: 2, poster: "poster_e02", portrait: false, bg: "#12355B", fg: "#FFF7EC", accent: "#FFD23F"),
            Event(id: "e01", title: "Džeza vakars Vecrīgā",
                  short: "Vakars ar dzīvo mūziku un improvizāciju.",
                  desc: "Piemēra apraksts, nevis reāli verificēts pasākums. Kvartets spēlē džeza standartus un oriģinālkompozīcijas divās daļās ar starpbrīdi.",
                  cats: ["music"], sub: "Džezs", city: "riga", venue: "Piemēra koncertvieta", addr: "Piemēra adrese 7, Rīga", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(0), until: nil, start: "20:00", end: nil, precision: .exact)],
                  price: Price(type: .from, min: 12, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra organizators", verifiedDaysAgo: 1, poster: "poster_e01", portrait: true, bg: "#1A1333", fg: "#FFD23F", accent: "#FF5A1F"),
            Event(id: "e03", title: "Izrāde “Trīs māsas un jūra”",
                  short: "Liepājas trupas iestudējums trīs seansos.",
                  desc: "Piemēra apraksts DEMO izrādei. Viena izrāde, trīs seansi; izvēlies sev ērtāko laiku. Teksts ir sintētisks.",
                  cats: ["theatre"], sub: nil, city: "liepaja", venue: "Piemēra teātris", addr: "Piemēra iela 3, Liepāja", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: nw(4), until: nil, start: "19:00", end: "21:30", precision: .exact),
                             EventSession(id: "s2", date: nw(5), until: nil, start: "14:00", end: "16:30", precision: .exact),
                             EventSession(id: "s3", date: nw(5), until: nil, start: "19:00", end: "21:30", precision: .exact)],
                  price: Price(type: .range, min: 15, max: 35), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra teātris", verifiedDaysAgo: 3, poster: "poster_e03", portrait: true, bg: "#B3122F", fg: "#FFF7EC", accent: "#1A1333"),
            Event(id: "e04", title: "Ziemas pārgājiens Gaujas senlejā",
                  short: "12 km gida pavadībā, starts pie stacijas.",
                  desc: "Piemēra apraksts DEMO pārgājienam. Maršruts pa meža takām; līdzi ņem siltu dzērienu un ērtus apavus.",
                  cats: ["nature"], sub: nil, city: "sigulda", venue: "Starts: Siguldas stacija", addr: "Piemēra adrese, Sigulda", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(1), until: nil, start: "10:00", end: "15:00", precision: .exact)],
                  price: Price(type: .free, min: nil, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: true, limited: false,
                  org: "Piemēra pārgājienu klubs", verifiedDaysAgo: 2, poster: "poster_e04", portrait: false, bg: "#DFF3E4", fg: "#14241C", accent: "#0E7A4F"),
            Event(id: "e07", title: "Stand-up vakars “Pirmdiena galvā”",
                  short: "Četri komiķi, viens mikrofons.",
                  desc: "Piemēra apraksts DEMO stand-up vakaram. Ieeja no 18 gadu vecuma.",
                  cats: ["comedy"], sub: nil, city: "riga", venue: "Piemēra klubs", addr: "Piemēra adrese 12, Rīga", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(0), until: nil, start: "19:30", end: nil, precision: .exact)],
                  price: Price(type: .from, min: 10, max: nil), status: .scheduled, wasDate: nil, age: "18+", kids: false, outdoor: false, limited: false,
                  org: "Piemēra organizators", verifiedDaysAgo: 1, poster: "poster_e07", portrait: true, bg: "#FFD23F", fg: "#1A1333", accent: "#FF5A1F"),
            Event(id: "e06", title: "Leļļu rīts “Rūķu darbnīca”",
                  short: "Izrāde un radošā darbnīca bērniem no 3 gadiem.",
                  desc: "Piemēra apraksts DEMO bērnu pasākumam. Pēc izrādes bērni kopā ar vecākiem gatavo savu lelli.",
                  cats: ["family", "theatre"], sub: nil, city: "jelgava", venue: "Piemēra kultūras nams", addr: "Piemēra adrese 5, Jelgava", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(1), until: nil, start: "11:00", end: "12:30", precision: .exact)],
                  price: Price(type: .fixed, min: 5, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: true, outdoor: false, limited: false,
                  org: "Piemēra kultūras nams", verifiedDaysAgo: 4, poster: "poster_e06", portrait: false, bg: "#FFE9D6", fg: "#1A1333", accent: "#5B3DF5"),
            Event(id: "e05", title: "Keramikas meistarklase iesācējiem",
                  short: "Izveido savu krūzi divās stundās.",
                  desc: "Piemēra apraksts DEMO meistarklasei. Materiāli iekļauti cenā. Vietu skaits demo datos norādīts kā ierobežots.",
                  cats: ["workshop", "art"], sub: nil, city: "cesis", venue: "Piemēra darbnīca", addr: "Piemēra adrese 9, Cēsis", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(3), until: nil, start: "18:00", end: "20:00", precision: .exact)],
                  price: Price(type: .fixed, min: 18, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: true,
                  org: "Piemēra darbnīca", verifiedDaysAgo: 2, poster: "poster_e05", portrait: true, bg: "#F4E3D0", fg: "#5A2A12", accent: "#C2410C"),
            Event(id: "e11", title: "Akustiskais vakars pie kamīna",
                  short: "Dziesmas un stāsti nelielā zālē.",
                  desc: "Piemēra apraksts DEMO koncertam. Avots cenu nenorāda, tāpēc lietotne to neizdomā.",
                  cats: ["music"], sub: "Akustika", city: "valmiera", venue: "Piemēra kafejnīca", addr: "Piemēra adrese 2, Valmiera", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(2), until: nil, start: "19:00", end: nil, precision: .exact)],
                  price: Price(type: .unknown, min: nil, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra organizators", verifiedDaysAgo: nil, poster: "poster_e11", portrait: false, bg: "#2B1D3F", fg: "#FFE9D6", accent: "#FF5A1F"),
            Event(id: "e08", title: "Izstāde “Jūra bez krasta”",
                  short: "Laikmetīgās glezniecības izstāde visu mēnesi.",
                  desc: "Piemēra apraksts DEMO izstādei. Avots norāda tikai norises periodu, bet ne darba laiku.",
                  cats: ["art"], sub: nil, city: "ventspils", venue: "Piemēra galerija", addr: "Piemēra adrese 4, Ventspils", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(0), until: d(30), start: nil, end: nil, precision: .dateOnly)],
                  price: Price(type: .fixed, min: 4, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra galerija", verifiedDaysAgo: 5, poster: "poster_e08", portrait: true, bg: "#E3ECFF", fg: "#12355B", accent: "#1F4FCC"),
            Event(id: "e14", title: "Elektroniskās mūzikas nakts “Zemfrekvence”",
                  short: "Trīs dīdžeji, viena deju zāle.",
                  desc: "Piemēra apraksts DEMO pasākumam ar statusu “pārcelts”. Iepriekšējais datums vairs nav spēkā.",
                  cats: ["party", "music"], sub: "Elektroniskā mūzika", city: "riga", venue: "Piemēra klubs", addr: "Piemēra adrese 20, Rīga", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(9), until: nil, start: "22:00", end: nil, precision: .exact)],
                  price: Price(type: .from, min: 15, max: nil), status: .postponed, wasDate: d(2), age: "18+", kids: false, outdoor: false, limited: false,
                  org: "Piemēra organizators", verifiedDaysAgo: 0, poster: "poster_e14", portrait: true, bg: "#0D0B1A", fg: "#C6F432", accent: "#8B5CFF"),
            Event(id: "e09", title: "Basketbola spēle: Daugavpils pret Valmieru",
                  short: "Reģionālās līgas mājas spēle.",
                  desc: "Piemēra apraksts DEMO sporta notikumam. Komandu nosaukumi ir izdomāti prototipa vajadzībām.",
                  cats: ["sport"], sub: nil, city: "daugavpils", venue: "Piemēra sporta halle", addr: "Piemēra adrese 15, Daugavpils", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(4), until: nil, start: "18:30", end: "20:30", precision: .exact)],
                  price: Price(type: .from, min: 8, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: true, outdoor: false, limited: false,
                  org: "Piemēra sporta klubs", verifiedDaysAgo: 3, poster: "poster_e09", portrait: false, bg: "#FF5A1F", fg: "#1A1333", accent: "#FFF7EC"),
            Event(id: "e10", title: "Jūras velšu brančs pie pludmales",
                  short: "Šefpavāra piecu ēdienu brančs.",
                  desc: "Piemēra apraksts DEMO gastronomijas notikumam. Nepieciešama iepriekšēja rezervācija.",
                  cats: ["food"], sub: nil, city: "jurmala", venue: "Piemēra restorāns", addr: "Piemēra adrese 8, Jūrmala", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(5), until: nil, start: "13:00", end: "16:00", precision: .exact)],
                  price: Price(type: .range, min: 25, max: 40), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra restorāns", verifiedDaysAgo: 6, poster: "poster_e10", portrait: false, bg: "#FFF7EC", fg: "#12355B", accent: "#FF5A1F"),
            Event(id: "e12", title: "Ziemas saulgriežu svinēšana",
                  short: "Uguns rituāli, dziesmas un bluķa vilkšana.",
                  desc: "Piemēra apraksts DEMO pasākumam. Avots norāda datumu, bet sākuma laiks vēl nav paziņots, un koordinātu nav.",
                  cats: ["festival", "family"], sub: nil, city: "kuldiga", venue: "Pilsētas parks", addr: "", hasGeo: false,
                  sessions: [EventSession(id: "s1", date: d(6), until: nil, start: nil, end: nil, precision: .tba)],
                  price: Price(type: .free, min: nil, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: true, outdoor: true, limited: false,
                  org: "Piemēra biedrība", verifiedDaysAgo: 1, poster: "poster_e12", portrait: false, bg: "#3B1E0E", fg: "#FFD23F", accent: "#FF5A1F"),
            Event(id: "e15", title: "Starptautiskais laikmetīgās dejas, kustību teātra un eksperimentālās mūzikas festivāls “Ziemas gaisma 2026”",
                  short: "Trīs dienas, piecas skatuves.",
                  desc: "Piemēra apraksts DEMO festivālam ar ļoti garu nosaukumu, lai pārbaudītu izkārtojumu. Programma un mākslinieki ir izdomāti.",
                  cats: ["festival", "theatre", "music"], sub: nil, city: "riga", venue: "Piemēra kultūras kvartāls", addr: "Piemēra adrese 30, Rīga", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(7), until: d(9), start: "12:00", end: "23:00", precision: .exact)],
                  price: Price(type: .from, min: 20, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra biedrība", verifiedDaysAgo: 2, poster: "poster_e15", portrait: true, bg: "#5B3DF5", fg: "#FFF7EC", accent: "#FFD23F"),
            Event(id: "e13", title: "Kino vakars zem klajas debess",
                  short: "Ziemas kino seanss pagalmā.",
                  desc: "Piemēra apraksts DEMO pasākumam ar statusu “atcelts”.",
                  cats: ["cinema"], sub: nil, city: "riga", venue: "Piemēra pagalms", addr: "Piemēra adrese 11, Rīga", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: d(3), until: nil, start: "18:00", end: "20:00", precision: .exact)],
                  price: Price(type: .fixed, min: 6, max: nil), status: .cancelled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra organizators", verifiedDaysAgo: 0, poster: "poster_e13", portrait: false, bg: "#1A1333", fg: "#FFF7EC", accent: "#FF5A1F"),
            Event(id: "e16", title: "Tīklošanās brokastis radošajiem",
                  short: "Īsas prezentācijas un kafija.",
                  desc: "Piemēra apraksts DEMO tīklošanās pasākumam.",
                  cats: ["biz"], sub: nil, city: "liepaja", venue: "Piemēra kopstrādes telpa", addr: "Piemēra adrese 6, Liepāja", hasGeo: true,
                  sessions: [EventSession(id: "s1", date: nw(2), until: nil, start: "08:30", end: "10:00", precision: .exact)],
                  price: Price(type: .fixed, min: 7, max: nil), status: .scheduled, wasDate: nil, age: nil, kids: false, outdoor: false, limited: false,
                  org: "Piemēra kopiena", verifiedDaysAgo: 2, poster: "poster_e16", portrait: false, bg: "#FFD23F", fg: "#1A1333", accent: "#5B3DF5"),
        ]
    }
}
