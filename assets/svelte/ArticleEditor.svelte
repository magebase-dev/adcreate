<script>
  import { onDestroy, onMount } from "svelte";
  import LoaderCircle from "@lucide/svelte/icons/loader-circle";
  import EdraEditorNoMath from "./EdraEditorNoMath.svelte";
  import TurndownService from "turndown";

  let {
    article,
    allModels = [],
    expectedAiImageCount = 1,
    imagesPerArticle = expectedAiImageCount,
    imageStyle = "Abstract / Editorial",
    visualSource = "ai",
    siteTitle = "AutoPublish AI",
    siteSlug = "",
    availableModels = [],
    modelPlanLabels = {},
    selectedModel = "",
    selectedCountry = "US",
    selectedLocale = "en-US",
    countryOptions = [],
    localeOptions = [],
    canSelectModel = false,
    workspacePlanKey = "",
    lastGeneratedState = null,
    generationStatus = "idle",
    live,
  } = $props();

  let editorState = $state({ editor: null });
  let editorHtml = $state("");
  let syncStatus = $state("synced");
  let generationModel = $state("");
  let articleCountry = $state("US");
  let articleLocale = $state("en-US");
  let targetWordCount = $state(2000);
  let articleKeywords = $state([]);
  let keywordInput = $state("");
  let coverImageSeed = $state(0);
  let selectedVisualSource = $state("ai");
  let visualStatus = $state("idle");
  let visualError = $state("");
  let confirmAction = $state(null);
  let lastGenerationStatus = $state("idle");

  let keywordInputEl;
  let modelPickerEl;
  let syncTimer = null;
  let syncInFlight = false;
  let modelDropdownOpen = $state(false);

  const turndown = new TurndownService({
    headingStyle: "atx",
    bulletListMarker: "-",
  });
  const DEFAULT_TARGET_WORD_COUNT = 2000;
  const TARGET_WORD_COUNT_OPTIONS = [
    { value: 2000, label: "Long · 2,000 words · 1.0 credits" },
    { value: 700, label: "Short · 700 words · 0.5 credits" },
  ];
  const MODEL_PICKER_MIN_CH = 28;
  const MODEL_PICKER_MAX_CH = 42;
  const ARTICLE_EDITOR_MEMORY_KEY = "__autopublishAiArticleEditorState";

  const articleId = () => article?.id;

  function articleEditorMemory(articleIdValue) {
    if (typeof window === "undefined" || !articleIdValue) return null;

    window[ARTICLE_EDITOR_MEMORY_KEY] ||= {};
    window[ARTICLE_EDITOR_MEMORY_KEY][articleIdValue] ||= {
      lastSyncedMarkdownSignature: "",
      pendingMarkdownSignature: "",
      lastSyncedHtml: "",
      lastHydratedArticleFingerprint: "",
      coverImageSeed: 0,
    };

    return window[ARTICLE_EDITOR_MEMORY_KEY][articleIdValue];
  }

  const editorMemory = articleEditorMemory(articleId());

  let lastSyncedHtml = editorMemory?.lastSyncedHtml || "";
  let lastSyncedMarkdownSignature =
    editorMemory?.lastSyncedMarkdownSignature || "";
  let pendingMarkdownSignature = editorMemory?.pendingMarkdownSignature || "";
  let lastHydratedArticleFingerprint =
    editorMemory?.lastHydratedArticleFingerprint || "";
  coverImageSeed = editorMemory?.coverImageSeed || 0;
  const EDITOR_CHROME_HTML_PATTERNS = [
    /<div[^>]*class=["'][^"']*bubble-menu-wrapper[^"']*["'][^>]*>[\s\S]*?<\/div>/gi,
    /<div[^>]*class=["'][^"']*edra-bubble-menu-math(?:-inline)?[^"']*["'][^>]*>[\s\S]*?<\/div>/gi,
  ];

  function escapeHtml(value) {
    return String(value)
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&#39;");
  }

  function inlineMarkdownToHtml(text) {
    return escapeHtml(text)
      .replace(/\*\*\*([\s\S]+?)\*\*\*/g, "<strong><em>$1</em></strong>")
      .replace(/!\[([^\]]*)\]\(([^)]+)\)/g, '<img src="$2" alt="$1" />')
      .replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2">$1</a>')
      .replace(/\*\*([\s\S]+?)\*\*/g, "<strong>$1</strong>")
      .replace(/__([\s\S]+?)__/g, "<strong>$1</strong>")
      .replace(/\*([^*\s][\s\S]*?[^*\s])\*/g, "<em>$1</em>")
      .replace(/_([^_\s][\s\S]*?[^_\s])_/g, "<em>$1</em>");
  }

  function stripEditorChrome(value) {
    return EDITOR_CHROME_HTML_PATTERNS.reduce(
      (nextValue, pattern) => nextValue.replace(pattern, ""),
      String(value || ""),
    ).trim();
  }

  function markdownToHtml(markdown) {
    if (!markdown) return "";

    const lines = markdown.split(/\r?\n/);
    const blocks = [];
    let unorderedListItems = [];
    let orderedListItems = [];
    let paragraphLines = [];
    let blockquoteLines = [];

    const flushParagraph = () => {
      if (paragraphLines.length === 0) return;
      blocks.push(
        `<p>${inlineMarkdownToHtml(paragraphLines.join("<br />"))}</p>`,
      );
      paragraphLines = [];
    };

    const flushUnorderedList = () => {
      if (unorderedListItems.length === 0) return;
      blocks.push(
        `<ul>${unorderedListItems.map((item) => `<li>${inlineMarkdownToHtml(item)}</li>`).join("")}</ul>`,
      );
      unorderedListItems = [];
    };

    const flushOrderedList = () => {
      if (orderedListItems.length === 0) return;
      blocks.push(
        `<ol>${orderedListItems.map((item) => `<li>${inlineMarkdownToHtml(item)}</li>`).join("")}</ol>`,
      );
      orderedListItems = [];
    };

    const flushBlockquote = () => {
      if (blockquoteLines.length === 0) return;
      blocks.push(
        `<blockquote>${blockquoteLines.map((item) => `<p>${inlineMarkdownToHtml(item)}</p>`).join("")}</blockquote>`,
      );
      blockquoteLines = [];
    };

    for (const line of lines) {
      const headingMatch = line.match(/^(#{1,6})\s+(.*)$/);
      const unorderedListMatch = line.match(/^[-*+]\s+(.*)$/);
      const orderedListMatch = line.match(/^\d+[.)]\s+(.*)$/);
      const quoteMatch = line.match(/^>\s?(.*)$/);

      if (headingMatch) {
        flushParagraph();
        flushUnorderedList();
        flushOrderedList();
        flushBlockquote();
        blocks.push(
          `<h${headingMatch[1].length}>${inlineMarkdownToHtml(headingMatch[2])}</h${headingMatch[1].length}>`,
        );
        continue;
      }

      if (unorderedListMatch) {
        flushParagraph();
        flushOrderedList();
        flushBlockquote();
        unorderedListItems.push(unorderedListMatch[1]);
        continue;
      }

      if (orderedListMatch) {
        flushParagraph();
        flushUnorderedList();
        flushBlockquote();
        orderedListItems.push(orderedListMatch[1]);
        continue;
      }

      if (quoteMatch) {
        flushParagraph();
        flushUnorderedList();
        flushOrderedList();
        blockquoteLines.push(quoteMatch[1]);
        continue;
      }

      if (line.trim() === "") {
        flushParagraph();
        flushUnorderedList();
        flushOrderedList();
        flushBlockquote();
        continue;
      }

      flushUnorderedList();
      flushOrderedList();
      flushBlockquote();
      paragraphLines.push(line);
    }

    flushParagraph();
    flushUnorderedList();
    flushOrderedList();
    flushBlockquote();

    return blocks.join("");
  }

  function looksLikeMarkdown(value) {
    const text = String(value || "").trim();

    if (text === "") return false;

    return (
      /(^|\n)#{1,6}\s/m.test(text) ||
      /(^|\n)[-*+]\s/m.test(text) ||
      /(^|\n)\d+[.)]\s/m.test(text) ||
      /(^|\n)>\s/m.test(text) ||
      /\*\*[^*]+\*\*/.test(text) ||
      /__[^_]+__/.test(text) ||
      /\*[^*]+\*/.test(text) ||
      /_[^_]+_/.test(text) ||
      /!\[[^\]]*\]\([^)]+\)/.test(text) ||
      /\[[^\]]+\]\([^)]+\)/.test(text)
    );
  }

  function initialHtmlFor(currentArticle) {
    const contentHtml = stripEditorChrome(currentArticle?.content_html || "");
    const contentMarkdown = stripEditorChrome(
      currentArticle?.content_markdown || "",
    );

    if (
      contentHtml &&
      !looksLikeMarkdown(contentHtml) &&
      /<\w+/i.test(contentHtml)
    ) {
      return contentHtml;
    }

    return markdownToHtml(contentMarkdown || contentHtml || "");
  }

  function normalizeText(value) {
    return String(value || "")
      .replace(/\s+/g, " ")
      .trim();
  }

  function normalizeContentSignature(value) {
    return normalizeText(value);
  }

  function normalizeKeywordList(values) {
    return Array.from(
      new Set(
        (Array.isArray(values) ? values : [values])
          .flatMap((value) => String(value || "").split(/[,\n]/))
          .map((value) => normalizeText(value))
          .filter(Boolean),
      ),
    );
  }

  function clipText(value, maxLength = 220) {
    const text = normalizeText(value);

    if (text.length <= maxLength) return text;

    return `${text.slice(0, maxLength).trimEnd()}…`;
  }

  function articlePromptTitle() {
    return normalizeText(article?.title) || "Article";
  }

  function normalizedImageStyle() {
    return normalizeText(
      imageStyle || article?.image_style || "Abstract / Editorial",
    );
  }

  function normalizedVisualSource() {
    return selectedVisualSource || "ai";
  }

  function visualSourceLabel() {
    return normalizedVisualSource() === "stock"
      ? "Stock image"
      : "AI-generated image";
  }

  function normalizedModelValue() {
    return (
      generationModel ||
      article?.generation_model ||
      selectedModel ||
      availableModels[0] ||
      ""
    );
  }

  function isModelAvailable(model) {
    return availableModels.includes(model);
  }

  function modelAccessLabel(model) {
    return modelPlanLabels[model] || "Locked";
  }

  function modelPickerWidthCh() {
    const longestModel = allModels.reduce(
      (maxWidth, model) => Math.max(maxWidth, String(model || "").length),
      0,
    );
    const lockedBadgeAllowance = allModels.some(
      (model) => !isModelAvailable(model),
    )
      ? 12
      : 0;

    return Math.min(
      Math.max(longestModel + lockedBadgeAllowance + 10, MODEL_PICKER_MIN_CH),
      MODEL_PICKER_MAX_CH,
    );
  }

  function modelPickerStyle() {
    return `--article-editor-model-picker-width: ${modelPickerWidthCh()}ch;`;
  }

  function openModelDropdown() {
    if (isProcessing()) return;

    modelDropdownOpen = !modelDropdownOpen;
  }

  function closeModelDropdown() {
    modelDropdownOpen = false;
  }

  function chooseModel(model) {
    if (!isModelAvailable(model) || isProcessing()) return;

    setGenerationModel(model);
    modelDropdownOpen = false;
  }

  function currentContentHtml(currentEditor = editorState.editor) {
    return stripEditorChrome(
      currentEditor?.getHTML?.() || editorHtml || initialHtmlFor(article),
    );
  }

  function currentContentMarkdown(currentEditor = editorState.editor) {
    return turndown.turndown(currentContentHtml(currentEditor));
  }

  function currentMarkdownSignature(currentEditor = editorState.editor) {
    return normalizeContentSignature(currentContentMarkdown(currentEditor));
  }

  function syncPayload(currentEditor = editorState.editor) {
    return {
      article_id: articleId(),
      content_html: currentContentHtml(currentEditor),
      content_markdown: currentContentMarkdown(currentEditor),
      keywords: normalizeKeywordList(articleKeywords),
      country: articleCountry,
      locale: articleLocale,
      target_word_count: Number(targetWordCount || DEFAULT_TARGET_WORD_COUNT),
      generation_model: normalizedModelValue(),
      visual_source: normalizedVisualSource(),
    };
  }

  function scheduleSync(currentEditor = editorState.editor) {
    if (!articleId()) return;

    const nextSignature = currentMarkdownSignature(currentEditor);

    if (nextSignature === lastSyncedMarkdownSignature) {
      if (pendingMarkdownSignature !== "") {
        pendingMarkdownSignature = "";
        setSyncStatus("synced");
        clearSyncTimer();
        persistEditorMemory();
      }

      return;
    }

    if (nextSignature === pendingMarkdownSignature) return;

    pendingMarkdownSignature = nextSignature;
    setSyncStatus("dirty");
    persistEditorMemory();
    ensureSyncTimer();
  }

  function persistEditorMemory() {
    if (!editorMemory) return;

    editorMemory.lastSyncedMarkdownSignature = lastSyncedMarkdownSignature;
    editorMemory.pendingMarkdownSignature = pendingMarkdownSignature;
    editorMemory.lastSyncedHtml = lastSyncedHtml;
    editorMemory.lastHydratedArticleFingerprint =
      lastHydratedArticleFingerprint;
    editorMemory.coverImageSeed = coverImageSeed;
  }

  function clearSyncTimer() {
    if (syncTimer !== null) {
      clearInterval(syncTimer);
      syncTimer = null;
    }
  }

  function ensureSyncTimer() {
    if (syncTimer !== null || pendingMarkdownSignature === "") return;

    syncTimer = window.setInterval(() => {
      flushSync();
    }, 10_000);
  }

  function setSyncStatus(nextStatus) {
    if (syncStatus === nextStatus) return;

    syncStatus = nextStatus;

    if (articleId()) {
      live.pushEvent("article_editor_sync_state", {
        article_id: articleId(),
        status: nextStatus,
      });
    }
  }

  function syncStatusLabel() {
    if (syncStatus === "syncing") return "Syncing";
    if (syncStatus === "dirty") return "Unsynced";
    if (syncStatus === "error") return "Sync error";

    return "Synced";
  }

  function hashString(value) {
    return Array.from(String(value || "")).reduce((hash, character) => {
      return ((hash << 5) - hash + character.charCodeAt(0)) | 0;
    }, 0);
  }

  function normalizedSiteTitle() {
    return (
      normalizeText(
        siteTitle || article?.site_title || article?.site || "AutoPublish AI",
      ) || "AutoPublish AI"
    );
  }

  function normalizedSiteSlug() {
    return (
      normalizeText(
        siteSlug || article?.site_slug || article?.slug || "article",
      ) || "article"
    );
  }

  function coverDescription() {
    return clipText(
      article?.meta_description ||
        currentContentMarkdown() ||
        articlePromptTitle(),
      140,
    );
  }

  function coverSeed() {
    return (
      coverImageSeed ||
      Math.abs(
        hashString(
          `${articleId() || "article"}:${articlePromptTitle()}:${normalizedVisualSource()}`,
        ),
      )
    );
  }

  function coverPalette(seed = coverSeed()) {
    const palettes = [
      ["#0b1020", "#0ea5e9", "#a3e635"],
      ["#111111", "#8b5cf6", "#f59e0b"],
      ["#10241d", "#14b8a6", "#c4f82a"],
      ["#1f1234", "#fb7185", "#60a5fa"],
      ["#172033", "#38bdf8", "#f97316"],
      ["#171717", "#22c55e", "#fbbf24"],
    ];

    return palettes[
      Math.abs(
        hashString(`${normalizedSiteSlug()}:${articlePromptTitle()}:${seed}`),
      ) % palettes.length
    ];
  }

  function coverGradientStyle(seed = coverSeed()) {
    const [base, accentA, accentB] = coverPalette(seed);

    return `--article-editor-cover-base: ${base}; --article-editor-cover-accent-a: ${accentA}; --article-editor-cover-accent-b: ${accentB};`;
  }

  function contentRootForPrompts(currentEditor = editorState.editor) {
    const html = currentContentHtml(currentEditor);

    if (!html) return null;

    const parser = new DOMParser();
    const document = parser.parseFromString(
      `<article>${html}</article>`,
      "text/html",
    );

    return document.body.firstElementChild;
  }

  function extractPromptContexts() {
    const root = contentRootForPrompts();

    if (!root) return [];

    const contexts = [];
    let heading = "";
    let bodyFragments = [];
    let leadFragments = [];

    const flushContext = () => {
      const body = normalizeText(bodyFragments.join(" "));
      const lead = normalizeText(leadFragments.join(" "));

      if (heading !== "" || body !== "" || lead !== "") {
        contexts.push({ heading, body, lead });
      }

      heading = "";
      bodyFragments = [];
      leadFragments = [];
    };

    for (const node of root.children) {
      const tagName = node.tagName.toLowerCase();
      const text = normalizeText(node.textContent);

      if (text === "") continue;

      if (/^h[1-6]$/.test(tagName)) {
        flushContext();
        heading = text;
        continue;
      }

      if (tagName === "p" || tagName === "blockquote" || tagName === "li") {
        if (heading !== "") {
          bodyFragments.push(text);
        } else {
          leadFragments.push(text);
        }
      }
    }

    flushContext();

    if (contexts.length === 0) {
      const fallbackLead = normalizeText(root.textContent);

      if (fallbackLead !== "") {
        contexts.push({ heading: "", body: fallbackLead, lead: fallbackLead });
      }
    }

    return contexts;
  }

  function buildVisualPlan() {
    const title = articlePromptTitle();
    const style = normalizedImageStyle();
    const styleClause =
      style && style !== "None (no images)" ? ` in a ${style} style` : "";
    const contexts = extractPromptContexts();
    const overallSummary = clipText(
      contexts
        .map((context) =>
          [context.heading, context.body || context.lead]
            .filter(Boolean)
            .join(". "),
        )
        .filter(Boolean)
        .join(" "),
      260,
    );

    return {
      coverPrompt: {
        slot: "cover",
        title: `${title} cover image`,
        prompt: `Create a cover image${styleClause} for an article titled "${title}".${overallSummary ? ` The article explores ${overallSummary}.` : ""} The image should feel polished and modern, use abstract cover art, and match the publication style.`,
        seed: coverSeed(),
      },
    };
  }
  function normalizedContentSignature(value) {
    return String(value || "")
      .replace(/\s+/g, " ")
      .trim();
  }

  function generationStateSignature(state) {
    return JSON.stringify({
      content_markdown: normalizedContentSignature(state?.content_markdown),
      keywords: normalizeKeywordList(state?.keywords).map((keyword) =>
        keyword.toLowerCase(),
      ),
      country: String(state?.country || ""),
      locale: String(state?.locale || ""),
      target_word_count: Number(
        state?.target_word_count || DEFAULT_TARGET_WORD_COUNT,
      ),
      model: String(state?.model || ""),
    });
  }

  function currentGenerationState() {
    return {
      content_markdown: currentContentMarkdown(),
      keywords: normalizeKeywordList(articleKeywords),
      country: articleCountry,
      locale: articleLocale,
      target_word_count: Number(targetWordCount || DEFAULT_TARGET_WORD_COUNT),
      model: normalizedModelValue(),
    };
  }

  const rewriteEnabled = $derived.by(() => {
    if (!lastGeneratedState) return false;

    return (
      generationStateSignature(currentGenerationState()) !==
      generationStateSignature(lastGeneratedState)
    );
  });

  function flushSync(currentEditor = editorState.editor) {
    if (!articleId() || syncInFlight || pendingMarkdownSignature === "") {
      return;
    }

    const currentSignature = currentMarkdownSignature(currentEditor);

    if (currentSignature === lastSyncedMarkdownSignature) {
      pendingMarkdownSignature = "";
      setSyncStatus("synced");
      clearSyncTimer();
      persistEditorMemory();
      return;
    }

    syncInFlight = true;
    setSyncStatus("syncing");

    const payload = syncPayload(currentEditor);
    editorHtml = payload.content_html;
    persistEditorMemory();

    live.pushEvent("article_editor_saved", payload, (reply) => {
      syncInFlight = false;

      if (reply?.error) {
        setSyncStatus("error");
        persistEditorMemory();
        ensureSyncTimer();
        return;
      }

      const savedPayload = {
        content_html: reply?.content_html || payload.content_html,
        content_markdown: reply?.content_markdown || payload.content_markdown,
        keywords: reply?.keywords ?? payload.keywords,
        country: reply?.country || payload.country,
        locale: reply?.locale || payload.locale,
        target_word_count: Number(
          reply?.target_word_count ?? payload.target_word_count,
        ),
        generation_model: reply?.generation_model || payload.generation_model,
        visual_source: reply?.visual_source || payload.visual_source,
      };

      lastSyncedHtml = reply?.content_html || payload.content_html;
      articleKeywords = normalizeKeywordList(
        reply?.keywords ?? payload.keywords,
      );
      articleCountry = reply?.country || payload.country;
      articleLocale = reply?.locale || payload.locale;
      targetWordCount = Number(
        reply?.target_word_count ?? payload.target_word_count,
      );
      generationModel = reply?.generation_model || payload.generation_model;
      selectedVisualSource = normalizeText(
        reply?.visual_source || payload.visual_source || "ai",
      ).toLowerCase();

      lastSyncedMarkdownSignature = normalizeContentSignature(
        savedPayload.content_markdown,
      );
      const nextSignature = currentMarkdownSignature(currentEditor);

      if (nextSignature !== lastSyncedMarkdownSignature) {
        pendingMarkdownSignature = nextSignature;
        setSyncStatus("dirty");
        ensureSyncTimer();
      } else {
        pendingMarkdownSignature = "";
        setSyncStatus("synced");
        clearSyncTimer();
      }

      persistEditorMemory();
    });
  }

  function syncEditorContent(editor, currentArticle) {
    const nextHtml = initialHtmlFor(currentArticle);

    if (!editor || nextHtml === lastSyncedHtml) return;

    if (editor.getHTML() !== nextHtml) {
      editor.commands.setContent(nextHtml, false);
      editorHtml = nextHtml;
      lastSyncedHtml = nextHtml;
      lastSyncedMarkdownSignature = normalizeContentSignature(
        currentArticle?.content_markdown || "",
      );
      pendingMarkdownSignature = "";
      setSyncStatus("synced");
      persistEditorMemory();
    }
  }

  function hydrateArticlePreferences(currentArticle) {
    const fingerprint = JSON.stringify([
      currentArticle?.id,
      currentArticle?.generation_model ||
        selectedModel ||
        availableModels[0] ||
        "",
      Number(currentArticle?.target_word_count || DEFAULT_TARGET_WORD_COUNT),
      normalizeKeywordList(currentArticle?.keywords).join("|"),
      currentArticle?.country || selectedCountry || "US",
      currentArticle?.locale || selectedLocale || "en-US",
      currentArticle?.visual_source || visualSource || "ai",
    ]);

    if (
      !fingerprint ||
      fingerprint === lastHydratedArticleFingerprint ||
      syncStatus === "syncing"
    ) {
      return;
    }

    articleKeywords = normalizeKeywordList(currentArticle?.keywords || []);
    targetWordCount = Number(
      currentArticle?.target_word_count || DEFAULT_TARGET_WORD_COUNT,
    );
    generationModel =
      currentArticle?.generation_model ||
      selectedModel ||
      availableModels[0] ||
      "";
    articleCountry = currentArticle?.country || selectedCountry || "US";
    articleLocale = currentArticle?.locale || selectedLocale || "en-US";
    selectedVisualSource = normalizeText(
      currentArticle?.visual_source || visualSource || "ai",
    ).toLowerCase();
    lastHydratedArticleFingerprint = fingerprint;
    lastSyncedMarkdownSignature = normalizeContentSignature(
      currentArticle?.content_markdown || "",
    );
    pendingMarkdownSignature = "";
    setSyncStatus("synced");
    persistEditorMemory();
  }

  function selectedCountryOption() {
    return (
      countryOptions.find((option) => option.code === articleCountry) ||
      countryOptions[0] || { code: articleCountry, label: articleCountry }
    );
  }

  function selectedTargetWordCountOption(value = targetWordCount) {
    return (
      TARGET_WORD_COUNT_OPTIONS.find(
        (option) => option.value === Number(value),
      ) || TARGET_WORD_COUNT_OPTIONS[0]
    );
  }

  function selectedLocaleOption() {
    return (
      localeOptions.find((option) => option.code === articleLocale) ||
      localeOptions[0] || {
        code: articleLocale,
        label: articleLocale,
        country_code: articleCountry,
      }
    );
  }

  function flagOptionLabel(option) {
    if (!option) return "";

    return [option.emoji_flag, option.label].filter(Boolean).join(" ");
  }

  function setCountry(nextCountry) {
    articleCountry = nextCountry;
    scheduleSync();
  }

  function setLocale(nextLocale) {
    articleLocale = nextLocale;
    scheduleSync();
  }

  function commitKeywordInput() {
    const nextKeywords = normalizeKeywordList([
      ...articleKeywords,
      keywordInput,
    ]);

    if (
      nextKeywords.length === articleKeywords.length &&
      normalizeText(keywordInput) === ""
    ) {
      keywordInput = "";
      return;
    }

    articleKeywords = nextKeywords;
    keywordInput = "";
    scheduleSync();
  }

  function removeKeyword(keyword) {
    articleKeywords = articleKeywords.filter((item) => item !== keyword);
    scheduleSync();
  }

  function focusKeywordInput() {
    keywordInputEl?.focus?.();
  }

  function handleKeywordKeydown(event) {
    if (event.key === "Enter" || event.key === ",") {
      event.preventDefault();
      commitKeywordInput();
    }
  }

  function handleKeywordPaste(event) {
    const text = event.clipboardData?.getData("text");

    if (!text || (!text.includes(",") && !text.includes("\n"))) return;

    event.preventDefault();
    articleKeywords = normalizeKeywordList([...articleKeywords, text]);
    keywordInput = "";
    scheduleSync();
  }

  function setGenerationModel(nextModel) {
    generationModel = nextModel;
    scheduleSync();
  }

  function setTargetWordCount(nextValue) {
    targetWordCount = Number(nextValue || DEFAULT_TARGET_WORD_COUNT);
    scheduleSync();
  }

  function setVisualSource(nextSource) {
    selectedVisualSource = nextSource === "stock" ? "stock" : "ai";
    scheduleSync();
  }

  function openConfirm(action) {
    commitKeywordInput();
    confirmAction = action;
  }

  function closeConfirm() {
    confirmAction = null;
  }

  function confirmModalTitle() {
    if (confirmAction === "generate") return "Generate draft?";
    if (confirmAction === "rewrite") return "Rewrite article?";
    if (confirmAction === "visuals") return "Regenerate visuals?";
    return "Confirm action";
  }

  function confirmModalBody() {
    if (confirmAction === "generate") {
      return `This will generate a fresh draft using ${normalizedModelValue() || "the selected model"} for ${selectedLocaleOption().label} in ${selectedCountryOption().label} at ${selectedTargetWordCountOption().label}.`;
    }

    if (confirmAction === "rewrite") {
      return `This will rewrite the current draft using ${normalizedModelValue() || "the selected model"} at ${selectedTargetWordCountOption().label}.`;
    }

    if (confirmAction === "visuals") {
      return `This will refresh the cover image using ${visualSourceLabel()} and a randomized gradient palette.`;
    }

    return "";
  }

  function taskbarNote() {
    if (!lastGeneratedState) {
      return "Generate the first draft to create a rewrite baseline for the current content and keyword set.";
    }

    if (rewriteEnabled) {
      return "Changes detected since the last generation. Rewrite is available again.";
    }

    return "Rewrite stays disabled until the content, keywords, selected model, requested length, country, locale, or visual source changes.";
  }

  function processingTitle() {
    const activeStatus = articleGenerationStatusActive(generationStatus)
      ? generationStatus
      : visualStatus;

    if (activeStatus === "generating") return "Generating article";
    if (activeStatus === "rewriting") return "Rewriting article";
    if (activeStatus === "optimizing") return "Optimizing article";
    return "Regenerating visuals";
  }

  function processingBody() {
    const activeStatus = articleGenerationStatusActive(generationStatus)
      ? generationStatus
      : visualStatus;

    if (activeStatus === "generating") {
      return "The editor is locked while the article is generating or being rewritten.";
    }

    if (activeStatus === "rewriting") {
      return "The editor is locked while the article is generating or being rewritten.";
    }

    if (activeStatus === "optimizing") {
      return "The editor is locked while the optimization pass updates metadata and schema.";
    }

    return "The editor is locked while the cover image is refreshed.";
  }

  async function runGeneration(action, nextStatus) {
    visualStatus = nextStatus;
    visualError = "";

    try {
      const response = await runEvent("article_action", {
        article_id: articleId(),
        action,
        provider: "wordpress",
        provider_model: normalizedModelValue(),
        country: articleCountry,
        locale: articleLocale,
        keywords: normalizeKeywordList(articleKeywords),
        target_word_count: Number(targetWordCount || DEFAULT_TARGET_WORD_COUNT),
        content_html: currentContentHtml(),
        content_markdown: currentContentMarkdown(),
      });

      if (response?.error) {
        visualStatus = "idle";
        visualError = response.error;
        closeConfirm();
        return;
      }

      closeConfirm();
    } catch (error) {
      visualStatus = "idle";
      visualError = error instanceof Error ? error.message : String(error);
      closeConfirm();
    }
  }

  async function generateDraft() {
    await runGeneration("generate_draft", "generating");
  }

  async function rewriteArticle() {
    await runGeneration("rewrite_article", "rewriting");
  }

  async function regenerateVisuals() {
    visualStatus = "regenerating";
    visualError = "";
    closeConfirm();

    try {
      coverImageSeed = Date.now();
    } catch (error) {
      visualError = error instanceof Error ? error.message : String(error);
    } finally {
      visualStatus = "idle";
      persistEditorMemory();
    }
  }

  async function runEvent(name, payload) {
    return await new Promise((resolve) => {
      live.pushEvent(name, payload, resolve);
    });
  }

  function toggleMark(action) {
    const editor = editorState.editor;

    if (!editor) return;

    action(editor.chain().focus()).run();
  }

  function addLink() {
    const editor = editorState.editor;

    if (!editor) return;

    const url = window.prompt("Link URL");

    if (!url) return;

    editor.chain().focus().extendMarkRange("link").setLink({ href: url }).run();
  }

  function undo() {
    const editor = editorState.editor;

    if (!editor) return;

    editor.chain().focus().undo().run();
  }

  function redo() {
    const editor = editorState.editor;

    if (!editor) return;

    editor.chain().focus().redo().run();
  }

  onDestroy(() => {
    clearSyncTimer();
  });

  onMount(() => {
    const handleDocumentClick = (event) => {
      if (!modelPickerEl || modelPickerEl.contains(event.target)) return;

      closeModelDropdown();
    };

    document.addEventListener("click", handleDocumentClick);

    return () => {
      document.removeEventListener("click", handleDocumentClick);
    };
  });

  $effect(() => {
    const editor = editorState.editor;
    const shouldBeEditable = !isProcessing();

    hydrateArticlePreferences(article);
    syncEditorContent(editor, article);

    if (editor && editor.isEditable !== shouldBeEditable) {
      editor.setEditable(shouldBeEditable);
    }

    if (generationStatus === "generating" || generationStatus === "rewriting") {
      lastGenerationStatus = generationStatus;

      if (visualStatus !== generationStatus) {
        visualStatus = generationStatus;
      }

      return;
    }

    if (
      (lastGenerationStatus === "generating" ||
        lastGenerationStatus === "rewriting" ||
        lastGenerationStatus === "optimizing") &&
      (visualStatus === "generating" ||
        visualStatus === "rewriting" ||
        visualStatus === "optimizing")
    ) {
      lastGenerationStatus = "idle";
      visualStatus = "idle";
    }
  });

  function articleGenerationStatusActive(status) {
    return (
      status === "generating" ||
      status === "rewriting" ||
      status === "optimizing"
    );
  }

  function isProcessing() {
    return (
      articleGenerationStatusActive(generationStatus) ||
      visualStatus === "generating" ||
      visualStatus === "rewriting" ||
      visualStatus === "regenerating" ||
      visualStatus === "optimizing"
    );
  }
