<script>
  import { onMount } from "svelte";
  import styles from "../css/CommandSearch.module.css";
  import { createClassName } from "./css-modules.js";

  // Props from LiveView via data-props
  let { live } = $props();

  // Commands derived from the site's current context (sent via LiveView assigns)
  const commands = [
    { label: "Dashboard", href: "/dashboard", icon: "grid" },
    { label: "Sites", href: "/dashboard/sites", icon: "globe" },
    { label: "Articles", href: "/dashboard/articles", icon: "file-text" },
    { label: "New Article", href: "/dashboard/articles/new", icon: "plus" },
    {
      label: "Auto Blogging",
      href: "/dashboard/auto-blogging",
      icon: "repeat",
    },
    {
      label: "YouTube to Blog",
      href: "/dashboard/youtube-to-blog",
      icon: "play-circle",
    },
    { label: "Analytics", href: "/dashboard/analytics", icon: "bar-chart-2" },
    { label: "AI Visibility", href: "/dashboard/ai-visibility", icon: "zap" },
    { label: "Integrations", href: "/dashboard/integrations", icon: "plug" },
    { label: "Billing", href: "/dashboard/billing", icon: "credit-card" },
    { label: "Settings", href: "/dashboard/settings", icon: "settings" },
    { label: "Team", href: "/dashboard/team", icon: "users" },
  ];

  let open = $state(false);
  let query = $state("");
  let activeIdx = $state(0);
  let inputRef = $state(null);
  const cx = createClassName(styles);

  const filtered = $derived(
    query.trim() === ""
      ? commands
      : commands.filter((c) =>
          c.label.toLowerCase().includes(query.toLowerCase()),
        ),
  );

  $effect(() => {
    activeIdx = 0;
  });

  function navigate(href) {
    open = false;
    query = "";
    window.location.href = href;
  }

  function handleKeydown(e) {
    if ((e.metaKey || e.ctrlKey) && e.key === "k") {
      e.preventDefault();
      open = !open;
      if (open) {
        // wait for DOM then focus input
        setTimeout(() => inputRef?.focus(), 0);
      }
    }

    if (!open) return;

    if (e.key === "Escape") {
      open = false;
      query = "";
    } else if (e.key === "ArrowDown") {
      e.preventDefault();
      activeIdx = (activeIdx + 1) % filtered.length;
    } else if (e.key === "ArrowUp") {
      e.preventDefault();
      activeIdx = (activeIdx - 1 + filtered.length) % filtered.length;
    } else if (e.key === "Enter") {
      e.preventDefault();
      if (filtered[activeIdx]) navigate(filtered[activeIdx].href);
    }
  }

  onMount(() => {
    window.addEventListener("keydown", handleKeydown);
    return () => window.removeEventListener("keydown", handleKeydown);
  });
</script>

<!-- Trigger button embedded in sidebar / topbar -->
<button
  class={cx("cmd-search-trigger")}
  onclick={() => {
    open = true;
    setTimeout(() => inputRef?.focus(), 0);
  }}
  aria-haspopup="dialog"
  aria-expanded={open}
  type="button"
>
  <span class={cx("cmd-search-trigger__icon")} aria-hidden="true">⌕</span>
  <span class={cx("cmd-search-trigger__label")}>Search…</span>
  <kbd class={cx("cmd-search-trigger__kbd")}>⌘K</kbd>
</button>

<!-- Overlay + dialog -->
{#if open}
  <!-- svelte-ignore a11y_click_events_have_key_events a11y_no_static_element_interactions -->
  <div
    class={cx("cmd-overlay")}
    onclick={() => {
      open = false;
      query = "";
    }}
    role="presentation"
  ></div>

  <div
    class={cx("cmd-dialog")}
    role="dialog"
    aria-modal="true"
    aria-label="Command search"
  >
    <div class={cx("cmd-dialog__input-row")}>
      <span class={cx("cmd-dialog__icon")} aria-hidden="true">⌕</span>
      <input
        bind:this={inputRef}
        bind:value={query}
        class={cx("cmd-dialog__input")}
        type="text"
        placeholder="Search pages & actions…"
        autocomplete="off"
        spellcheck="false"
      />
      <button
        class={cx("cmd-dialog__close")}
        onclick={() => {
          open = false;
          query = "";
        }}
        type="button"
        aria-label="Close"
      >
        ESC
      </button>
    </div>

    <ul class={cx("cmd-dialog__list")} role="listbox">
      {#each filtered as cmd, i}
        <!-- svelte-ignore a11y_click_events_have_key_events a11y_no_static_element_interactions -->
        <li
          class={cx(
            `cmd-dialog__item${i === activeIdx ? " cmd-dialog__item--active" : ""}`,
          )}
          role="option"
          aria-selected={i === activeIdx}
          onclick={() => navigate(cmd.href)}
          onmouseenter={() => (activeIdx = i)}
        >
          <span class={cx("cmd-dialog__item-label")}>{cmd.label}</span>
          <span class={cx("cmd-dialog__item-href")}>{cmd.href}</span>
        </li>
      {/each}

      {#if filtered.length === 0}
        <li class={cx("cmd-dialog__empty")}>No results for "{query}"</li>
      {/if}
    </ul>
  </div>
{/if}
