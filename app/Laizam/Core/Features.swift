/// v1 product switches (design review round 1).
enum Features {
    /// Location permission + "Izmantot manu atrašanās vietu" — V1.1.
    static let location = false
    /// Izpētīt Saraksts / Karte switch — off until venues have real coordinates
    /// (city centres on a map look like real venue pins).
    static let mapView = false
    /// UI sounds — ship without the placeholder system tick.
    static let sounds = false
}
