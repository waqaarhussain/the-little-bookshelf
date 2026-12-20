import SwiftUI
import UIKit

struct ShelfCatalog: Decodable {
    let collections: [BookCollection]
    let books: [Book]
    static func load() throws -> ShelfCatalog {
        let url = try resourceURL("catalog.json")
        return try JSONDecoder().decode(ShelfCatalog.self, from: Data(contentsOf: url))
    }
}

struct BookCollection: Decodable, Identifiable {
    let id: String
    let title: String
}

struct Book: Decodable, Identifiable {
    let id: String
    let title: String
    let description: String
    let collection: String
    let pdf: String
    let pages: [BookPage]
    let quiz: Quiz?
}

struct BookPage: Decodable {
    let file: String
    let text: String
}

struct Quiz: Decodable {
    let questions: [Question]
    let words: [String]
    let blend: [String]
}

struct Question: Decodable {
    let text: String
    let choices: [String]
    let correct: Int

    init(from decoder: Decoder) throws {
        var container = try decoder.unkeyedContainer()
        text = try container.decode(String.self)
        choices = try container.decode([String].self)
        correct = try container.decode(Int.self)
    }
}

enum ResourceError: Error { case missing }
func resourceURL(_ path: String) throws -> URL {
    guard let base = Bundle.main.resourceURL,
          let clean = path.split(separator: "?", maxSplits: 1).first,
          !clean.contains("..") else { throw ResourceError.missing }
    let url = base.appendingPathComponent("Resources").appendingPathComponent(String(clean))
    guard FileManager.default.fileExists(atPath: url.path) else { throw ResourceError.missing }
    return url
}

struct BookArtwork: View {
    let path: String
    var body: some View {
        if let url = try? resourceURL(path),
           let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image).resizable().aspectRatio(contentMode: .fit)
        } else {
            ZStack {
                RoundedRectangle(cornerRadius: 7).fill(Palette.lavender)
                Image(systemName: "book.closed").font(.largeTitle).foregroundColor(Palette.purple)
            }
            .aspectRatio(420.0 / 595, contentMode: .fit)
        }
    }
}

enum Palette {
    static let canvas = Color(hex: 0xf7f5ff)
    static let ink = Color(hex: 0x2c1945)
    static let muted = Color(hex: 0x594b69)
    static let purple = Color(hex: 0x512c8e)
    static let lavender = Color(hex: 0xe9ddff)
    static let yellow = Color(hex: 0xffd971)
    static let line = Color(hex: 0xe3d8f1)
    static let header = Color(hex: 0xfdfbff)
    static let secondary = Color(hex: 0xeee5ff)
    static let reader = Color(hex: 0xf4edff)
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 255) / 255,
                  green: Double((hex >> 8) & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
}

func nunito(_ size: CGFloat, bold: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
    .custom(bold ? "Nunito-Bold" : "Nunito-Regular", size: size, relativeTo: style)
}

struct ShelfButtonStyle: ButtonStyle {
    var primary = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(nunito(16, bold: true))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 16)
            .frame(minHeight: 48)
            .foregroundColor(primary ? Palette.ink : Color(hex: 0x3e236d))
            .background(primary ? Palette.yellow : Palette.secondary)
            .clipShape(RoundedRectangle(cornerRadius: 15))
            .shadow(color: primary ? Color(hex: 0xc89534) : .clear, radius: 0, y: 3)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// Wraps native controls in the same compact rows as the original bookshelf.
struct WrapLayout: Layout {
    var spacing: CGFloat = 9

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = arrange(bounds.width, subviews)
        for (index, rect) in result.rects.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + rect.minX, y: bounds.minY + rect.minY),
                                  anchor: .topLeading,
                                  proposal: ProposedViewSize(width: rect.width, height: rect.height))
        }
    }

    private func arrange(_ limit: CGFloat, _ subviews: Subviews) -> (size: CGSize, rects: [CGRect]) {
        var rects: [CGRect] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var usedWidth: CGFloat = 0
        for subview in subviews {
            let ideal = subview.sizeThatFits(.unspecified)
            let width = min(ideal.width, limit)
            let size = subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
            if x > 0 && x + size.width > limit {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            rects.append(CGRect(x: x, y: y, width: size.width, height: size.height))
            usedWidth = max(usedWidth, x + size.width)
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        return (CGSize(width: usedWidth, height: y + rowHeight), rects)
    }
}
