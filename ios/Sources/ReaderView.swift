import SwiftUI
import PDFKit
import UIKit

struct ReaderView: View {
    let book: Book
    @Environment(\.dismiss) private var dismiss
    @State private var page = 0
    @State private var answers: [Int: Int] = [:]
    @State private var showPDF = false
    @AccessibilityFocusState private var pageFocused: Bool

    private var isQuiz: Bool { page == book.pages.count - 1 && book.quiz != nil }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Button("Close") { dismiss() }.buttonStyle(ShelfButtonStyle())
                Spacer(minLength: 0)
                Text(book.title)
                    .font(nunito(19, bold: true, relativeTo: .headline))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button("PDF") { showPDF = true }
                    .buttonStyle(ShelfButtonStyle())
                    .accessibilityLabel("Open PDF")
            }
            .padding(.horizontal, 16).padding(.vertical, 11)
            .background(Palette.header)
            Divider().overlay(Palette.line)
            if isQuiz, let quiz = book.quiz {
                ScrollView {
                    QuizView(quiz: quiz, answers: $answers)
                        .frame(maxWidth: 650)
                        .padding(18)
                        .frame(maxWidth: .infinity)
                }
                .frame(maxHeight: .infinity)
            } else {
                GeometryReader { frame in
                    BookArtwork(path: book.pages[page].file)
                        .frame(width: max(0, frame.size.width - 24), height: max(0, frame.size.height - 24))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .accessibilityLabel(book.pages[page].text)
                        .accessibilityFocused($pageFocused)
                        .contentShape(Rectangle())
                        .gesture(DragGesture(minimumDistance: 40)
                            .onEnded { value in
                                let dx = value.translation.width
                                let dy = value.translation.height
                                if abs(dx) > 54 && abs(dx) > abs(dy) * 1.5 { move(dx < 0 ? 1 : -1) }
                            })
                }
            }
            Divider().overlay(Palette.line)
            HStack {
                Button("Back") { move(-1) }.buttonStyle(ShelfButtonStyle())
                    .disabled(page == 0).opacity(page == 0 ? 0.5 : 1)
                Spacer()
                Text("\(page + 1) of \(book.pages.count)")
                    .font(nunito(16, bold: true))
                    .accessibilityLabel("Page \(page + 1) of \(book.pages.count)")
                Spacer()
                Button(page == book.pages.count - 1 ? "Done" : "Next") {
                    if page == book.pages.count - 1 { dismiss() } else { move(1) }
                }
                .buttonStyle(ShelfButtonStyle(primary: true))
            }
            .padding(.horizontal, 16).padding(.vertical, 15)
            .background(Palette.header)
        }
        .foregroundColor(Palette.ink)
        .background(Palette.reader.ignoresSafeArea())
        .sheet(isPresented: $showPDF) {
            if let url = try? resourceURL(book.pdf) {
                PDFPreview(title: book.title, url: url)
            } else {
                Text("PDF unavailable").padding()
            }
        }
    }

    private func move(_ amount: Int) {
        let target = page + amount
        guard book.pages.indices.contains(target) else { return }
        page = target
        pageFocused = !isQuiz
    }
}

struct QuizView: View {
    let quiz: Quiz
    @Binding var answers: [Int: Int]

    var body: some View {
        VStack(alignment: .leading, spacing: 17) {
            Text("Talk about the story")
                .font(nunito(30, bold: true, relativeTo: .title))
                .accessibilityAddTraits(.isHeader)
            ForEach(quiz.questions.indices, id: \.self) { index in
                let question = quiz.questions[index]
                VStack(alignment: .leading, spacing: 8) {
                    Text(question.text).font(nunito(18, bold: true))
                    ForEach(question.choices.indices, id: \.self) { choice in
                        let picked = answers[index] == choice
                        let correct = choice == question.correct
                        Button { answers[index] = choice } label: {
                            Text(question.choices[choice])
                                .font(nunito(16, bold: true))
                                .multilineTextAlignment(.leading)
                                .padding(.horizontal, 12)
                                .frame(minHeight: 44)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .foregroundColor(picked ? (correct ? Color(hex: 0x225d3a) : Color(hex: 0x735122)) : Color(hex: 0x422865))
                                .background(picked ? (correct ? Color(hex: 0xdcefe3) : Color(hex: 0xffecce)) : Palette.reader)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(picked ? .isSelected : [])
                    }
                    if let chosen = answers[index] {
                        Text(chosen == question.correct ? "That’s right!" : "Try again.")
                            .font(nunito(16, bold: true))
                            .accessibilityAddTraits(.updatesFrequently)
                    }
                }
            }
            Text("Sound it out").font(nunito(23, bold: true, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 9)], alignment: .leading, spacing: 9) {
                ForEach(quiz.words, id: \.self) { word in
                    Text(word).font(nunito(20, bold: true))
                        .padding(.vertical, 5).padding(.horizontal, 12)
                        .frame(maxWidth: .infinity)
                        .background(Color(hex: 0xe6f1e9), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            Text("Say each sound, then blend. Try \(quiz.blend.joined(separator: " / ")) to make \(quiz.blend.joined()).")
                .font(nunito(17))
        }
        .foregroundColor(Color(hex: 0x21352d))
        .padding(22)
        .background(Color(hex: 0xfffcf5), in: RoundedRectangle(cornerRadius: 22))
        .shadow(color: Palette.purple.opacity(0.10), radius: 10, y: 4)
    }
}

struct PDFPreview: View {
    let title: String
    let url: URL
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PDFDocumentView(url: url)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } }
                    ToolbarItem(placement: .primaryAction) { ShareLink(item: url) }
                }
        }
        .tint(Palette.purple)
    }
}

struct PDFDocumentView: UIViewRepresentable {
    let url: URL
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.document = PDFDocument(url: url)
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        return view
    }
    func updateUIView(_ view: PDFView, context: Context) {}
}
