const STORE_KEY = "paper-reader.v1";

const state = {
  papers: [],
  tab: "today",
  topic: "全部",
  query: "",
  lang: "zh",
  font: 18,
  saved: {},
  read: {},
  later: {},
  notes: {},
  pins: {},
  lastId: null,
  openId: null,
};

const view = document.getElementById("view");
const reader = document.getElementById("reader");
const readerBody = document.getElementById("reader-body");
const screenTitle = document.getElementById("screen-title");
const searchWrap = document.getElementById("search-wrap");
const searchInput = document.getElementById("search");

function loadStore() {
  try {
    const raw = JSON.parse(localStorage.getItem(STORE_KEY) || "{}");
    Object.assign(state, {
      lang: raw.lang || "zh",
      font: raw.font || 18,
      saved: raw.saved || {},
      read: raw.read || {},
      later: raw.later || {},
      notes: raw.notes || {},
      pins: raw.pins || {},
      lastId: raw.lastId || null,
    });
  } catch {
    /* keep defaults */
  }
}

function saveStore() {
  localStorage.setItem(STORE_KEY, JSON.stringify({
    lang: state.lang,
    font: state.font,
    saved: state.saved,
    read: state.read,
    later: state.later,
    notes: state.notes,
    pins: state.pins,
    lastId: state.lastId,
  }));
}

