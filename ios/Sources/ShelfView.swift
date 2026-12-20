import SwiftUI

struct ShelfView: View {
    let catalog: ShelfCatalog
    @State private var selectedCollection = ""
    @State private var activeBook: Book?

    private var filtered: [Book] {
        catalog.books.filter { selectedCollection.isEmpty || $0.collection == selectedCollection }
    }
    private var featured: [Book] {
        ["dot-and-the-moon-rock", "pip-in-a-pan", "finn-and-the-lost-shell"]
            .compactMap { id in catalog.books.first { $0.id == id } }
    }

    var body: some View {
        GeometryReader { geometry in
            let narrow = geometry.size.width <= 650
            let margin: CGFloat = narrow ? 16 : 24
            let width = min(1120, geometry.size.width - 2 * margin)
            ScrollViewReader { scroll in
                VStack(spacing: 0) {
                    header(narrow: narrow, scroll: scroll)
                    ScrollView {
                        VStack(alignment: .leading, spacing: narrow ? 30 : 42) {
                            feature(narrow: narrow, width: width, scroll: scroll)
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Collections").font(nunito(narrow ? 32 : 42, bold: true, relativeTo: .title))
                                    .tracking(-1.4)
                                    .accessibilityAddTraits(.isHeader)
                                filters
                                LazyVGrid(columns: gridColumns(width: width, narrow: narrow),
                                          alignment: .leading, spacing: narrow ? 12 : 22) {
                                    ForEach(filtered) { book in
                                        bookCard(book, narrow: narrow)
                                    }
                                }
                            }
                            .id("collections")
                        }
                        .frame(width: width)
                        .padding(.top, narrow ? 19 : 32)
                        .padding(.bottom, 48)
                        .frame(maxWidth: .infinity)
                    }
                    .background(Palette.canvas)
                }
            }
        }
        .background(Palette.canvas.ignoresSafeArea())
        .fullScreenCover(item: $activeBook) { book in
            ReaderView(book: book)
        }
    }

    private func header(narrow: Bool, scroll: ScrollViewProxy) -> some View {
        HStack(spacing: 10) {
            Button {
                selectedCollection = ""
                withAnimation { scroll.scrollTo("featured", anchor: .top) }
            } label: {
                HStack(spacing: 10) {
                    Image("Brand").resizable().frame(width: narrow ? 36 : 43, height: narrow ? 36 : 43)
                    Text("The Little Bookshelf")
                        .font(nunito(narrow ? 17 : 20, bold: true))
                        .multilineTextAlignment(.leading)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("The Little Bookshelf home")
            Spacer(minLength: 8)
            Button {
                withAnimation { scroll.scrollTo("collections", anchor: .top) }
            } label: {
                Text("Collections").font(nunito(narrow ? 14 : 16, bold: true))
                    .padding(.horizontal, narrow ? 13 : 16)
                    .frame(minHeight: 44)
                    .background(Color(hex: 0xf0e8ff), in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: 1120)
        .padding(.horizontal, narrow ? 16 : 24)
        .frame(minHeight: narrow ? 68 : 83)
        .background(Palette.header.ignoresSafeArea(edges: .top))
        .overlay(alignment: .bottom) { Rectangle().fill(Palette.line).frame(height: 1) }
    }

    private func feature(narrow: Bool, width: CGFloat, scroll: ScrollViewProxy) -> some View {
        Group {
            if narrow {
                VStack(spacing: 0) {
                    heroText(narrow: true, scroll: scroll)
                        .padding(.top, 26).padding(.horizontal, 22)
                    heroBooks(width: width, narrow: true)
                        .padding(.top, 27).padding(.bottom, 31)
                }
            } else {
                HStack(spacing: 0) {
                    heroText(narrow: false, scroll: scroll)
                        .frame(width: width * 0.40, alignment: .leading)
                        .padding(.leading, 38)
                    heroBooks(width: width * 0.55, narrow: false)
                }
                .frame(minHeight: 358)
            }
        }
        .frame(maxWidth: .infinity)
        .background(LinearGradient(colors: [Color(hex: 0xeee4ff), Color(hex: 0xe2d0ff)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: narrow ? 26 : 36))
        .id("featured")
    }

    private func heroText(narrow: Bool, scroll: ScrollViewProxy) -> some View {
        VStack(alignment: narrow ? .center : .leading, spacing: 13) {
            Text("Pick a book")
                .font(nunito(narrow ? 49 : 70, bold: true, relativeTo: .largeTitle))
                .tracking(narrow ? -3 : -4.5)
                .lineSpacing(-3)
                .accessibilityAddTraits(.isHeader)
            Text("Read a story, sound out words, and try a little quiz.")
                .font(nunito(narrow ? 18 : 21))
                .foregroundColor(Color(hex: 0x503d67))
                .multilineTextAlignment(narrow ? .center : .leading)
            Button {
                withAnimation { scroll.scrollTo("collections", anchor: .top) }
            } label: {
                Text("See all books")
                    .font(nunito(18, bold: true))
                    .padding(.horizontal, 9)
                    .frame(minHeight: 55)
            }
            .buttonStyle(ShelfButtonStyle(primary: true))
        }
    }

    private func heroBooks(width: CGFloat, narrow: Bool) -> some View {
        let coverWidth = min(narrow ? 125 : 164, width * (narrow ? 0.25 : 0.28))
        return ZStack {
            Ellipse().fill(Color(hex: 0xad88ed).opacity(0.48))
                .frame(width: width * 0.7, height: coverWidth * 0.9)
            HStack(spacing: narrow ? 8 : 13) {
                ForEach(Array(featured.enumerated()), id: \.element.id) { index, book in
                    Button { activeBook = book } label: {
                        BookArtwork(path: book.pages[0].file)
                            .frame(width: coverWidth)
                            .clipShape(RoundedRectangle(cornerRadius: 7))
                            .shadow(color: Color(hex: 0x75529e), radius: 0, x: 4, y: 6)
                            .shadow(color: Palette.purple.opacity(0.25), radius: 8, y: 8)
                            .rotationEffect(.degrees(index == 0 ? -10 : index == 2 ? 10 : 0))
                            .offset(y: index == 1 ? -8 : 10)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open \(book.title)")
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var filters: some View {
        let all = [BookCollection(id: "", title: "All books")] + catalog.collections
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: 9) { ForEach(all) { filter($0) } }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 9) { filter(all[0]); if all.count > 1 { filter(all[1]) } }
                HStack(spacing: 9) { ForEach(Array(all.dropFirst(2))) { filter($0) } }
            }
        }
        .padding(.bottom, 10)
    }

    private func filter(_ collection: BookCollection) -> some View {
        let selected = selectedCollection == collection.id
        return Button { selectedCollection = collection.id } label: {
            Text(collection.title)
                .font(nunito(16, bold: true))
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .foregroundColor(selected ? .white : Palette.ink)
                .background(selected ? Palette.purple : .white, in: Capsule())
                .overlay { Capsule().stroke(selected ? Palette.purple : Palette.line, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }

    private func gridColumns(width: CGFloat, narrow: Bool) -> [GridItem] {
        let count = narrow ? (width < 313 ? 1 : 2) : max(2, Int((width + 22) / 232))
        return Array(repeating: GridItem(.flexible(), spacing: narrow ? 12 : 22, alignment: .top), count: count)
    }

    private func bookCard(_ book: Book, narrow: Bool) -> some View {
        let color = book.collection == "out-and-about" ? Color(hex: 0xe3f2e8) :
            book.collection == "at-home" ? Color(hex: 0xfff0d4) : Color(hex: 0xf1e9ff)
        return VStack(alignment: .leading, spacing: 0) {
            Button { activeBook = book } label: {
                BookArtwork(path: book.pages[0].file)
                    .frame(maxWidth: narrow ? 105 : 132)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .shadow(color: Color(hex: 0xaa92cb), radius: 0, x: 4, y: 5)
                    .padding(narrow ? 14 : 19)
                    .frame(maxWidth: .infinity)
                    .background(color)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Read \(book.title)")
            VStack(alignment: .leading, spacing: 5) {
                Text(catalog.collections.first { $0.id == book.collection }?.title ?? "")
                    .font(nunito(14, bold: true)).foregroundColor(Palette.purple)
                Text(book.title)
                    .font(nunito(narrow ? 17 : 19, bold: true))
                    .lineLimit(3)
                    .frame(minHeight: narrow ? 44 : 32, alignment: .topLeading)
                    .accessibilityAddTraits(.isHeader)
                Button { activeBook = book } label: {
                    Text("Read book").frame(maxWidth: .infinity)
                }
                .buttonStyle(ShelfButtonStyle())
                .accessibilityLabel("Read \(book.title)")
            }
            .padding(narrow ? 12 : 19)
        }
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .overlay { RoundedRectangle(cornerRadius: 24).stroke(Palette.line, lineWidth: 1) }
    }
}