</script>

<div class="article-editor-layout">
  <section class="article-editor-main">
    <article class="article-editor-cover-card">
      <div
        class="article-editor-cover-card__gradient"
        style={coverGradientStyle()}
      >
        <div class="article-editor-cover-card__overlay">
          <span class="article-editor-cover-card__eyebrow type-mono"
            >Cover image</span
          >
          <h3 class="type-display">{article?.title || "Article draft"}</h3>
          <p>{coverDescription()}</p>
        </div>
      </div>
    </article>

    {#if visualError}
      <p class="article-editor-error">{visualError}</p>
    {/if}

    {#if isProcessing()}
      <div
        class="article-editor-processing"
        aria-live="polite"
        aria-atomic="true"
      >
        <LoaderCircle class="article-editor-spinner" aria-hidden="true" />
        <div>
          <p class="article-editor-main__eyebrow type-mono">Working</p>
          <strong class="type-display">{processingTitle()}</strong>
          <p>{processingBody()}</p>
        </div>
      </div>
    {/if}

    <header class="article-editor-main__header mt-12">
      <div>
        <p class="article-editor-main__eyebrow type-mono">Editor</p>
        <h2 class="article-editor-main__title type-display">
          {article?.title || "Article draft"}
        </h2>
      </div>

      <div class="article-editor-main__status">
        <span
          class={`article-editor-pill article-editor-pill--${syncStatus === "syncing" ? "saving" : syncStatus === "dirty" ? "dirty" : syncStatus === "error" ? "error" : "saved"}`}
        >
          {syncStatusLabel()}
        </span>
        <span
          class={`article-editor-pill article-editor-pill--${isProcessing() ? "saving" : "saved"}`}
        >
          {visualStatus === "regenerating"
            ? "Regenerating visuals"
            : visualStatus === "rewriting"
              ? "Rewriting"
              : visualStatus === "generating"
                ? "Generating"
                : "Visuals idle"}
        </span>
      </div>
    </header>

    <div class="article-editor-taskbar">
      <div class="article-editor-taskbar__meta">
        <div class="article-editor-taskbar__model">
          <p class="article-editor-main__eyebrow type-mono">Target country</p>
          <div class="article-editor-select">
            <select
              class="db-input article-editor-taskbar__select"
              value={articleCountry}
              disabled={isProcessing()}
              onchange={(event) => setCountry(event.currentTarget.value)}
            >
              {#each countryOptions as option}
                <option value={option.code}>{flagOptionLabel(option)}</option>
              {/each}
            </select>
          </div>
        </div>

        <div class="article-editor-taskbar__model">
          <p class="article-editor-main__eyebrow type-mono">
            Generation locale
          </p>
          <div class="article-editor-select">
            <select
              class="db-input article-editor-taskbar__select"
              value={articleLocale}
              disabled={isProcessing()}
              onchange={(event) => setLocale(event.currentTarget.value)}
            >
              {#each localeOptions as option}
                <option value={option.code}>{flagOptionLabel(option)}</option>
              {/each}
            </select>
          </div>
        </div>

        <div
          class="article-editor-taskbar__model article-editor-taskbar__model--model-picker"
        >
          <p class="article-editor-main__eyebrow type-mono">Model</p>
          <div
            class="article-editor-model-picker"
            bind:this={modelPickerEl}
            style={modelPickerStyle()}
          >
            <button
              type="button"
              class="article-editor-model-picker__button"
              onclick={openModelDropdown}
              disabled={isProcessing()}
            >
              <span class="article-editor-model-picker__button-label">
                {normalizedModelValue() || "Select a model"}
              </span>
              <span class="article-editor-model-picker__button-meta">
                <span class="article-editor-model-picker__button-state">
                  {isModelAvailable(normalizedModelValue())
                    ? "Available"
                    : "Locked"}
                </span>
                <span
                  class="article-editor-model-picker__caret"
                  aria-hidden="true"
                >
                  ▾
                </span>
              </span>
            </button>

            {#if modelDropdownOpen}
              <div
                class="article-editor-model-picker__menu"
                role="listbox"
                aria-label="AI models"
              >
                {#each allModels as model}
                  <button
                    type="button"
                    class={`article-editor-model-picker__option${normalizedModelValue() === model ? " article-editor-model-picker__option--selected" : ""}${!isModelAvailable(model) ? " article-editor-model-picker__option--disabled" : ""}`}
                    disabled={!isModelAvailable(model) || isProcessing()}
                    data-selected={normalizedModelValue() === model}
                    onclick={() => chooseModel(model)}
                  >
                    <span class="article-editor-model-picker__option-main">
                      <span class="article-editor-model-picker__option-title"
                        >{model}</span
                      >
                      {#if !isModelAvailable(model)}
                        <span class="article-editor-model-picker__plan-badge">
                          {modelAccessLabel(model)}
                        </span>
                      {/if}
                    </span>
                    <span class="article-editor-model-picker__option-sub">
                      {#if isModelAvailable(model)}
                        Included in your current plan
                      {:else}
                        Upgrade to unlock this model
                      {/if}
                    </span>
                  </button>
                {/each}
              </div>
            {/if}
          </div>
        </div>

        <div
          class="article-editor-taskbar__model article-editor-taskbar__model--requested-length"
        >
          <p class="article-editor-main__eyebrow type-mono">Requested length</p>
          <div class="article-editor-select">
            <select
              class="db-input article-editor-taskbar__select"
              value={targetWordCount}
              disabled={isProcessing()}
              onchange={(event) =>
                setTargetWordCount(event.currentTarget.value)}
            >
              {#each TARGET_WORD_COUNT_OPTIONS as option}
                <option value={option.value}>{option.label}</option>
              {/each}
            </select>
          </div>
        </div>
      </div>
    </div>

    <section class="article-editor-visual-controls">
      <div class="article-editor-visual-controls__group">
        <p class="article-editor-main__eyebrow type-mono">Cover image</p>
        <p>
          The editor always uses the cover image here. OG images are reserved
          for social sharing metadata.
        </p>
      </div>

      <div class="article-editor-visual-controls__group">
        <p class="article-editor-main__eyebrow type-mono">Image source</p>
        <label class="article-editor-switch">
          <input
            type="checkbox"
            checked={normalizedVisualSource() === "stock"}
            disabled={isProcessing()}
            onchange={(event) =>
              setVisualSource(event.currentTarget.checked ? "stock" : "ai")}
          />
          <span class="article-editor-switch__track" aria-hidden="true">
            <span class="article-editor-switch__thumb"></span>
          </span>
          <span class="article-editor-switch__label">
            {normalizedVisualSource() === "stock"
              ? "Stock image"
              : "AI-generated image"}
          </span>
        </label>
      </div>
    </section>

    <section class="article-editor-keywords-panel">
      <div class="article-editor-keywords">
        <div class="article-editor-keywords__header">
          <p class="article-editor-main__eyebrow type-mono">Keyword set</p>
          <span class="article-editor-keywords__count"
            >{normalizeKeywordList(articleKeywords).length} chips</span
          >
        </div>
        <div
          class={`article-editor-keywords__field${isProcessing() ? " article-editor-keywords__field--disabled" : ""}`}
          role="button"
          tabindex={isProcessing() ? -1 : 0}
          onclick={() => !isProcessing() && focusKeywordInput()}
          onkeydown={(event) => {
            if (
              (event.key === "Enter" || event.key === " ") &&
              !isProcessing()
            ) {
              event.preventDefault();
              focusKeywordInput();
            }
          }}
        >
          {#each normalizeKeywordList(articleKeywords) as keyword}
            <span class="article-editor-keyword-chip">
              <span>{keyword}</span>
              <button
                type="button"
                class="article-editor-keyword-chip__remove"
                aria-label={`Remove ${keyword}`}
                onclick={(event) => {
                  event.stopPropagation();
                  removeKeyword(keyword);
                }}
                disabled={isProcessing()}
              >
                ×
              </button>
            </span>
          {/each}

          <input
            bind:this={keywordInputEl}
            bind:value={keywordInput}
            class="article-editor-keywords__input"
            type="text"
            placeholder={articleKeywords.length === 0
              ? "Type keywords and press Enter"
              : "Add keyword or paste CSV"}
            disabled={isProcessing()}
            onkeydown={handleKeywordKeydown}
            onblur={commitKeywordInput}
            onpaste={handleKeywordPaste}
          />
        </div>
        <p class="article-editor-taskbar__note">{taskbarNote()}</p>
      </div>
    </section>

    <div class="article-editor-workbench">
      <div
        class={`article-editor-toolbar${isProcessing() ? " article-editor-toolbar--disabled" : ""}`}
        aria-label="Formatting toolbar"
      >
        <button type="button" onclick={undo} disabled={isProcessing()}
          >Undo</button
        >
        <button type="button" onclick={redo} disabled={isProcessing()}
          >Redo</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("bold")}
          onclick={() => toggleMark((chain) => chain.toggleBold())}
          disabled={isProcessing()}>Bold</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("italic")}
          onclick={() => toggleMark((chain) => chain.toggleItalic())}
          disabled={isProcessing()}>Italic</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("strike")}
          onclick={() => toggleMark((chain) => chain.toggleStrike())}
          disabled={isProcessing()}>Strike</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("heading", { level: 1 })}
          onclick={() =>
            toggleMark((chain) => chain.toggleHeading({ level: 1 }))}
          disabled={isProcessing()}>H1</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("heading", { level: 2 })}
          onclick={() =>
            toggleMark((chain) => chain.toggleHeading({ level: 2 }))}
          disabled={isProcessing()}>H2</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("heading", { level: 3 })}
          onclick={() =>
            toggleMark((chain) => chain.toggleHeading({ level: 3 }))}
          disabled={isProcessing()}>H3</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("bulletList")}
          onclick={() => toggleMark((chain) => chain.toggleBulletList())}
          disabled={isProcessing()}>Bullets</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("orderedList")}
          onclick={() => toggleMark((chain) => chain.toggleOrderedList())}
          disabled={isProcessing()}>Numbered</button
        >
        <button
          type="button"
          class:active={editorState.editor?.isActive("blockquote")}
          onclick={() => toggleMark((chain) => chain.toggleBlockquote())}
          disabled={isProcessing()}>Quote</button
        >
        <button
          type="button"
          onclick={() => toggleMark((chain) => chain.setHorizontalRule())}
          disabled={isProcessing()}>Rule</button
        >
        <button type="button" onclick={addLink} disabled={isProcessing()}
          >Link</button
        >
      </div>

      <div class="article-editor-editor-shell" aria-busy={isProcessing()}>
        {#if isProcessing()}
          <div class="article-editor-editor-shell__overlay">
            <LoaderCircle class="article-editor-spinner" aria-hidden="true" />
            <div>
              <strong class="type-display">{processingTitle()}</strong>
              <p>{processingBody()}</p>
            </div>
          </div>
        {/if}

        <div class="article-editor-canvas">
          <EdraEditorNoMath
            bind:editor={editorState.editor}
            content={initialHtmlFor(article)}
            editable={!isProcessing()}
            autofocus={false}
            onUpdate={() => scheduleSync(editorState.editor)}
            class="article-editor-edra"
          />
        </div>
      </div>
    </div>

    <div class="article-editor-generation-actions">
      <button
        type="button"
        class="article-editor-taskbar__button article-editor-taskbar__button--primary"
        onclick={() => openConfirm(lastGeneratedState ? "rewrite" : "generate")}
        disabled={isProcessing() ||
          (lastGeneratedState ? !rewriteEnabled : false)}
      >
        {lastGeneratedState ? "Rewrite article" : "Generate draft"}
      </button>
      <button
        type="button"
        class="article-editor-taskbar__button"
        onclick={() => openConfirm("visuals")}
        disabled={isProcessing()}
      >
        Regenerate visuals
      </button>
    </div>
  </section>
</div>

{#if confirmAction}
  <div
    class="article-editor-modal"
    role="dialog"
    aria-modal="true"
    aria-labelledby="article-editor-modal__title"
  >
    <button
      type="button"
      class="article-editor-modal__backdrop"
      aria-label="Close dialog"
      onclick={closeConfirm}
    ></button>
    <div class="article-editor-modal__panel">
      <p class="article-editor-main__eyebrow type-mono">Confirm action</p>
      <h3 id="article-editor-modal__title" class="type-display">
        {confirmModalTitle()}
      </h3>
      <p>{confirmModalBody()}</p>

      <div class="article-editor-modal__actions">
        <button
          type="button"
          class="article-editor-modal__button article-editor-modal__button--ghost"
          onclick={closeConfirm}>Cancel</button
        >
        <button
          type="button"
          class="article-editor-modal__button article-editor-modal__button--primary"
          onclick={confirmAction === "generate"
            ? generateDraft
            : confirmAction === "rewrite"
              ? rewriteArticle
              : regenerateVisuals}>Continue</button
        >
      </div>
    </div>
  </div>
{/if}

<style>
  .article-editor-layout {
    display: grid;
    grid-template-columns: minmax(0, 1fr);
    gap: 20px;
    align-items: start;
  }

  .article-editor-main,
  .article-editor-panel {
    border: 1px solid var(--border);
    border-radius: 24px;
    background: var(--surface);
    box-shadow: var(--shadow);
    color: var(--ink);
  }

  .article-editor-main {
    padding: 28px;
    min-height: 72vh;
  }

  .article-editor-sidebar {
    display: grid;
    gap: 16px;
    align-content: start;
    position: sticky;
    top: 20px;
  }

  .article-editor-sidebar__workflow,
  .article-editor-sidebar__help {
    display: grid;
    gap: 12px;
  }

  .article-editor-main__header,
  .article-editor-panel__head {
    display: flex;
    align-items: start;
    justify-content: space-between;
    gap: 16px;
  }

  .article-editor-main__eyebrow {
    margin: 0 0 6px;
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.16em;
    color: var(--muted-2);
  }

  .article-editor-main__title,
  .article-editor-panel__title {
    margin: 0;
    color: var(--ink);
  }

  .article-editor-main__status {
    display: flex;
    gap: 12px;
    align-items: center;
    flex-wrap: wrap;
  }

  .article-editor-pill {
    border-radius: 999px;
    padding: 6px 12px;
    font-size: 12px;
    border: 1px solid var(--border);
    background: var(--bg-alt);
    color: var(--ink);
  }

  .article-editor-pill--saving {
    border-color: rgba(245, 158, 11, 0.28);
    background: rgba(245, 158, 11, 0.1);
    color: #92400e;
  }

  .article-editor-pill--saved {
    border-color: rgba(22, 163, 74, 0.24);
    background: rgba(22, 163, 74, 0.1);
    color: #166534;
  }

  .article-editor-pill--dirty {
    border-color: rgba(245, 158, 11, 0.26);
    background: rgba(245, 158, 11, 0.12);
    color: #92400e;
  }

  .article-editor-pill--error {
    border-color: rgba(220, 38, 38, 0.28);
    background: rgba(220, 38, 38, 0.1);
    color: #991b1b;
  }

  .article-editor-toolbar {
    display: flex;
    flex-wrap: wrap;
    gap: 8px;
    margin: 0;
    padding: 14px 16px;
    border-bottom: 1px solid var(--border);
    background: linear-gradient(
      180deg,
      rgba(249, 250, 251, 0.96),
      rgba(255, 255, 255, 0.98)
    );
  }

  .article-editor-toolbar button {
    min-height: 36px;
    border: 1px solid rgba(17, 17, 17, 0.12);
    background: rgba(255, 255, 255, 0.96);
    color: var(--ink);
    border-radius: 12px;
    cursor: pointer;
    transition:
      box-shadow 0.12s ease,
      background 0.12s ease,
      border-color 0.12s ease,
      color 0.12s ease;
  }

  .article-editor-toolbar button {
    padding: 8px 10px;
    font-size: 13px;
  }

  .article-editor-toolbar button:hover,
  .article-editor-modal__button:hover {
    transform: none;
    border-color: rgba(109, 40, 217, 0.28);
    background: rgba(109, 40, 217, 0.08);
    box-shadow: 0 8px 18px rgba(17, 17, 17, 0.06);
  }

  .article-editor-toolbar button.active {
    border-color: rgba(109, 40, 217, 0.42);
    background: rgba(109, 40, 217, 0.16);
    color: var(--ink);
  }

  .article-editor-toolbar button:active,
  .article-editor-taskbar__button:active,
  .article-editor-modal__button:active {
    transform: none;
    background: rgba(17, 17, 17, 0.08);
    border-color: rgba(17, 17, 17, 0.18);
    box-shadow: inset 0 1px 2px rgba(17, 17, 17, 0.08);
  }

  .article-editor-toolbar button:focus-visible,
  .article-editor-taskbar__button:focus-visible,
  .article-editor-modal__button:focus-visible,
  .article-editor-taskbar__select:focus-visible,
  .article-editor-keyword-chip__remove:focus-visible {
    outline: none;
    border-color: rgba(109, 40, 217, 0.48);
    box-shadow: 0 0 0 3px rgba(109, 40, 217, 0.18);
  }

  .article-editor-taskbar {
    display: grid;
    grid-template-columns: minmax(0, 1fr);
    align-items: start;
    gap: 20px 24px;
    padding: 24px;
    margin-top: 20px;
    border: 1px solid var(--border);
    border-radius: 24px;
    background: var(--bg-alt);
  }

  .article-editor-visual-controls {
    display: flex;
    flex-wrap: wrap;
    gap: 16px 24px;
    align-items: center;
    justify-content: space-between;
    margin-top: 18px;
    padding: 18px 20px;
    border: 1px solid var(--border);
    border-radius: 22px;
    background: var(--surface);
  }

  .article-editor-visual-controls__group {
    display: grid;
    gap: 10px;
    min-width: min(100%, 18rem);
    flex: 1 1 18rem;
  }

  .article-editor-switch {
    position: relative;
    display: inline-flex;
    align-items: center;
    gap: 12px;
    min-height: 40px;
    cursor: pointer;
    user-select: none;
  }

  .article-editor-switch input {
    position: absolute;
    opacity: 0;
    pointer-events: none;
  }

  .article-editor-switch__track {
    position: relative;
    width: 48px;
    height: 28px;
    flex: 0 0 auto;
    border-radius: 999px;
    background: rgba(17, 17, 17, 0.12);
    border: 1px solid var(--border);
    transition:
      background 0.12s ease,
      border-color 0.12s ease,
      box-shadow 0.12s ease;
  }

  .article-editor-switch__thumb {
    position: absolute;
    top: 3px;
    left: 3px;
    width: 20px;
    height: 20px;
    border-radius: 50%;
    background: var(--surface);
    box-shadow: 0 4px 10px rgba(17, 17, 17, 0.18);
    transition: transform 0.12s ease;
  }

  .article-editor-switch input:checked + .article-editor-switch__track {
    border-color: rgba(109, 40, 217, 0.28);
    background: linear-gradient(
      135deg,
      rgba(109, 40, 217, 0.8),
      rgba(196, 248, 42, 0.72)
    );
  }

  .article-editor-switch
    input:checked
    + .article-editor-switch__track
    .article-editor-switch__thumb {
    transform: translateX(20px);
  }

  .article-editor-switch__label {
    font-size: 13px;
    font-weight: 700;
    line-height: 1.4;
    color: var(--ink);
  }

  .article-editor-switch input:focus-visible + .article-editor-switch__track {
    outline: none;
    box-shadow: 0 0 0 3px rgba(109, 40, 217, 0.18);
  }

  .article-editor-keywords-panel {
    margin-top: 18px;
    padding: 20px 24px;
    border: 1px solid var(--border);
    border-radius: 24px;
    background: var(--surface);
  }

  .article-editor-taskbar__meta {
    display: flex;
    flex-wrap: wrap;
    gap: 16px 18px;
    align-items: flex-start;
    min-width: 0;
  }

  .article-editor-taskbar__model {
    display: grid;
    gap: 8px;
    min-width: 0;
    flex: 1 1 14rem;
  }

  .article-editor-taskbar__model--model-picker {
    flex: 999 1 max(20rem, var(--article-editor-model-picker-width, 30ch));
  }

  .article-editor-taskbar__model--requested-length {
    flex: 1 1 13rem;
    max-width: 16rem;
  }

  .article-editor-select {
    width: 100%;
    min-width: 0;
  }

  .article-editor-taskbar__select {
    min-width: 0;
  }

  .article-editor-model-picker {
    position: relative;
    width: 100%;
    min-width: 0;
  }

  .article-editor-model-picker__button {
    width: 100%;
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 16px;
    border: 1px solid var(--border);
    border-radius: 18px;
    background: var(--surface);
    color: var(--ink);
    padding: 14px 16px;
    text-align: left;
    cursor: pointer;
    transition:
      transform 0.12s ease,
      border-color 0.12s ease,
      background 0.12s ease,
      box-shadow 0.12s ease;
  }

  .article-editor-model-picker__button:hover {
    transform: translateY(-1px);
    border-color: rgba(109, 40, 217, 0.18);
    background: var(--surface-soft);
    color: var(--ink);
  }

  .article-editor-model-picker__button:focus-visible {
    outline: none;
    border-color: rgba(109, 40, 217, 0.28);
    box-shadow: 0 0 0 3px rgba(109, 40, 217, 0.12);
  }

  .article-editor-model-picker__button:disabled {
    cursor: not-allowed;
    opacity: 0.75;
  }

  .article-editor-model-picker__button-label {
    min-width: 0;
    font-size: 13px;
    font-weight: 700;
    line-height: 1.35;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }

  .article-editor-model-picker__button-meta {
    display: inline-flex;
    align-items: center;
    gap: 8px;
    flex-shrink: 0;
  }

  .article-editor-model-picker__button-state {
    padding: 2px 8px;
    border-radius: 999px;
    border: 1px solid rgba(109, 40, 217, 0.16);
    background: rgba(109, 40, 217, 0.08);
    color: var(--accent-deep);
    font-family: var(--font-mono);
    font-size: 10px;
    font-weight: 700;
    letter-spacing: 0.08em;
    text-transform: uppercase;
  }

  .article-editor-model-picker__caret {
    color: var(--muted-2);
    font-size: 0.95rem;
    line-height: 1;
  }

  .article-editor-model-picker__menu {
    position: absolute;
    left: 0;
    right: auto;
    top: calc(100% + 10px);
    z-index: 10;
    display: grid;
    gap: 6px;
    padding: 10px;
    width: 100%;
    min-width: 100%;
    border-radius: 20px;
    border: 1px solid var(--border);
    background: rgba(255, 255, 255, 0.98);
    box-shadow: 0 28px 60px rgba(17, 17, 17, 0.14);
    backdrop-filter: blur(10px);
    max-height: min(48vh, 420px);
    overflow-x: hidden;
    overflow-y: auto;
    scrollbar-gutter: stable;
  }

  .article-editor-model-picker__option {
    display: grid;
    gap: 6px;
    width: 100%;
    text-align: left;
    border: 1px solid transparent;
    border-radius: 16px;
    padding: 12px 14px;
    background: transparent;
    color: var(--ink);
    cursor: pointer;
    transition:
      transform 0.12s ease,
      background 0.12s ease,
      border-color 0.12s ease,
      box-shadow 0.12s ease;
  }

  .article-editor-model-picker__option:hover:not(:disabled) {
    transform: translateY(-1px);
    border-color: rgba(109, 40, 217, 0.18);
    background: rgba(109, 40, 217, 0.06);
    color: var(--ink);
  }

  .article-editor-model-picker__option--selected {
    border-color: rgba(109, 40, 217, 0.22);
    background: rgba(109, 40, 217, 0.08);
    color: var(--ink);
  }

  .article-editor-model-picker__option--disabled {
    cursor: not-allowed;
    opacity: 0.92;
  }

  .article-editor-model-picker__option-main {
    display: flex;
    align-items: flex-start;
    justify-content: space-between;
    gap: 12px;
  }

  .article-editor-model-picker__option-title {
    min-width: 0;
    font-size: 13px;
    font-weight: 700;
    line-height: 1.35;
    overflow-wrap: anywhere;
    white-space: normal;
  }

  .article-editor-model-picker__option-sub {
    color: var(--muted);
    font-size: 12px;
    line-height: 1.45;
    overflow-wrap: anywhere;
  }

  .article-editor-model-picker__option:hover:not(:disabled)
    .article-editor-model-picker__option-sub,
  .article-editor-model-picker__option--selected
    .article-editor-model-picker__option-sub {
    color: var(--ink);
  }

  .article-editor-model-picker__plan-badge {
    display: inline-flex;
    align-items: center;
    border-radius: 999px;
    padding: 2px 8px;
    background: linear-gradient(
      135deg,
      rgba(109, 40, 217, 0.18),
      rgba(196, 248, 42, 0.18)
    );
    border: 1px solid rgba(109, 40, 217, 0.18);
    color: var(--ink);
    font-family: var(--font-mono);
    font-size: 9px;
    font-weight: 700;
    letter-spacing: 0.1em;
    text-transform: uppercase;
    flex-shrink: 0;
  }

  .article-editor-taskbar__note {
    margin: 0;
    color: var(--muted);
    font-size: 12px;
  }

  .article-editor-keywords {
    display: grid;
    gap: 10px;
  }

  .article-editor-keywords__header {
    display: flex;
    align-items: center;
    justify-content: space-between;
    gap: 12px;
  }

  .article-editor-keywords__count {
    color: var(--muted-2);
    font-size: 12px;
    font-weight: 700;
    text-transform: uppercase;
    letter-spacing: 0.12em;
  }

  .article-editor-keywords__field {
    display: flex;
    flex-wrap: wrap;
    align-items: center;
    gap: 8px;
    min-height: 64px;
    padding: 12px 14px;
    border-radius: 16px;
    border: 1px solid var(--border);
    background: var(--bg-alt);
    cursor: text;
    transition:
      border-color 0.12s ease,
      box-shadow 0.12s ease,
      background 0.12s ease;
  }

  .article-editor-keywords__field:hover {
    border-color: rgba(109, 40, 217, 0.18);
    background: var(--surface-soft);
  }

  .article-editor-keywords__field:focus-visible {
    outline: none;
    border-color: rgba(109, 40, 217, 0.28);
    box-shadow: 0 0 0 3px rgba(109, 40, 217, 0.12);
  }

  .article-editor-keywords__field--disabled {
    opacity: 0.65;
    pointer-events: none;
  }

  .article-editor-keywords__input {
    flex: 1 1 180px;
    min-width: 140px;
    border: 0;
    background: transparent;
    color: var(--ink);
    font-size: 14px;
    outline: none;
  }

  .article-editor-keywords__input::placeholder {
    color: var(--muted);
  }

  .article-editor-keyword-chip {
    display: inline-flex;
    align-items: center;
    gap: 6px;
    padding: 10px 12px;
    border-radius: 999px;
    border: 1px solid rgba(109, 40, 217, 0.18);
    background: rgba(109, 40, 217, 0.08);
    color: var(--ink);
    font-size: 13px;
    font-weight: 600;
  }

  .article-editor-keyword-chip__remove {
    border: 0;
    padding: 0;
    background: transparent;
    color: var(--muted);
    cursor: pointer;
    font-size: 15px;
    line-height: 1;
  }

  .article-editor-keyword-chip__remove:hover {
    color: var(--ink);
  }

  .article-editor-generation-actions {
    display: flex;
    gap: 10px;
    flex-wrap: wrap;
    margin-top: 16px;
    justify-content: flex-end;
  }

  .article-editor-taskbar__button {
    border: 1px solid var(--border);
    background: var(--bg-alt);
    color: var(--ink);
    border-radius: 12px;
    padding: 12px 14px;
    cursor: pointer;
    font-weight: 700;
    transition:
      box-shadow 0.12s ease,
      background 0.12s ease,
      border-color 0.12s ease,
      color 0.12s ease;
  }

  .article-editor-taskbar__button:hover {
    transform: none;
    border-color: rgba(17, 17, 17, 0.24);
    background: rgba(17, 17, 17, 0.08);
    box-shadow: 0 8px 18px rgba(17, 17, 17, 0.06);
  }

  .article-editor-taskbar__button--primary {
    background: var(--ink);
    color: var(--surface);
    border-color: var(--ink);
    box-shadow: 0 12px 24px rgba(17, 17, 17, 0.14);
  }

  .article-editor-taskbar__button--primary:hover {
    background: #202328;
    border-color: #202328;
    color: #f7fbff;
    box-shadow: 0 16px 30px rgba(17, 17, 17, 0.18);
  }

  .article-editor-taskbar__button--primary:active {
    background: #0c0c10;
    border-color: #0c0c10;
    color: #ffffff;
  }

  .article-editor-workbench {
    margin-top: 18px;
    border: 1px solid var(--border);
    border-radius: 24px;
    overflow: hidden;
    background: var(--surface);
    box-shadow: var(--shadow);
  }

  .article-editor-taskbar__button:disabled,
  .article-editor-taskbar__select:disabled,
  .article-editor-toolbar--disabled {
    opacity: 0.65;
  }

  .article-editor-toolbar--disabled {
    pointer-events: none;
  }

  .article-editor-cover-card {
    position: relative;
    min-height: 280px;
    border-radius: 24px;
    overflow: hidden;
    border: 1px solid var(--border);
    background: var(--bg-alt);
    box-shadow: var(--shadow);
  }

  .article-editor-cover-card__gradient {
    position: relative;
    min-height: 280px;
    overflow: hidden;
    background: linear-gradient(
      135deg,
      var(--article-editor-cover-base, #111827),
      var(--article-editor-cover-accent-a, #0ea5e9) 52%,
      var(--article-editor-cover-accent-b, #a3e635)
    );
  }

  .article-editor-cover-card__overlay {
    position: absolute;
    inset: 0;
    display: grid;
    align-content: end;
    gap: 8px;
    padding: 24px;
    color: #fff;
    background: linear-gradient(
      180deg,
      rgba(17, 17, 17, 0.08) 0%,
      rgba(17, 17, 17, 0.74) 100%
    );
  }

  .article-editor-cover-card__eyebrow {
    font-size: 11px;
    text-transform: uppercase;
    letter-spacing: 0.16em;
    opacity: 0.82;
  }

  .article-editor-cover-card h3,
  .article-editor-cover-card__overlay h3 {
    margin: 0;
    max-width: 16ch;
    font-size: clamp(1.6rem, 4vw, 3rem);
    line-height: 1;
    letter-spacing: -0.05em;
  }

  .article-editor-cover-card p,
  .article-editor-cover-card__overlay p {
    margin: 0;
    max-width: 42rem;
    font-size: 13px;
    line-height: 1.55;
    opacity: 0.88;
  }

  .article-editor-cover-card__badge {
    position: absolute;
    top: 16px;
    left: 16px;
    display: inline-flex;
    align-items: center;
    padding: 6px 10px;
    border-radius: 999px;
    border: 1px solid rgba(255, 255, 255, 0.24);
    background: rgba(17, 17, 17, 0.66);
    color: #fff;
    font-size: 10px;
    letter-spacing: 0.14em;
    text-transform: uppercase;
    backdrop-filter: blur(6px);
  }

  .article-editor-canvas {
    border-radius: 0;
    background: var(--surface);
    border: 0;
    padding: 20px;
    min-height: 50vh;
    box-shadow: inset 0 1px 0 rgba(255, 255, 255, 0.65);
  }

  .article-editor-layout :global(.edra-bubble-menu-math),
  .article-editor-layout :global(.edra-bubble-menu-math-inline) {
    display: none !important;
  }

  .article-editor-editor-shell {
    position: relative;
  }

  .article-editor-editor-shell__overlay,
  .article-editor-processing {
    display: flex;
    align-items: center;
    gap: 14px;
    border-radius: 18px;
    border: 1px solid var(--border);
    background: var(--bg-alt);
    padding: 14px 16px;
  }

  .article-editor-editor-shell__overlay {
    position: absolute;
    inset: 12px;
    z-index: 3;
    background: rgba(255, 255, 255, 0.78);
    backdrop-filter: blur(6px);
    box-shadow: 0 20px 40px rgba(17, 17, 17, 0.08);
  }

  .article-editor-editor-shell__overlay strong,
  .article-editor-processing strong {
    display: block;
    color: var(--ink);
    letter-spacing: -0.03em;
    margin-bottom: 4px;
  }

  .article-editor-editor-shell__overlay p,
  .article-editor-processing p {
    margin: 0;
    color: var(--muted);
    font-size: 13px;
    line-height: 1.5;
  }

  .article-editor-spinner {
    width: 22px;
    height: 22px;
    color: var(--accent-deep);
    animation: article-editor-spin 0.9s linear infinite;
    flex-shrink: 0;
  }

  @keyframes article-editor-spin {
    to {
      transform: rotate(360deg);
    }
  }

  .article-editor-canvas__surface :global(.tiptap) {
    min-height: 50vh;
    outline: none;
    color: var(--ink);
    line-height: 1.75;
    font-size: 16px;
  }

  .article-editor-canvas__surface :global(.tiptap p) {
    margin: 0 0 1em;
  }

  .article-editor-canvas__surface :global(.tiptap h1),
  .article-editor-canvas__surface :global(.tiptap h2),
  .article-editor-canvas__surface :global(.tiptap h3) {
    margin: 1.3em 0 0.5em;
    line-height: 1.2;
  }

  .article-editor-canvas__surface :global(.tiptap blockquote) {
    margin: 1em 0;
    padding: 0.75em 1em;
    border-left: 3px solid var(--accent-deep);
    background: var(--bg-alt);
  }

  .article-editor-canvas__surface :global(.tiptap img) {
    max-width: 100%;
    display: block;
    border-radius: 16px;
    margin: 1.25em 0;
  }

  .article-editor-copy {
    margin-top: 16px;
    color: var(--muted);
    font-size: 13px;
  }

  .article-editor-note,
  .article-editor-error {
    margin: 10px 0 0;
    font-size: 13px;
  }

  .article-editor-note {
    color: var(--muted);
  }

  .article-editor-error {
    color: var(--danger);
  }

  .article-editor-modal {
    position: fixed;
    inset: 0;
    z-index: 60;
    display: grid;
    place-items: center;
    padding: 24px;
  }

  .article-editor-modal__backdrop {
    position: absolute;
    inset: 0;
    width: 100%;
    height: 100%;
    border: 0;
    background: rgba(17, 17, 17, 0.35);
  }

  .article-editor-modal__panel {
    position: relative;
    z-index: 1;
    width: min(520px, 100%);
    padding: 24px;
    border-radius: 24px;
    border: 1px solid var(--border);
    background: var(--surface);
    box-shadow: 0 30px 90px rgba(17, 17, 17, 0.18);
    display: grid;
    gap: 16px;
  }

  .article-editor-modal__panel h3 {
    margin: 0;
    color: var(--ink);
    font-size: 1.4rem;
    letter-spacing: -0.04em;
  }

  .article-editor-modal__panel p {
    margin: 0;
    color: var(--muted);
    line-height: 1.6;
  }

  .article-editor-modal__actions {
    display: flex;
    justify-content: flex-end;
    gap: 10px;
    flex-wrap: wrap;
  }

  .article-editor-modal__button {
    border: 1px solid var(--border);
    background: var(--bg-alt);
    color: var(--ink);
    border-radius: 12px;
    padding: 10px 14px;
    cursor: pointer;
    font-weight: 700;
    transition:
      transform 0.12s ease,
      background 0.12s ease,
      border-color 0.12s ease;
  }

  .article-editor-modal__button--primary {
    background: var(--ink);
    color: var(--surface);
    border-color: var(--ink);
  }

  .article-editor-modal__button--primary:hover {
    color: var(--accent);
  }

  @media (max-width: 1100px) {
    .article-editor-sidebar {
      position: static;
      top: auto;
    }

    .article-editor-taskbar {
      grid-template-columns: minmax(0, 1fr);
      align-items: stretch;
    }

    .article-editor-taskbar__meta {
      align-items: stretch;
    }

    .article-editor-taskbar__model {
      min-width: 0;
    }

    .article-editor-taskbar__model--model-picker,
    .article-editor-taskbar__model--requested-length {
      flex-basis: 100%;
      max-width: none;
    }

    .article-editor-generation-actions {
      justify-content: flex-start;
    }
  }
</style>
