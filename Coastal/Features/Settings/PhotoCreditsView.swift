import SwiftUI

struct PhotoCredit: Identifiable {
    let photoName: String
    let subject: String
    let author: String
    let license: String
    let page: URL

    var id: String { photoName }

    static let all: [PhotoCredit] = [
        PhotoCredit(photoName: "loggerhead-1", subject: "Loggerhead Sea Turtle", author: "U.S. Fish and Wildlife Service", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Female_loggerhead_sea_turtle_caretta_caretta.jpg")!),
        PhotoCredit(photoName: "green-turtle-1", subject: "Green Sea Turtle", author: "James Watt/NOAA", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Green_Sea_Turtle_(43781715354).jpg")!),
        PhotoCredit(photoName: "leatherback-1", subject: "Leatherback Sea Turtle", author: "Al Woodson/USFWS", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Leatherback_sea_turtle_on_the_beach_Tinglar_(5839996429).jpg")!),
        PhotoCredit(photoName: "manatee-1", subject: "West Indian Manatee", author: "Keith Ramos/USFWS", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Florida_Manatee_FWS_19.jpg")!),
        PhotoCredit(photoName: "dolphin-1", subject: "Bottlenose Dolphin", author: "NASA", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Tursiops_truncatus_01.jpg")!),
        PhotoCredit(photoName: "brown-pelican-1", subject: "Brown Pelican", author: "Judy Gallagher", license: "CC BY 2.0, cropped",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Brown_Pelican_-_Pelecanus_occidentalis,_Biscayne_National_Park,_Homestead,_Florida_(40348544472).jpg")!),
        PhotoCredit(photoName: "staghorn-1", subject: "Staghorn Coral", author: "Greg McFall/NOAA", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:FKNMS_staghorn_coral_(48770939486).jpg")!),
        PhotoCredit(photoName: "elkhorn-1", subject: "Elkhorn Coral", author: "NOAA's National Ocean Service", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Transplanted_and_thriving_elkhorn_coral_near_Vega_Baja,_Puerto_Rico.jpg")!),
        PhotoCredit(photoName: "lionfish-1", subject: "Red Lionfish", author: "Julie Bedford/NOAA", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Reef4422_(9714793899).jpg")!),
        PhotoCredit(photoName: "man-o-war-1", subject: "Portuguese Man o' War", author: "Islands in the Sea 2002, NOAA/OER", license: "Public domain, cropped",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Portuguese_Man-O-War_(Physalia_physalis).jpg")!),
        PhotoCredit(photoName: "stingray-1", subject: "Southern Stingray", author: "Brandi Noble, NOAA/NMFS/SEFSC", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Dasyatis_americana_NOAA.jpg")!),
        PhotoCredit(photoName: "sawfish-1", subject: "Smalltooth Sawfish", author: "Everglades National Park (NPS)", license: "Public domain",
                    page: URL(string: "https://commons.wikimedia.org/wiki/File:Sawfish,_NPSPhoto_(9250000652).jpg")!)
    ]
}

struct PhotoCreditsView: View {
    var body: some View {
        List(PhotoCredit.all) { credit in
            Link(destination: credit.page) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(credit.subject).foregroundStyle(Color.primary)
                    Text("\(credit.author) · \(credit.license)")
                        .font(AppFont.caption).foregroundStyle(Color.secondary)
                }
            }
        }
        .navigationTitle("Photo credits")
        .navigationBarTitleDisplayMode(.inline)
    }
}
