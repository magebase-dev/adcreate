<script>
  import { footerColumns, navLinks, publicPages } from "./marketing-content.js";

  export let section = "public";
  export let page = "landing";
  export let title = "AutoPublish AI";
  export let subtitle = "";
  export let params = {};

  let currentPage;

  $: currentPage = section === "public" ? publicPages[page] : null;

  $: if (section === "public" && !currentPage) {
    throw new Error(`RouteShell: unknown public page "${page}"`);
  }

  $: if (section !== "public" && section !== "dashboard") {
    throw new Error(`RouteShell: unknown section "${section}"`);
  }
</script>

{#if section === "public"}
  <div
    class={`marketing-page marketing-page--${currentPage.template} type-body`}
    data-section={section}
    data-page={page}
    data-template={currentPage.template}
  >
    <header class="marketing-nav">
      <a class="marketing-brand" href="/" aria-label="AutoPublish AI home">
        <span class="auth-card__mark" aria-hidden="true"></span>
        <span class="marketing-brand__text">
          <strong class="type-display">AutoPublish AI</strong>
          <span>Content engine</span>
        </span>
      </a>

      <nav class="marketing-nav__links" aria-label="Primary">
        {#each navLinks as link}
          <a class="marketing-nav__link" href={link.href}>{link.label}</a>
        {/each}
      </nav>

      <div class="marketing-nav__actions">
        <a class="button button--ghost" href="/auth">Sign in</a>
        <a class="button button--primary" href="/auth">Start free</a>
      </div>
    </header>

    <main class="marketing-main">
      <section class="hero">
        <div class="hero__content">
          <p class="eyebrow type-mono">{currentPage.hero.eyebrow}</p>
          <h1 class="hero__title type-display">
            {currentPage.hero.title ?? title}
          </h1>
          <p class="hero__body">{currentPage.hero.body}</p>

          <div class="hero__actions">
            <a
              class="button button--primary"
              href={currentPage.hero.primary.href}
              >{currentPage.hero.primary.label}</a
            >
            {#if currentPage.hero.secondary}
              <a
                class="button button--secondary"
                href={currentPage.hero.secondary.href}
              >
                {currentPage.hero.secondary.label}
              </a>
            {/if}
          </div>

          {#if currentPage.hero.note}
            <p class="hero__note">{currentPage.hero.note}</p>
          {/if}
        </div>

        <div class={`hero__visual hero__visual--${currentPage.visual.kind}`}>
          {#if currentPage.visual.kind === "dashboard"}
            <div class="visual-window">
              <div class="visual-window__bar">
                <span></span>
                <span></span>
                <span></span>
              </div>
              <div class="visual-window__body visual-window__body--dashboard">
                <div class="metric-strip">
                  {#each currentPage.visual.cards as card}
                    <article class="metric-card">
                      <strong class="type-display">{card.value}</strong>
                      <span>{card.label}</span>
                    </article>
                  {/each}
                </div>
                <div class="workflow-stack">
                  {#each currentPage.visual.stack as item, index}
                    <article class="workflow-step">
                      <span class="workflow-step__index type-mono"
                        >{String(index + 1).padStart(2, "0")}</span
                      >
                      <div>
                        <h2 class="type-display">{item.title}</h2>
                        <p>{item.body}</p>
                      </div>
                    </article>
                  {/each}
                </div>
              </div>
            </div>
          {:else if currentPage.visual.kind === "table"}
            <div class="visual-window">
              <div class="visual-window__bar">
                <span></span>
                <span></span>
                <span></span>
              </div>
              <div class="visual-window__body">
                <div class="comparison-table comparison-table--visual">
                  {#each currentPage.visual.rows as row}
                    <div
                      class="comparison-table__row comparison-table__row--visual"
                    >
                      <span>{row.label}</span>
                      <strong>{row.left}</strong>
                      <span>{row.right}</span>
                    </div>
                  {/each}
                </div>
              </div>
            </div>
          {:else if currentPage.visual.kind === "workflow"}
            <div class="visual-window">
              <div class="visual-window__bar">
                <span></span>
                <span></span>
                <span></span>
              </div>
              <div class="visual-window__body">
                <div class="workflow-rail workflow-rail--visual">
                  {#each currentPage.visual.steps as step}
                    <article class="workflow-step workflow-step--rail">
                      <span class="workflow-step__index type-mono"
                        >{step.step}</span
                      >
                      <div>
                        <h2 class="type-display">{step.title}</h2>
                        <p>{step.body}</p>
                      </div>
                    </article>
                  {/each}
                </div>
              </div>
            </div>
          {:else if currentPage.visual.kind === "stack"}
            <div class="visual-window">
              <div class="visual-window__bar">
                <span></span>
                <span></span>
                <span></span>
              </div>
              <div class="visual-window__body">
                <div class="stack-visual">
                  {#each currentPage.visual.cards as card, index}
                    <article
                      class={`surface-card stack-card stack-card--${index === 1 ? "featured" : "default"}`}
                    >
                      <p class="surface-card__eyebrow type-mono">
                        {String(index + 1).padStart(2, "0")}
                      </p>
                      <h2 class="type-display">{card.title}</h2>
                      <p>{card.body}</p>
                    </article>
                  {/each}
                </div>
              </div>
            </div>
          {:else if currentPage.visual.kind === "grid"}
            <div class="visual-window">
              <div class="visual-window__bar">
                <span></span>
                <span></span>
                <span></span>
              </div>
              <div class="visual-window__body">
                <div class="surface-grid surface-grid--visual">
                  {#each currentPage.visual.cards as card}
                    <article class="surface-card">
                      <p class="surface-card__eyebrow type-mono">{card.meta}</p>
                      <h2 class="type-display">{card.title}</h2>
                      <p>{card.body}</p>
                    </article>
                  {/each}
                </div>
              </div>
            </div>
          {:else if currentPage.visual.kind === "paper"}
            <div class="visual-window">
              <div class="visual-window__bar">
                <span></span>
                <span></span>
                <span></span>
              </div>
              <div class="visual-window__body">
                <article class="paper-visual">
                  {#each currentPage.visual.sections as sectionItem}
                    <section>
                      <p class="surface-card__eyebrow type-mono">
                        {sectionItem.title}
                      </p>
                      <p>{sectionItem.body}</p>
                    </section>
                  {/each}
                </article>
              </div>
            </div>
          {:else if currentPage.visual.kind === "app-preview"}
            <div class="hero__app-preview">
              <img
                class="hero-app-img"
                src={currentPage.visual.imageSrc}
                alt={currentPage.visual.imageAlt}
                loading="eager"
              />
            </div>
          {/if}
        </div>
      </section>

      {#each currentPage.blocks as block}
        <section class={`content-block content-block--${block.type}`}>
          {#if block.type !== "cta-lime" && block.type !== "cta"}
            <header class="section-head">
              <p class="eyebrow type-mono">{block.eyebrow}</p>
              <h2 class="section-title type-display">{block.title}</h2>
              {#if block.body}
                <p class="section-body">{block.body}</p>
              {/if}
            </header>
          {/if}

          {#if block.type === "stats"}
            <div class="stat-grid">
              {#each block.items as item}
                <article class="surface-card surface-card--stat">
                  <strong class="type-display">{item.value}</strong>
                  <span>{item.label}</span>
                </article>
              {/each}
            </div>
          {:else if block.type === "timeline"}
            <div class="timeline">
              {#each block.items as item}
                <article class="timeline-item">
                  <span class="timeline-item__step type-mono">{item.step}</span>
                  <div>
                    <h3 class="type-display">{item.title}</h3>
                    <p>{item.body}</p>
                  </div>
                </article>
              {/each}
            </div>
          {:else if block.type === "feature-grid"}
            <div class="surface-grid">
              {#each block.items as item}
                <article class="surface-card">
                  <p class="surface-card__eyebrow type-mono">{item.eyebrow}</p>
                  <h3 class="type-display">{item.title}</h3>
                  <p>{item.body}</p>
                </article>
              {/each}
            </div>
          {:else if block.type === "pricing-grid"}
            <div class="pricing-grid">
              {#each block.items as item}
                <article
                  class={`pricing-card ${item.featured ? "pricing-card--featured" : ""}`}
                >
                  <p class="surface-card__eyebrow type-mono">{item.name}</p>
                  <h3 class="type-display">{item.price}</h3>
                  <p>{item.note}</p>
                  <ul>
                    {#each item.features as feature}
                      <li>{feature}</li>
                    {/each}
                  </ul>
                </article>
              {/each}
            </div>
          {:else if block.type === "comparison"}
            <div class="comparison-table">
              <div class="comparison-table__head">
                <span></span>
                <span class="type-mono">AutoPublish AI</span>
                <span class="type-mono">ChatGPT</span>
              </div>
              {#each block.rows as row}
                <div class="comparison-table__row">
                  <strong class="type-display">{row.label}</strong>
                  <span>{row.autopublish}</span>
                  <span>{row.chatgpt}</span>
                </div>
              {/each}
            </div>
          {:else if block.type === "article-grid"}
            <div class="surface-grid surface-grid--articles">
              {#each block.items as item}
                <article class="article-card">
                  <p class="surface-card__eyebrow type-mono">{item.category}</p>
                  <h3 class="type-display">{item.title}</h3>
                  <p>{item.body}</p>
                  <span>{item.meta}</span>
                </article>
              {/each}
            </div>
          {:else if block.type === "article"}
            <article class="article-layout">
              <div class="article-layout__body">
                {#each block.sections as sectionItem}
                  <section class="article-section">
                    <h3 class="type-display">{sectionItem.title}</h3>
                    <p>{sectionItem.body}</p>
                  </section>
                {/each}
              </div>
              <aside class="article-layout__aside">
                <div class="surface-card surface-card--aside">
                  <p class="surface-card__eyebrow type-mono">Article frame</p>
                  <p>{block.body}</p>
                </div>
              </aside>
            </article>
          {:else if block.type === "faq"}
            <div class="faq-list">
              {#each block.items as item}
                <details class="faq-item">
                  <summary class="type-display">{item.question}</summary>
                  <p>{item.answer}</p>
                </details>
              {/each}
            </div>
          {:else if block.type === "cta"}
            <div class="cta-banner">
              <div>
                <p class="surface-card__eyebrow type-mono">{block.eyebrow}</p>
                <h3 class="type-display">{block.title}</h3>
                <p>{block.body}</p>
              </div>
              <div class="cta-banner__actions">
                <a class="button button--primary" href={block.primary.href}
                  >{block.primary.label}</a
                >
                {#if block.secondary}
                  <a
                    class="button button--secondary"
                    href={block.secondary.href}>{block.secondary.label}</a
                  >
                {/if}
              </div>
            </div>
          {:else if block.type === "legal"}
            <article class="legal-card">
              {#each block.sections as sectionItem}
                <section class="legal-card__section">
                  <h3 class="type-display">{sectionItem.title}</h3>
                  <p>{sectionItem.body}</p>
                </section>
              {/each}
            </article>
          {:else if block.type === "tool-grid"}
            <div class="surface-grid surface-grid--tools">
              {#each block.items as item}
                <article class="surface-card surface-card--tool">
                  <p class="surface-card__eyebrow type-mono">{item.meta}</p>
                  <h3 class="type-display">{item.title}</h3>
                  <p>{item.body}</p>
                </article>
              {/each}
            </div>
          {:else if block.type === "quote-grid"}
            <div class="surface-grid surface-grid--quotes">
              {#each block.items as item}
                <article class="quote-card">
                  <p>“{item.quote}”</p>
                  <strong class="type-display">{item.author}</strong>
                  <span>{item.role}</span>
                </article>
              {/each}
            </div>
          {:else if block.type === "sign-in"}
            <div class="auth-layout">
              <article class="auth-card">
                <div class="auth-card__actions">
                  <a class="button button--primary" href="/auth"
                    >Continue with email</a
                  >
                  <a class="button button--secondary" href="/auth"
                    >Google or Shopify</a
                  >
                </div>
                <div class="auth-bullet-grid">
                  {#each block.bullets as bullet}
                    <article>
                      <h3 class="type-display">{bullet.title}</h3>
                      <p>{bullet.body}</p>
                    </article>
                  {/each}
                </div>
              </article>
            </div>
          {:else if block.type === "comparison-split"}
            <div class="comparison-split">
              <div class="comparison-split__panel comparison-split__panel--old">
                <p class="comparison-split__label type-mono">
                  {block.old_title}
                </p>
                <ul class="comparison-split__list">
                  {#each block.old_items as item}
                    <li>{item}</li>
                  {/each}
                </ul>
              </div>
              <div class="comparison-split__panel comparison-split__panel--new">
                <p class="comparison-split__label type-mono">
                  {block.new_title}
                </p>
                <ul class="comparison-split__list">
                  {#each block.new_items as item}
                    <li>{item}</li>
                  {/each}
                </ul>
              </div>
            </div>
          {:else if block.type === "managed-site"}
            <div class="managed-site-grid">
              {#each block.items as item}
                <article class="managed-site-card">
                  <h3 class="type-display">{item.title}</h3>
                  <p>{item.body}</p>
                </article>
              {/each}
            </div>
          {:else if block.type === "pain-points"}
            <div class="pain-points-grid">
              {#each block.items as item}
                <article class="pain-point-card">
                  <span class="pain-point-card__icon">{item.icon}</span>
                  <h3 class="type-display">{item.title}</h3>
                  <p>{item.body}</p>
                </article>
              {/each}
            </div>
          {:else if block.type === "cta-lime"}
            <img
              class="cta-lime-bg"
              src="/images/cta-burst.svg"
              alt=""
              aria-hidden="true"
            />
            <div class="cta-lime-inner">
              <p class="cta-lime__eyebrow type-mono">{block.eyebrow}</p>
              <h2 class="cta-lime__title type-display">{block.title}</h2>
              {#if block.note}
                <p class="cta-lime__note">{block.note}</p>
              {/if}
              <a class="button button--dark" href={block.primary.href}
                >{block.primary.label}</a
              >
            </div>
          {/if}
        </section>
      {/each}
    </main>

    <footer class="marketing-footer">
      <div class="marketing-footer__brand">
        <span class="auth-card__mark" aria-hidden="true"></span>
        <div>
          <strong class="type-display">AutoPublish AI</strong>
          <p>Research, brief, draft, optimize, publish, monitor.</p>
        </div>
      </div>

      <div class="marketing-footer__columns">
        {#each footerColumns as column}
          <nav aria-label={column.title}>
            <strong class="type-display">{column.title}</strong>
            <div>
              {#each column.links as link}
                <a href={link.href}>{link.label}</a>
              {/each}
            </div>
          </nav>
        {/each}
      </div>
    </footer>
  </div>
{:else}
  <div class="dashboard-shell" data-section={section} data-page={page}>
    <header class="dashboard-shell__hero">
      <p class="eyebrow type-mono">{section}</p>
      <h1 class="hero__title type-display">{title}</h1>
      <p class="hero__body">{subtitle}</p>
      <div class="hero__note">Page key: {page}</div>
    </header>

    <div class="stat-grid dashboard-shell__stats">
      <article class="surface-card surface-card--stat">
        <strong>{section}</strong>
        <span>LiveSvelte route shell</span>
      </article>
      <article class="surface-card surface-card--stat">
        <strong>{page}</strong>
        <span>Route action</span>
      </article>
      <article class="surface-card surface-card--stat">
        <strong>{Object.keys(params).length}</strong>
        <span>Route params</span>
      </article>
    </div>

    <article class="dashboard-shell__panel">
      <p class="surface-card__eyebrow">Params</p>
      {#if Object.keys(params).length > 0}
        <pre>{JSON.stringify(params, null, 2)}</pre>
      {:else}
        <p>No route params were supplied.</p>
      {/if}
    </article>
  </div>
{/if}
