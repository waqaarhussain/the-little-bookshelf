"use strict";

const { books, collections } = window.shelfCatalog;
const collectionTitles = new Map(collections.map(({ id, title }) => [id, title]));
const byId = (id) => document.getElementById(id);
const reader = byId("reader");
const readerImage = byId("reader-image");
const previous = byId("previous");
const next = byId("next");
const quizPanel = byId("reader-quiz");
const stage = byId("stage");
let activeBook;
let pageIndex = 0;
let selectedCollection = "";
let swipeStart;
let quizAnswers = [];

function showPage() {
  const { pages } = activeBook;
  const page = pages[pageIndex];
  const isQuiz = pageIndex === pages.length - 1 && Boolean(activeBook.quiz);
  readerImage.hidden = isQuiz;
  quizPanel.hidden = !isQuiz;
  stage.classList.toggle("quiz-stage", isQuiz);
  stage.scrollTop = 0;
  if (isQuiz) {
    renderQuiz(activeBook.quiz);
    if (reader.open) byId("quiz-title").focus();
  } else {
    readerImage.src = page.file;
    readerImage.alt = page.text;
  }
  previous.disabled = pageIndex === 0;
  next.textContent = pageIndex === pages.length - 1 ? "Done" : "Next";
  byId("page-count").textContent = `${pageIndex + 1} of ${pages.length}`;
  const upcoming = pages[pageIndex + 1];
  if (upcoming && !(activeBook.quiz && pageIndex + 1 === pages.length - 1)) {
    new Image().src = upcoming.file;
  }
}

function openBook(book) {
  activeBook = book;
  quizAnswers = [];
  pageIndex = 0;
  byId("reader-title").textContent = book.title;
  const pdf = byId("reader-pdf");
  pdf.href = book.pdf;
  pdf.download = book.pdf.split("/").at(-1);
  pdf.setAttribute("aria-label", `Download ${book.title} PDF`);
  showPage();
  reader.showModal();
  next.focus();
}

function move(amount) {
  const target = pageIndex + amount;
  if (target < 0 || target >= activeBook.pages.length) return;
  pageIndex = target;
  showPage();
}

function renderShelf() {
  const shelf = byId("shelf-grid");
  const template = byId("book-card-template");
  shelf.replaceChildren();
  for (const book of books) {
    if (selectedCollection && book.collection !== selectedCollection) continue;
    const fragment = template.content.cloneNode(true);
    fragment.querySelector(".card-collection").textContent = collectionTitles.get(book.collection) ?? "";
    fragment.querySelector("h3").textContent = book.title;
    const card = fragment.querySelector(".book-card");
    card.dataset.collection = book.collection;
    fragment.querySelector("img").src = book.pages[0].file;
    for (const button of fragment.querySelectorAll("button")) {
      button.setAttribute("aria-label", `Read ${book.title}`);
      button.addEventListener("click", () => openBook(book));
    }
    shelf.append(fragment);
  }
}

function renderQuiz({ questions, words, blend }) {
  quizPanel.replaceChildren();
  const heading = document.createElement("h3");
  heading.id = "quiz-title";
  heading.tabIndex = -1;
  heading.textContent = "Talk about the story";
  quizPanel.append(heading);

  questions.forEach(([question, choices, correct], questionIndex) => {
    const field = document.createElement("fieldset");
    const legend = document.createElement("legend");
    legend.textContent = question;
    field.append(legend);
    const options = document.createElement("div");
    options.className = "quiz-options";
    const feedback = document.createElement("p");
    feedback.className = "quiz-feedback";
    feedback.setAttribute("role", "status");
    const buttons = choices.map((choice, choiceIndex) => {
      const button = document.createElement("button");
      button.type = "button";
      button.textContent = choice;
      button.setAttribute("aria-pressed", "false");
      button.addEventListener("click", () => {
        quizAnswers[questionIndex] = choiceIndex;
        updateFeedback();
      });
      options.append(button);
      return button;
    });

    function updateFeedback() {
      const picked = quizAnswers[questionIndex];
      const gotIt = picked === correct;
      buttons.forEach((button, index) => {
        button.setAttribute("aria-pressed", String(index === picked));
        button.classList.toggle("correct", index === picked && gotIt);
        button.classList.toggle("retry", index === picked && !gotIt);
      });
      if (picked !== undefined) feedback.textContent = gotIt ? "That’s right!" : "Try again.";
    }

    updateFeedback();
    field.append(options, feedback);
    quizPanel.append(field);
  });

  const soundTitle = document.createElement("h4");
  soundTitle.textContent = "Sound it out";
  const wordList = document.createElement("ul");
  wordList.className = "sound-words";
  for (const word of words) {
    const item = document.createElement("li");
    item.textContent = word;
    wordList.append(item);
  }
  const tip = document.createElement("p");
  tip.className = "sound-tip";
  tip.textContent = `Say each sound, then blend. Try ${blend.join(" / ")} to make ${blend.join("")}.`;
  quizPanel.append(soundTitle, wordList, tip);
}

const featuredBooks = ["dot-and-the-moon-rock", "pip-in-a-pan", "finn-and-the-lost-shell"];
for (const id of featuredBooks) {
  const book = books.find((item) => item.id === id);
  if (!book) continue;
  const button = document.createElement("button");
  button.type = "button";
  button.className = "cover-button";
  button.setAttribute("aria-label", `Open ${book.title}`);
  const cover = new Image(420, 595);
  cover.src = book.pages[0].file;
  cover.alt = "";
  button.append(cover);
  button.addEventListener("click", () => openBook(book));
  byId("featured-books").append(button);
}

for (const { id, title } of [{ id: "", title: "All books" }, ...collections]) {
  const filter = document.createElement("button");
  filter.type = "button";
  filter.textContent = title;
  filter.setAttribute("aria-pressed", String(id === selectedCollection));
  filter.addEventListener("click", () => {
    selectedCollection = id;
    for (const item of byId("filters").children) item.setAttribute("aria-pressed", String(item === filter));
    renderShelf();
  });
  byId("filters").append(filter);
}

byId("close-reader").addEventListener("click", () => reader.close());
previous.addEventListener("click", () => move(-1));
next.addEventListener("click", () => {
  if (pageIndex === activeBook.pages.length - 1) {
    reader.close();
  } else move(1);
});
reader.addEventListener("keydown", (event) => {
  if (!event.target.closest(".reader-quiz") && (event.key === "ArrowLeft" || event.key === "ArrowRight")) {
    event.preventDefault();
    move(event.key === "ArrowLeft" ? -1 : 1);
  }
});
stage.addEventListener("touchstart", (event) => {
  const touch = event.changedTouches[0];
  if (stage.classList.contains("quiz-stage")) return;
  swipeStart = event.touches.length === 1 ? [touch.clientX, touch.clientY] : undefined;
}, { passive: true });
stage.addEventListener("touchend", (event) => {
  if (!swipeStart) return;
  const touch = event.changedTouches[0];
  const distance = touch.clientX - swipeStart[0];
  const vertical = touch.clientY - swipeStart[1];
  swipeStart = undefined;
  if (Math.abs(distance) > 54 && Math.abs(distance) > Math.abs(vertical) * 1.5) move(distance < 0 ? 1 : -1);
}, { passive: true });
stage.addEventListener("touchcancel", () => { swipeStart = undefined; });

renderShelf();
