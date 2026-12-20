import SwiftUI

@main
struct LittleBookshelfApp: App {
    private let catalog = try? ShelfCatalog.load()
    var body: some Scene {
        WindowGroup {
            Group {
                if let catalog {
                    ShelfView(catalog: catalog)
                } else {
                    VStack(spacing: 16) {
                        Image(systemName: "book.closed")
                            .font(.system(size: 50))
                        Text("The bookshelf could not be loaded.").font(nunito(20, bold: true))
                        Text("Please reinstall the app.").font(nunito(16))
                    }
                    .padding(24)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Palette.canvas)
                }
            }
            .foregroundColor(Palette.ink)
            .preferredColorScheme(.light)
        }
    }
}