function escapeHtml(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function paperById(id) {
  return state.papers.find((paper) => paper.id === id);
}

function dayKey(paper) {
  return (paper.runLabel || "").slice(0, 10);
}

function latestDay() {
  return dayKey(state.papers[0] || {});
}

function matches(paper) {
  if (state.topic === "循环" && !/loop|循环|recurr/i.test(`${paper.title} ${paper.titleZh} ${paper.summary} ${paper.summaryZh}`)) {
    return false;
  }
  if (state.topic !== "全部" && state.topic !== "循环" && paper.topic !== state.topic) return false;
  if (!state.query) return true;
  const hay = `${paper.title} ${paper.titleZh} ${paper.summary} ${paper.summaryZh} ${paper.arxivId || ""} ${paper.topic}`.toLowerCase();
  return hay.includes(state.query.toLowerCase());
}

function visiblePapers() {
  let list = state.papers.filter(matches);
  if (state.tab === "today" && !state.query) {
    const day = latestDay();
    list = list.filter((paper) => dayKey(paper) === day);
  }
  if (state.tab === "saved") {
    list = list.filter((paper) => state.saved[paper.id] || state.later[paper.id] || state.notes[paper.id]);
  }
  return list;
}

function card(paper) {
  const badges = [];
  if (state.saved[paper.id]) badges.push("收藏");
  if (state.later[paper.id]) badges.push("稍后");
  if (state.read[paper.id]) badges.push("已读");
  return `<button class="card" type="button" data-open="${paper.id}">
    <div class="kicker"><span class="topic">${escapeHtml(paper.topic)}</span><span>${escapeHtml(paper.runLabel)}</span></div>
    <h2>${escapeHtml(paper.titleZh || paper.title)}</h2>
    <p>${escapeHtml(paper.summaryZh || paper.summary)}</p>
    <div class="kicker" style="margin-top:10px"><span>${paper.arxivId ? "arXiv:" + escapeHtml(paper.arxivId) : "讨论"}</span><span class="badges">${badges.map((b) => `<span class="badge">${b}</span>`).join("")}</span></div>
  </button>`;
}

function render() {
  const titles = { today: "今日", library: "文库", saved: "收藏" };
  screenTitle.textContent = titles[state.tab];
  document.querySelectorAll(".tabs button").forEach((button) => {
    button.classList.toggle("active", button.dataset.tab === state.tab);
  });

  const topics = ["全部", "循环", "大模型与推理", "视觉与生成", "训练与优化", "开源与工具", "讨论与观点"];
  const list = visiblePapers();
  const continuePaper = state.lastId ? paperById(state.lastId) : null;
  const day = latestDay();

  let intro = "";
  if (state.tab === "today") {
    intro = `<p class="meta-line">${escapeHtml(day)} · ${list.length} 篇，来自 Notion 研究工作台</p>`;
  } else if (state.tab === "library") {
    intro = `<p class="meta-line">共 ${state.papers.length} 篇，当前显示 ${list.length} 篇</p>`;
  } else {
    intro = `<p class="meta-line">收藏、稍后读和写过笔记的条目</p>`;
  }

  const continueBlock = state.tab === "today" && continuePaper
    ? `<button class="card" type="button" data-open="${continuePaper.id}" style="margin-bottom:12px"><div class="kicker"><span>继续阅读</span><span>${escapeHtml(continuePaper.topic)}</span></div><h2>${escapeHtml(continuePaper.titleZh || continuePaper.title)}</h2></button>`
    : "";

  view.innerHTML = `
    ${intro}
    ${continueBlock}
    <div class="chips">${topics.map((topic) => `<button class="chip ${state.topic === topic ? "active" : ""}" type="button" data-topic="${topic}">${topic}</button>`).join("")}</div>
    <div class="list">${list.length ? list.map(card).join("") : `<p class="empty">这里还没有条目。</p>`}</div>
  `;
}

function sentences(text, lang) {
  const parts = lang === "zh"
    ? text.split(/(?<=[。！？])/).map((s) => s.trim()).filter(Boolean)
    : text.split(/(?<=[.!?])\s+/).map((s) => s.trim()).filter(Boolean);
  return parts.length ? parts : [text];
}

function prose(paper, lang) {
  const text = lang === "zh" ? (paper.summaryZh || paper.summary) : (paper.summary || paper.summaryZh);
  const pinned = new Set(state.pins[paper.id] || []);
  return sentences(text, lang).map((sentence, index) => {
    const key = `${lang}:${index}`;
    return `<span class="sentence ${pinned.has(key) ? "pinned" : ""}" data-pin="${key}">${escapeHtml(sentence)}</span>`;
  }).join(lang === "zh" ? "" : " ");
}

function related(paper) {
  const tokens = `${paper.title} ${paper.titleZh}`.toLowerCase().split(/[^a-z0-9\u4e00-\u9fff]+/).filter((t) => t.length >= 4);
  return state.papers
    .filter((other) => other.id !== paper.id)
    .map((other) => {
      const hay = `${other.title} ${other.titleZh}`.toLowerCase();
      const score = tokens.reduce((sum, token) => sum + (hay.includes(token) ? 1 : 0), 0) + (other.topic === paper.topic ? 0.2 : 0);
      return { other, score };
    })
    .filter((item) => item.score >= 1.2)
    .sort((a, b) => b.score - a.score)
    .slice(0, 4)
    .map((item) => item.other);
}

function openPaper(id) {
  const paper = paperById(id);
  if (!paper) return;
  state.openId = id;
  state.lastId = id;
  state.read[id] = true;
  saveStore();
  reader.hidden = false;
  document.body.style.overflow = "hidden";
  document.documentElement.style.setProperty("--reader-size", `${state.font}px`);
  document.querySelectorAll("[data-lang]").forEach((button) => {
    button.classList.toggle("active", button.dataset.lang === state.lang);
  });

  const links = (paper.links || []).filter((link) => /^https?:\/\//.test(link.href));
  const relatedPapers = related(paper);
  const zhBlock = `<div class="prose">${prose(paper, "zh")}</div>`;
  const enBlock = `<div class="prose">${prose(paper, "en")}</div>`;
  const body = state.lang === "both"
    ? `<div class="pair both"><section><h3>中文</h3>${zhBlock}</section><section><h3>English</h3>${enBlock}</section></div>`
    : (state.lang === "en" ? enBlock : zhBlock);

  readerBody.innerHTML = `
    <div class="kicker"><span class="topic">${escapeHtml(paper.topic)}</span><span>${escapeHtml(paper.runLabel)}</span></div>
    <h2>${escapeHtml(state.lang === "en" ? paper.title : (paper.titleZh || paper.title))}</h2>
    ${state.lang !== "en" ? `<p class="hint">${escapeHtml(paper.title)}</p>` : ""}
    <p class="hint">点一句就能标出来，方便回头看。</p>
    ${body}
    <h3>原文</h3>
    <div class="links">${links.map((link) => `<a href="${escapeHtml(link.href)}" target="_blank" rel="noopener noreferrer">${escapeHtml(link.label)}</a>`).join("") || "<span class='hint'>这条没有可打开的链接</span>"}</div>
    <h3>阅读</h3>
    <div class="actions">
      <button class="action ${state.saved[id] ? "on" : ""}" type="button" data-flag="saved">收藏</button>
      <button class="action ${state.later[id] ? "on" : ""}" type="button" data-flag="later">稍后读</button>
      <a class="action" href="${escapeHtml(paper.notionUrl)}" target="_blank" rel="noopener noreferrer">Notion 原文</a>
    </div>
    <h3>笔记</h3>
    <textarea id="note" placeholder="记下方法、数字，或你想追的实验">${escapeHtml(state.notes[id] || "")}</textarea>
    ${relatedPapers.length ? `<h3>相关条目</h3><div class="related">${relatedPapers.map((item) => `<button type="button" data-open="${item.id}">${escapeHtml(item.titleZh || item.title)}</button>`).join("")}</div>` : ""}
  `;
  readerBody.scrollTop = 0;
  updateProgress();
}

function closeReader() {
  reader.hidden = true;
  state.openId = null;
  document.body.style.overflow = "";
  render();
}

function updateProgress() {
  const max = readerBody.scrollHeight - readerBody.clientHeight;
  const ratio = max <= 0 ? 1 : readerBody.scrollTop / max;
  document.getElementById("progress-bar").style.width = `${Math.round(ratio * 100)}%`;
}

async function boot() {
  loadStore();
  const response = await fetch("data/papers.json");
  const payload = await response.json();
  state.papers = payload.papers;
  render();
}

document.querySelector(".tabs").addEventListener("click", (event) => {
  const button = event.target.closest("[data-tab]");
  if (!button) return;
  state.tab = button.dataset.tab;
  render();
});

document.getElementById("search-toggle").addEventListener("click", () => {
  searchWrap.hidden = !searchWrap.hidden;
  if (!searchWrap.hidden) searchInput.focus();
});

searchInput.addEventListener("input", () => {
  state.query = searchInput.value.trim();
  if (state.query) {
    state.tab = "library";
    state.topic = "全部";
  }
  render();
});

view.addEventListener("click", (event) => {
  const topic = event.target.closest("[data-topic]");
  if (topic) {
    state.topic = topic.dataset.topic;
    render();
    return;
  }
  const open = event.target.closest("[data-open]");
  if (open) openPaper(open.dataset.open);
});

document.getElementById("reader-close").addEventListener("click", closeReader);

document.querySelector(".reader-tools").addEventListener("click", (event) => {
  const lang = event.target.closest("[data-lang]");
  if (lang) {
    state.lang = lang.dataset.lang;
    saveStore();
    openPaper(state.openId);
  }
});

document.getElementById("font-up").addEventListener("click", () => {
  state.font = Math.min(24, state.font + 1);
  saveStore();
  openPaper(state.openId);
});
document.getElementById("font-down").addEventListener("click", () => {
  state.font = Math.max(15, state.font - 1);
  saveStore();
  openPaper(state.openId);
});

readerBody.addEventListener("click", (event) => {
  const pin = event.target.closest("[data-pin]");
  if (pin && state.openId) {
    const list = new Set(state.pins[state.openId] || []);
    if (list.has(pin.dataset.pin)) list.delete(pin.dataset.pin);
    else list.add(pin.dataset.pin);
    state.pins[state.openId] = [...list];
    pin.classList.toggle("pinned");
    saveStore();
    return;
  }
  const flag = event.target.closest("[data-flag]");
  if (flag && state.openId) {
    const key = flag.dataset.flag;
    state[key][state.openId] = !state[key][state.openId];
    saveStore();
    flag.classList.toggle("on");
    return;
  }
  const open = event.target.closest("[data-open]");
  if (open) openPaper(open.dataset.open);
});

readerBody.addEventListener("input", (event) => {
  if (event.target.id === "note" && state.openId) {
    state.notes[state.openId] = event.target.value;
    saveStore();
  }
});

readerBody.addEventListener("scroll", updateProgress);

boot();
